import 'package:connectrpc/connect.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../backup/backup_controller.dart';
import '../providers.dart';
import '../../app/theme/app_icons.dart';
import '../security/profile.dart';
import '../security/security_controller.dart';
import 'bridges_dialog.dart';
import 'common.dart';

Future<void> showSecuritySheet(BuildContext context) => showModalBottomSheet(
  context: context,
  // The root navigator, so the sheet covers the floating tab bar.
  useRootNavigator: true,
  // The sheet grows with its content (and scrolls when the screen is short).
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
  ),
  builder: (_) => const _SecuritySheet(),
);

class _SecuritySheet extends ConsumerWidget {
  const _SecuritySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(securityProvider).value ?? const SecurityState();
    final profile = s.active;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (profile != null) ...[
              Row(
                children: [
                  ProfileCircle(profile: profile, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      profile.name,
                      key: const ValueKey('sheet-profile-name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'Security',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Require biometrics every time',
                    style: TextStyle(fontSize: 14, color: AppColors.ink),
                  ),
                ),
                Switch(
                  key: const ValueKey('sheet-biometric'),
                  value: s.biometric,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.bulb,
                  onChanged: (v) =>
                      ref.read(securityProvider.notifier).setBiometric(v),
                ),
              ],
            ),
            Text(
              s.biometric
                  ? 'The app locks when you leave and opens with your fingerprint or face.'
                  : 'The app opens without asking and does not lock when you leave.',
              style: const TextStyle(fontSize: 12, color: AppColors.stem),
            ),
            if (profile != null) ...[
              const SizedBox(height: 18),
              _BridgesRow(profile),
            ],
            const SizedBox(height: 18),
            const _BackupSection(),
            const SizedBox(height: 18),
            const _CacheRow(),
            const SizedBox(height: 18),
            const _ModelsRow(),
            const SizedBox(height: 18),
            const _TrashRow(),
            const SizedBox(height: 18),
            PillButton(
              key: const ValueKey('sheet-switch-profile'),
              label: 'Switch profile',
              icon: AppIcons.user,
              onPressed: () {
                Navigator.of(context).pop();
                _leaveToLanding(ref);
              },
            ),
            if (profile != null) ...[
              const SizedBox(height: 10),
              PillButton(
                key: const ValueKey('sheet-remove-profile'),
                label: 'Delete profile',
                ghost: true,
                onPressed: () => _confirmRemove(context, ref, profile),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('sheet-panic'),
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () => _confirmPanic(context),
                  child: const Text('Panic: stop server'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('sheet-destroy'),
                  style: FilledButton.styleFrom(backgroundColor: Colors.black),
                  onPressed: () => _confirmDestroy(context, profile),
                  child: const Text('Self-destruct server'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BridgesRow extends ConsumerWidget {
  const _BridgesRow(this.profile);
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(securityProvider).value ?? const SecurityState();
    final own = profile.bridges.length;
    final summary = own > 0
        ? '$own ${own == 1 ? 'custom bridge' : 'custom bridges'}'
        : s.defaultBridges.isNotEmpty
        ? 'Uses the ${s.defaultBridges.length} defaults'
        : 'No bridges: connects directly to Tor';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tor bridges',
                style: TextStyle(fontSize: 14, color: AppColors.ink),
              ),
              Text(
                '$summary. Used the next time you connect.',
                key: const ValueKey('sheet-bridges-summary'),
                style: const TextStyle(fontSize: 12, color: AppColors.stem),
              ),
            ],
          ),
        ),
        TextButton(
          key: const ValueKey('sheet-bridges'),
          onPressed: () => showBridgesDialog(context, profile),
          child: const Text('Configure'),
        ),
      ],
    );
  }
}

class _CacheRow extends ConsumerWidget {
  const _CacheRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(cacheSizeProvider).value ?? 0;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cache',
                style: TextStyle(fontSize: 14, color: AppColors.ink),
              ),
              Text(
                '${(bytes / (1 << 20)).toStringAsFixed(1)} MB of photos and '
                'lists, encrypted on this phone.',
                key: const ValueKey('sheet-cache-size'),
                style: const TextStyle(fontSize: 12, color: AppColors.stem),
              ),
            ],
          ),
        ),
        TextButton(
          key: const ValueKey('sheet-cache-clear'),
          onPressed: () async {
            await ref.read(appCacheProvider).value?.clear();
            ref.invalidate(cacheSizeProvider);
          },
          child: const Text('Clear'),
        ),
      ],
    );
  }
}

class _ModelsRow extends StatelessWidget {
  const _ModelsRow();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI models',
              style: TextStyle(fontSize: 14, color: AppColors.ink),
            ),
            Text(
              'People, search, detection and classification.',
              style: TextStyle(fontSize: 12, color: AppColors.stem),
            ),
          ],
        ),
      ),
      TextButton(
        key: const ValueKey('sheet-models'),
        onPressed: () {
          final router = GoRouter.of(context);
          Navigator.of(context).pop();
          router.push('/models');
        },
        child: const Text('Choose'),
      ),
    ],
  );
}

class _TrashRow extends StatelessWidget {
  const _TrashRow();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Trash', style: TextStyle(fontSize: 14, color: AppColors.ink)),
            Text(
              'Deleted photos you can still restore.',
              style: TextStyle(fontSize: 12, color: AppColors.stem),
            ),
          ],
        ),
      ),
      TextButton(
        key: const ValueKey('sheet-trash'),
        onPressed: () {
          final router = GoRouter.of(context);
          Navigator.of(context).pop();
          router.push('/trash');
        },
        child: const Text('Open'),
      ),
    ],
  );
}

class _BackupSection extends ConsumerWidget {
  const _BackupSection();

  static String _describe(BackupState b) => switch (b.status) {
    BackupStatus.off =>
      'Uploads this phone’s photos, existing and new, on Wi‑Fi only.',
    BackupStatus.needsPermission => 'Permission to access your photos is missing. Enable it in the phone settings.',
    BackupStatus.waitingForWifi => 'Waiting for a Wi‑Fi network.',
    BackupStatus.waitingForServer => 'Waiting for the server to be ready.',
    BackupStatus.uploading =>
      'Uploading… ${b.sent} sent of ${b.pending} to check.',
    BackupStatus.upToDate =>
      b.sent > 0
          ? 'Up to date. ${b.sent} photos sent.'
          : 'Up to date. No new photos.',
    BackupStatus.failed =>
      'Upload failed${b.error == null ? '' : ': ${b.error}'}. '
          'Retrying in a minute.',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(backupProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Upload photos from this phone',
                style: TextStyle(fontSize: 14, color: AppColors.ink),
              ),
            ),
            Switch(
              key: const ValueKey('sheet-backup'),
              value: b.enabled,
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.bulb,
              onChanged: (v) => ref.read(backupProvider.notifier).setEnabled(v),
            ),
          ],
        ),
        Text(
          _describe(b),
          key: const ValueKey('sheet-backup-status'),
          style: const TextStyle(fontSize: 12, color: AppColors.stem),
        ),
        const Text(
          'Only uploads while the app is open and unlocked.',
          style: TextStyle(fontSize: 12, color: AppColors.stem),
        ),
      ],
    );
  }
}

/// Back to the landing page without forgetting anything: the session closes,
/// the KEKs stay in memory, so picking a profile there needs no new prompt.
void _leaveToLanding(WidgetRef ref) {
  ref.read(holdUnlockProvider.notifier).set(true);
  ref.read(sessionTokenProvider.notifier).clear();
  ref.read(pendingUnlockProvider.notifier).set(false);
  if (!useMock) ref.read(connectClientProvider).close();
}

Future<void> _confirmRemove(
  BuildContext context,
  WidgetRef ref,
  Profile profile,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text('Delete "${profile.name}"?'),
      content: const Text(
        'Its login and cache are removed from this phone. To come back you will '
        'have to scan the QR code and enter the password again.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const ValueKey('confirm-remove-profile'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  if (context.mounted) Navigator.of(context).pop();
  _leaveToLanding(ref);
  await ref.read(securityProvider.notifier).removeProfile(profile.id);
}

/// Stops the server and sends the user to the phone's home screen.
Future<void> _confirmPanic(BuildContext context) async {
  // The container outlives the sheet, which may be closed while Tor answers.
  final container = ProviderScope.containerOf(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Stop the server?'),
      content: const Text(
        'The server gets a new address and keys, and stops. To use it again, '
        'pair from its computer, start it, and add it here as a new profile. '
        'The cache on this phone is erased.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const ValueKey('confirm-panic'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Stop server'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await container.read(authRepositoryProvider).shutdown();
  } catch (_) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(
        content: Text('Could not stop the server. It may still be running.'),
      ),
    );
    return;
  }
  // Whatever the cache holds stays unreadable once its key is gone.
  final active = container.read(activeProfileIdProvider);
  if (active != null) {
    try {
      await container.read(securityProvider.notifier).eraseCache(active);
    } catch (_) {}
  }
  container.read(holdUnlockProvider.notifier).set(true);
  container.read(sessionTokenProvider.notifier).clear();
  container.read(pendingUnlockProvider.notifier).set(false);
  container.read(securityProvider.notifier).wipeKeks();
  if (!useMock) container.read(connectClientProvider).close();
  await SystemNavigator.pop();
}

/// Destroys the keys on the server, which needs the password again, and then
/// removes the profile, useless from now on.
Future<void> _confirmDestroy(BuildContext context, Profile profile) async {
  // The container outlives the sheet, which may be closed while Tor answers.
  final container = ProviderScope.containerOf(context);
  final login = await showDialog<(String, String)>(
    context: context,
    builder: (_) => const _DestroyDialog(),
  );
  if (login == null) return;
  final (username, password) = login;
  try {
    final kek = await container
        .read(kekDeriverProvider)
        .derive(username.trim(), password, profile.pairing.salt);
    try {
      await container.read(authRepositoryProvider).selfDestruct(kek);
    } finally {
      kek.fillRange(0, kek.length, 0);
    }
  } catch (e) {
    if (!context.mounted) return;
    final wrong = e is ConnectException && e.code == Code.permissionDenied;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        content: Text(
          wrong
              ? 'Wrong username or password. Nothing was destroyed.'
              : 'Could not confirm that the server was destroyed.',
        ),
      ),
    );
    return;
  }
  if (context.mounted) Navigator.of(context).pop();
  container.read(holdUnlockProvider.notifier).set(true);
  container.read(sessionTokenProvider.notifier).clear();
  container.read(pendingUnlockProvider.notifier).set(false);
  if (!useMock) container.read(connectClientProvider).close();
  await container.read(securityProvider.notifier).removeProfile(profile.id);
}

class _DestroyDialog extends StatefulWidget {
  const _DestroyDialog();

  @override
  State<_DestroyDialog> createState() => _DestroyDialogState();
}

class _DestroyDialogState extends State<_DestroyDialog> {
  final _username = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Destroy everything?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'The keys of the server are erased. All its photos are lost for '
          'good: this cannot be undone.',
        ),
        TextField(
          key: const ValueKey('destroy-username'),
          controller: _username,
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Username'),
        ),
        TextField(
          key: const ValueKey('destroy-password'),
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(
        key: const ValueKey('confirm-destroy'),
        onPressed: () =>
            Navigator.of(context).pop((_username.text, _password.text)),
        child: const Text('Destroy'),
      ),
    ],
  );
}
