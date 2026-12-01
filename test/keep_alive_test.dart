import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/background/keep_alive.dart';
import 'package:umbela_app/core/backup/backup_controller.dart';
import 'package:umbela_app/core/providers.dart';

class FakeKeepAlive implements KeepAlive {
  final log = <String>[];
  @override
  Future<void> show(String text) async => log.add(text);
  @override
  Future<void> stop() async => log.add('stop');
}

class FakeBackup extends BackupController {
  @override
  BackupState build() => const BackupState();
  void set(BackupStatus s) => state = BackupState(status: s);
}

void main() {
  test('notice follows the session and the upload', () async {
    final keep = FakeKeepAlive();
    final c = ProviderContainer(
      overrides: [
        keepAliveProvider.overrideWithValue(keep),
        backupProvider.overrideWith(FakeBackup.new),
      ],
    );
    addTearDown(c.dispose);
    c.read(keepAliveControllerProvider);
    await Future<void>.delayed(Duration.zero);
    expect(keep.log, isEmpty); // locked: nothing to show

    c.read(sessionTokenProvider.notifier).set('t');
    await Future<void>.delayed(Duration.zero);
    expect(keep.log, [unlockedNotice]);

    (c.read(backupProvider.notifier) as FakeBackup).set(BackupStatus.uploading);
    await Future<void>.delayed(Duration.zero);
    expect(keep.log.last, uploadingNotice);

    (c.read(backupProvider.notifier) as FakeBackup).set(BackupStatus.upToDate);
    await Future<void>.delayed(Duration.zero);
    expect(keep.log.last, unlockedNotice);

    c.read(sessionTokenProvider.notifier).clear();
    await Future<void>.delayed(Duration.zero);
    expect(keep.log.last, 'stop');
  });
}
