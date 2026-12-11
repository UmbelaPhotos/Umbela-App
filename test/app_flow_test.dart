import 'dart:typed_data';

import 'package:connectrpc/connect.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/app/app.dart';
import 'package:umbela_app/core/data/mock_repositories.dart';
import 'package:umbela_app/core/data/models.dart';
import 'package:umbela_app/core/data/repositories.dart';
import 'package:umbela_app/core/security/pairing.dart';
import 'package:umbela_app/core/providers.dart';
import 'package:umbela_app/core/security/profile.dart';
import 'package:umbela_app/core/security/security_controller.dart';
import 'package:umbela_app/core/security/kek_deriver.dart';
import 'package:umbela_app/core/storage/secure_storage.dart';
import 'package:umbela_app/core/widgets/common.dart';
import 'package:umbela_app/core/widgets/photo_grid.dart';
import 'package:umbela_app/features/auth/presentation/login_screen.dart';

class FastDeriver implements KekDeriver {
  @override
  Future<Uint8List> derive(
    String username,
    String password,
    Uint8List salt,
  ) async => Uint8List.fromList(List.filled(32, password.length));
}

/// The server is unreachable for the first [failures] unlock attempts.
class FlakyAuth extends MockAuthRepository {
  FlakyAuth(this.failures);
  int failures;
  int attempts = 0;

  @override
  Future<UnlockResult> unlock({
    required PairingData server,
    required Uint8List kek,
  }) async {
    attempts++;
    if (failures-- > 0) throw ConnectException(Code.unavailable, 'tor');
    return super.unlock(server: server, kek: kek);
  }
}

/// Every unlock gives a new token that lasts [lifetime].
class ShortSessionAuth extends MockAuthRepository {
  ShortSessionAuth(this.lifetime);
  final Duration lifetime;
  int unlocks = 0;

  @override
  Future<UnlockResult> unlock({
    required PairingData server,
    required Uint8List kek,
  }) async {
    unlocks++;
    return UnlockResult(
      'token-$unlocks',
      expiresAt: DateTime.now().add(lifetime),
    );
  }
}

class MemoryVault implements KekVault {
  Map<String, Uint8List>? keks;
  bool? biometric;
  int reads = 0;

  /// The only KEK, for the tests that use a single profile.
  Uint8List? get kek => keks?.values.firstOrNull;

  @override
  Future<void> write(
    Map<String, Uint8List> value, {
    required bool biometric,
  }) async {
    keks = {for (final e in value.entries) e.key: Uint8List.fromList(e.value)};
    this.biometric = biometric;
  }

  @override
  Future<Map<String, Uint8List>?> read({required bool biometric}) async {
    reads++;
    return keks == null ? null : {...keks!};
  }

  @override
  Future<void> delete() async => keks = null;
}

class Harness {
  Harness(this.container, this.vault);
  final ProviderContainer container;
  final MemoryVault vault;
}

Future<Harness> _pumpApp(
  WidgetTester tester, {
  Map<String, String> stored = const {},
  Map<String, Uint8List>? vaultKeks,
  List<Override> overrides = const [],
  // The avatar spins for as long as the server is unreachable: nothing settles.
  bool settle = true,
}) async {
  FlutterSecureStorage.setMockInitialValues({...stored});
  tester.view.physicalSize = const Size(900, 1900);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final vault = MemoryVault()..keks = vaultKeks;
  final container = ProviderContainer(
    overrides: [
      kekDeriverProvider.overrideWithValue(FastDeriver()),
      kekVaultProvider.overrideWithValue(vault),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const UmbelaApp()),
  );
  settle
      ? await tester.pumpAndSettle()
      : await tester.pump(const Duration(seconds: 1));
  return Harness(container, vault);
}

Future<void> _pair(WidgetTester tester) async {
  await tester.tap(find.text('Scan QR'));
  await tester.pumpAndSettle();
}

Future<void> _login(
  WidgetTester tester, {
  String username = 'juan',
  String password = 'secret',
}) async {
  await tester.enterText(find.byKey(const ValueKey('field-user')), username);
  await tester.enterText(find.byKey(const ValueKey('field-pass')), password);
  await tester.pump();
  await tester.tap(find.text('Sign in').last);
  await tester.pumpAndSettle(const Duration(seconds: 1));
}

Future<void> _openDetails(WidgetTester tester) async {
  // Let the (mock) details load first: loading swaps the sheet's contents.
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  await tester.drag(
    find.byKey(const ValueKey('viewer-sheet-handle')),
    const Offset(0, -700),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('first run: only the QR button; password comes after pairing', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.text('Scan QR'), findsOneWidget);
    // No profile yet: nothing but the QR button.
    expect(find.byKey(const ValueKey('field-name')), findsNothing);
    expect(find.byKey(const ValueKey('color-blue')), findsNothing);
    expect(find.byKey(const ValueKey('profile-row')), findsNothing);
    expect(find.byKey(const ValueKey('field-pass')), findsNothing);
    expect(find.text('Sign in'), findsNothing);

    await _pair(tester);
    expect(find.byKey(const ValueKey('field-pass')), findsOneWidget);
    expect(find.byKey(const ValueKey('field-name')), findsNothing);
    // The colour is asked after the scan, and nothing is saved until the login.
    expect(find.byKey(const ValueKey('color-blue')), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('miservidor.onion'), findsNothing);
    expect(find.byKey(const ValueKey('field-user')), findsOneWidget);
    expect(find.byKey(const ValueKey('switch-biometric')), findsOneWidget);
  });

  testWidgets('"Sign in" stays disabled until a password is typed', (
    tester,
  ) async {
    final h = await _pumpApp(tester);
    await _pair(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(h.container.read(sessionTokenProvider), isNull);

    await _login(tester);
    expect(h.container.read(sessionTokenProvider), isNotNull);
  });

  testWidgets('pair, log in: KEK is stored behind biometrics by default', (
    tester,
  ) async {
    final h = await _pumpApp(tester);
    await _pair(tester);
    expect(find.textContaining('Server: demo.onion'), findsOneWidget);

    await _login(tester);
    expect(find.text('Today'), findsOneWidget);
    expect(h.vault.kek, List.filled(32, 6));
    expect(h.vault.biometric, isTrue);
  });

  testWidgets('with the switch OFF the KEK is stored without biometrics', (
    tester,
  ) async {
    final h = await _pumpApp(tester);
    await _pair(tester);
    await tester.tap(find.byKey(const ValueKey('switch-biometric')));
    await tester.pump();
    await _login(tester);
    expect(h.vault.biometric, isFalse);
  });

  testWidgets('viewer shows the photo; details only after dragging up', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    expect(find.byKey(const ValueKey('tor-dot')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('photo-ph1')));
    await tester.pumpAndSettle();

    final screenH =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final handle = find.byKey(const ValueKey('viewer-sheet-handle'));
    expect(tester.getTopLeft(handle).dy, greaterThan(screenH * 0.85));
    expect(find.byKey(const ValueKey('viewer-placeholder')), findsOneWidget);

    await _openDetails(tester);
    expect(tester.getTopLeft(handle).dy, lessThan(screenH * 0.5));
    expect(find.text('Uploaded by Valentina'), findsOneWidget);
    expect(find.text('Mom · 98%'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('face-p1')));
    await tester.pumpAndSettle();
    expect(find.text('Albums they appear in'), findsOneWidget);

    await tester.tap(find.byType(RoundBackButton));
    await tester.pumpAndSettle();
    expect(handle, findsOneWidget);
  });

  testWidgets('photo menu: add to an album, then delete the photo', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    await tester.tap(find.byKey(const ValueKey('photo-ph1')));
    await tester.pumpAndSettle();

    // Add to an existing album.
    await tester.tap(find.byKey(const ValueKey('viewer-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to album'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sheet-new-album')), findsOneWidget);
    await tester.tap(find.byType(ListTile).at(1)); // first album
    await tester.pumpAndSettle();
    expect(find.textContaining('Added to'), findsOneWidget);

    // The same from the details sheet: pull it up, then use its action row.
    await tester.pump(const Duration(seconds: 5)); // the first toast goes away
    await tester.drag(
      find.byKey(const ValueKey('viewer-sheet-handle')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add to album').last);
    await tester.tap(find.text('Add to album').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sheet-new-album')), findsOneWidget);
    await tester.tap(find.byType(ListTile).at(1));
    await tester.pumpAndSettle();
    expect(find.textContaining('Added to'), findsOneWidget);
    expect(find.byKey(const ValueKey('viewer-title')), findsOneWidget);
    expect(find.text('Dimensions'), findsOneWidget);
    expect(find.text('AES-256'), findsNothing);

    // Delete asks first; cancelling keeps the viewer open.
    await tester.tap(find.byKey(const ValueKey('viewer-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this photo?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('viewer-more')), findsOneWidget);

    // Confirming deletes it and leaves the viewer.
    await tester.tap(find.byKey(const ValueKey('viewer-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('viewer-more')), findsNothing);
    await tester.pump(const Duration(seconds: 1)); // the timeline refresh
  });

  testWidgets('album tab opens an album view with cover, name and photos', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    await tester.tap(find.byKey(const ValueKey('tab-Albums')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('album-a2')));
    await tester.pumpAndSettle();

    expect(find.text('Vacation'), findsOneWidget);
    expect(find.text('184 photos'), findsOneWidget);
    expect(find.byKey(const ValueKey('album-cover')), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('photo-ph1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('viewer-sheet-handle')), findsOneWidget);
    // Let the people list (used by the face avatars) finish loading.
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('tapping the album cover lets you pick another photo', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    await tester.tap(find.byKey(const ValueKey('tab-Albums')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('album-a2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('pick-cover-banner')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('album-cover')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pick-cover-banner')), findsOneWidget);
    expect(
      find.text('Tap the photo you want as the cover photo'),
      findsOneWidget,
    );

    // Picking a photo does not open the viewer and closes the notice.
    await tester.tap(find.byKey(const ValueKey('photo-ph1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pick-cover-banner')), findsNothing);
    expect(find.byKey(const ValueKey('viewer-sheet-handle')), findsNothing);

    // Cancelling leaves the cover alone.
    await tester.tap(find.byKey(const ValueKey('album-cover')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pick-cover-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pick-cover-banner')), findsNothing);
  });

  testWidgets('swiping in the viewer moves to the next photo', (tester) async {
    await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    await tester.tap(find.byKey(const ValueKey('tab-Albums')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('album-a2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('photo-ph1')));
    await tester.pumpAndSettle();

    final pager = find.byKey(const ValueKey('viewer-pager'));
    expect(pager, findsOneWidget);
    final controller = tester.widget<PageView>(pager).controller!;
    final start = controller.page!;
    await tester.drag(pager, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(controller.page, start + 1);
    await tester.drag(pager, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(controller.page, start);
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('search finds people, albums and photos by date', (tester) async {
    await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    await tester.tap(find.byKey(const ValueKey('search-bar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('search-hint')), findsOneWidget);

    final field = find.byKey(const ValueKey('search-field'));
    await tester.enterText(field, 'mom');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('result-person-p1')), findsOneWidget);

    await tester.enterText(field, 'vacat');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('result-album-a2')), findsOneWidget);

    await tester.enterText(field, 'yesterday');
    await tester.pumpAndSettle();
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.byKey(const ValueKey('photo-ph5')), findsOneWidget);

    await tester.enterText(field, 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No results'), findsOneWidget);

    await tester.enterText(field, 'mom');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('result-person-p1')));
    await tester.pumpAndSettle();
    expect(find.text('Albums they appear in'), findsOneWidget);
  });

  testWidgets('security sheet opens above the tab bar; removing the profile '
      'asks first and returns to the QR step', (tester) async {
    final h = await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    await tester.tap(find.byKey(const ValueKey('settings')));
    await tester.pumpAndSettle();
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('juan'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('tab-Photos')).hitTestable(),
      findsNothing,
    );

    // The sheet grew: the button may sit below the fold.
    await tester.ensureVisible(
      find.byKey(const ValueKey('sheet-remove-profile')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sheet-remove-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-remove-profile')));
    await tester.pumpAndSettle();
    expect(h.container.read(sessionTokenProvider), isNull);
    expect(h.vault.kek, isNull);
    expect(find.text('Scan QR'), findsOneWidget);
  });

  testWidgets('two profiles: switch from the sheet, pick on the landing, '
      'one biometric read for the whole session', (tester) async {
    final h = await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);
    final first = h.container.read(securityProvider).value!.active!;
    expect(first.name, 'juan');

    // "Switch profile" lands on the landing page with the profile row.
    await tester.tap(find.byKey(const ValueKey('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sheet-switch-profile')));
    await tester.pumpAndSettle();
    expect(h.container.read(sessionTokenProvider), isNull);
    expect(find.byKey(const ValueKey('profile-row')), findsOneWidget);
    expect(find.text('Today'), findsNothing);

    // "+" opens the scanner straight away (the demo skips the camera); the
    // colour comes after, and nothing is saved until the login works.
    await tester.tap(find.byKey(const ValueKey('profile-add')));
    await tester.pumpAndSettle();
    expect(h.container.read(securityProvider).value!.profiles.length, 1);
    await tester.tap(find.byKey(const ValueKey('color-red')));
    await tester.pump();
    expect(find.byKey(const ValueKey('field-pass')), findsOneWidget);
    await _login(tester, username: 'maria', password: 'other');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final second = h.container.read(securityProvider).value!.active!;
    expect(second.name, 'maria');
    expect(second.color, ProfileColor.red);
    expect(find.text('Today'), findsOneWidget);
    expect(h.vault.keks!.keys, {first.id, second.id});

    // Back to the landing and into the first profile: no extra vault read.
    final reads = h.vault.reads;
    await tester.tap(find.byKey(const ValueKey('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sheet-switch-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('profile-${first.id}')));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(h.vault.reads, reads);
    expect(h.container.read(securityProvider).value!.activeId, first.id);
    expect(h.container.read(sessionTokenProvider), isNotNull);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('tabs switch and album chip goes to Álbumes', (tester) async {
    await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    await tester.tap(find.byKey(const ValueKey('tab-People')));
    await tester.pumpAndSettle();
    expect(find.text('Processed on your local server'), findsOneWidget);
    expect(find.text('Anonymous person 1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('person-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('album-chip-a1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('album-title')), findsOneWidget);
    await tester.tap(find.byType(RoundBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(RoundBackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tab-Places')));
    await tester.pumpAndSettle();
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('biometrics ON: background locks and the stored KEK reopens', (
    tester,
  ) async {
    final h = await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(h.container.read(sessionTokenProvider), isNull);

    final readsBefore = h.vault.reads;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    // The unlock screen read the KEK (biometric prompt) and let the user in.
    expect(h.vault.reads, greaterThan(readsBefore));
    expect(h.container.read(sessionTokenProvider), isNotNull);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('biometrics OFF: the app never locks in background', (
    tester,
  ) async {
    final h = await _pumpApp(tester);
    await _pair(tester);
    await tester.tap(find.byKey(const ValueKey('switch-biometric')));
    await tester.pump();
    await _login(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(h.container.read(sessionTokenProvider), isNotNull);
    expect(find.text('Today'), findsOneWidget);
  });

  Map<String, String> storedProfiles(List<Profile> profiles, String active) => {
    'profiles': Profile.encodeAll(profiles),
    'active_profile': active,
    'biometric': 'true',
  };

  Profile profile(String id, String name, ProfileColor color) => Profile(
    id: id,
    name: name,
    color: color,
    pairing: demoPairing(),
    kekStored: true,
  );

  testWidgets('returning user opens the last used profile, no password', (
    tester,
  ) async {
    final a = profile('a', 'Casa', ProfileColor.green);
    final b = profile('b', 'Trabajo', ProfileColor.gray);
    final h = await _pumpApp(
      tester,
      stored: storedProfiles([a, b], 'b'),
      vaultKeks: {
        'a': Uint8List.fromList(List.filled(32, 1)),
        'b': Uint8List.fromList(List.filled(32, 2)),
      },
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(h.vault.reads, 1);
    expect(h.container.read(securityProvider).value!.activeId, 'b');
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('a flaky connection keeps the app open and retries, no login', (
    tester,
  ) async {
    final auth = FlakyAuth(1000); // unreachable for as long as we want
    final h = await _pumpApp(
      tester,
      stored: storedProfiles([profile('a', 'Casa', ProfileColor.green)], 'a'),
      vaultKeks: {'a': Uint8List.fromList(List.filled(32, 1))},
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      settle: false,
    );
    // Several attempts failed: still inside the app, never on the login.
    await tester.pump(const Duration(seconds: 40));
    expect(auth.attempts, greaterThan(1));
    expect(h.container.read(pendingUnlockProvider), isTrue);
    expect(h.container.read(sessionTokenProvider), isNull);
    expect(find.byType(LoginScreen), findsNothing);

    // The connection comes back: the next retry lets the session in.
    auth.failures = 0;
    await tester.pump(const Duration(seconds: 40));
    await tester.pumpAndSettle();
    expect(h.container.read(sessionTokenProvider), isNotNull);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('two profiles with the same username stay apart by id', (
    tester,
  ) async {
    final h = await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);
    await tester.tap(find.byKey(const ValueKey('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sheet-switch-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-add')));
    await tester.pumpAndSettle();
    await _login(tester); // the same "juan" again
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final profiles = h.container.read(securityProvider).value!.profiles;
    expect(profiles.map((p) => p.name), ['juan', 'juan']);
    expect(profiles[0].id, isNot(profiles[1].id));
    expect(h.vault.keks!.keys, {profiles[0].id, profiles[1].id});
  });

  testWidgets('a single-server install is migrated into "Anonymous 1"', (
    tester,
  ) async {
    final h = await _pumpApp(
      tester,
      stored: {
        'pairing': demoPairing().toJson(),
        'biometric': 'true',
        'kek_stored': 'true',
      },
      vaultKeks: {legacyKekId: Uint8List.fromList(List.filled(32, 1))},
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final s = h.container.read(securityProvider).value!;
    expect(s.profiles.single.name, 'Anonymous 1');
    expect(s.profiles.single.kekStored, isTrue);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('security sheet moves the KEK when the switch changes', (
    tester,
  ) async {
    final h = await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);
    expect(h.vault.biometric, isTrue);

    await tester.tap(find.byKey(const ValueKey('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sheet-biometric')));
    await tester.pumpAndSettle();
    expect(h.vault.biometric, isFalse);
    expect(h.vault.kek, isNotNull);
  });

  testWidgets('bridges are set per profile from the security sheet', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _pair(tester);
    await _login(tester);

    await tester.tap(find.byKey(const ValueKey('settings')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No bridges'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sheet-bridges')));
    await tester.pumpAndSettle();

    // A bad line says why and saves nothing.
    await tester.enterText(
      find.byKey(const ValueKey('bridges-text')),
      'obfs4 1.2.3.4:443 0123456789ABCDEF0123456789ABCDEF01234567',
    );
    await tester.tap(find.byKey(const ValueKey('bridges-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bridges-error')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('bridges-text')),
      '203.0.113.7:443 0123456789ABCDEF0123456789ABCDEF01234567',
    );
    await tester.tap(find.byKey(const ValueKey('bridges-default')));
    await tester.tap(find.byKey(const ValueKey('bridges-save')));
    await tester.pumpAndSettle();
    expect(
      find.text('1 custom bridge. Used the next time you connect.'),
      findsOneWidget,
    );
  });

  test('groupPhotos buckets Today / Yesterday / This month / month', () {
    final now = DateTime(2026, 10, 26, 12);
    Photo p(String id, DateTime t) => Photo(id: id, takenAt: t);
    final groups = groupPhotos([
      p('a', DateTime(2026, 8, 3)),
      p('b', DateTime(2026, 10, 26, 9)),
      p('c', DateTime(2026, 10, 25)),
      p('d', DateTime(2026, 10, 3)),
    ], now: now);
    expect(groups.map((g) => g.label), [
      'Today',
      'Yesterday',
      'This month',
      'August 2026',
    ]);
  });

  testWidgets('the session is renewed a minute before the token expires', (
    tester,
  ) async {
    final auth = ShortSessionAuth(const Duration(minutes: 10));
    final h = await _pumpApp(
      tester,
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
    );
    await _pair(tester);
    await _login(tester);
    expect(h.container.read(sessionTokenProvider), 'token-1');
    expect(auth.unlocks, 1);

    await tester.pump(const Duration(minutes: 8));
    expect(auth.unlocks, 1);

    await tester.pump(const Duration(minutes: 1, seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(auth.unlocks, 2);
    expect(h.container.read(sessionTokenProvider), 'token-2');
    expect(find.text('Today'), findsOneWidget);
    // Closing the app stops the next renewal.
    await tester.pumpWidget(const SizedBox());
    h.container.dispose();
  });
}
