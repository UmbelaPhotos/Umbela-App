import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectrpc/connect.dart' show Code, ConnectException;
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/backup/backup_controller.dart';
import 'package:umbela_app/core/backup/backup_store.dart';
import 'package:umbela_app/core/backup/gallery.dart';
import 'package:umbela_app/core/data/repositories.dart';
import 'package:umbela_app/core/providers.dart';
import 'package:umbela_app/core/timeline/timeline_controller.dart';

class FakeGallery implements Gallery {
  FakeGallery(this.photos);
  List<GalleryPhoto> photos;
  bool access = true;
  final changesController = StreamController<void>.broadcast();

  @override
  Future<bool> requestAccess() async => access;
  @override
  Future<List<GalleryPhoto>> list() async => photos;
  @override
  Stream<void> get changes => changesController.stream;
}

class FakeNet implements NetworkGate {
  bool wifi = true;
  final c = StreamController<bool>.broadcast();
  @override
  Future<bool> get allowed async => wifi;
  @override
  Stream<bool> get changes => c.stream;
}

class FakeStore implements BackupStore {
  final data = <String, BackupData>{};
  @override
  Future<BackupData> read(String id) async => data[id] ?? const BackupData();
  @override
  Future<void> write(String id, BackupData d) async => data[id] = d;
}

class FakeBackupRepo implements BackupRepository {
  final vaultHas = <String>{};
  final uploaded = <String>[];
  Object? failWith;

  @override
  Future<List<String>> missing(List<String> hashes) async => [
    for (final h in hashes)
      if (!vaultHas.contains(h)) h,
  ];

  @override
  Future<bool> upload({
    required Uint8List data,
    required String filename,
    required DateTime takenAt,
    required Future<PhotoVersions> Function() versions,
  }) async {
    if (failWith != null) throw failWith!;
    uploaded.add(filename);
    return true;
  }
}

class StubTimeline extends TimelineController {
  @override
  Future<TimelineState> build() async => TimelineState();
  @override
  Future<void> refresh() async {}
}

void main() {
  late Directory dir;
  late FakeNet net;
  late FakeStore store;
  late FakeBackupRepo repo;
  late FakeGallery gallery;

  GalleryPhoto photo(String name, String content) {
    final f = File('${dir.path}/$name')..writeAsStringSync(content);
    return GalleryPhoto(
      id: name,
      takenAt: DateTime(2024),
      filename: name,
      file: () async => f,
      versions: () async => PhotoVersions(
        thumb: Uint8List(0),
        inter: Uint8List(0),
        width: 4,
        height: 3,
      ),
    );
  }

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: <Override>[
        activeProfileIdProvider.overrideWithValue('p1'),
        galleryProvider.overrideWithValue(gallery),
        networkGateProvider.overrideWithValue(net),
        backupStoreProvider.overrideWithValue(store),
        backupRepositoryProvider.overrideWithValue(repo),
        timelineProvider.overrideWith(StubTimeline.new),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 500));

  setUp(() {
    dir = Directory.systemTemp.createTempSync('backup_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    net = FakeNet();
    store = FakeStore();
    repo = FakeBackupRepo();
    gallery = FakeGallery([photo('a.jpg', 'aaa'), photo('b.jpg', 'bbb')]);
  });

  test('uploads only what the vault lacks, once', () async {
    repo.vaultHas.add(sha256.convert('bbb'.codeUnits).toString());
    final c = container();
    c.read(unlockedProvider.notifier).set(true);
    await c.read(backupProvider.notifier).setEnabled(true);
    await settle();

    expect(repo.uploaded, ['a.jpg']);
    expect(c.read(backupProvider).status, BackupStatus.upToDate);
    expect(store.data['p1']!.done, {'a.jpg', 'b.jpg'});

    // A new picture: only it goes up.
    gallery.photos = [photo('c.jpg', 'ccc'), ...gallery.photos];
    gallery.changesController.add(null);
    await settle();
    expect(repo.uploaded, ['a.jpg', 'c.jpg']);
  });

  test('never uses mobile data and resumes on Wi-Fi', () async {
    net.wifi = false;
    final c = container();
    c.read(unlockedProvider.notifier).set(true);
    await c.read(backupProvider.notifier).setEnabled(true);
    await settle();
    expect(repo.uploaded, isEmpty);
    expect(c.read(backupProvider).status, BackupStatus.waitingForWifi);

    net.wifi = true;
    net.c.add(true);
    await settle();
    expect(repo.uploaded, ['a.jpg', 'b.jpg']);
  });

  test('waits for the vault to be unlocked', () async {
    final c = container();
    await c.read(backupProvider.notifier).setEnabled(true);
    await settle();
    expect(repo.uploaded, isEmpty);
    expect(c.read(backupProvider).status, BackupStatus.waitingForServer);

    c.read(unlockedProvider.notifier).set(true);
    await settle();
    expect(repo.uploaded, ['a.jpg', 'b.jpg']);
  });

  test('refused permission leaves backup off', () async {
    gallery.access = false;
    final c = container();
    await c.read(backupProvider.notifier).setEnabled(true);
    expect(c.read(backupProvider).status, BackupStatus.needsPermission);
    expect(store.data['p1'], isNull);
  });

  test('a network failure is retried, a rejected file is skipped', () async {
    final c = container();
    c.read(unlockedProvider.notifier).set(true);
    repo.failWith = ConnectException(Code.unavailable, 'down');
    await c.read(backupProvider.notifier).setEnabled(true);
    await settle();
    expect(c.read(backupProvider).status, BackupStatus.failed);
    expect(store.data['p1']!.done, isEmpty);

    repo.failWith = ConnectException(Code.invalidArgument, 'bad file');
    await c.read(backupProvider.notifier).sync();
    await settle();
    expect(c.read(backupProvider).status, BackupStatus.upToDate);
    expect(store.data['p1']!.done, {'a.jpg', 'b.jpg'});
  });
}
