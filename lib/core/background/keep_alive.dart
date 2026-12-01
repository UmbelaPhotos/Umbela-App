import 'dart:io';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../backup/backup_controller.dart';
import '../providers.dart';

/// Keeps the app process alive with a visible notification, so Tor and the
/// photo upload are not frozen the moment the user leaves the app.
abstract class KeepAlive {
  Future<void> show(String text);
  Future<void> stop();
}

class NoopKeepAlive implements KeepAlive {
  @override
  Future<void> show(String text) async {}
  @override
  Future<void> stop() async {}
}

/// The service runs no Dart code of its own: the app keeps working in its
/// main isolate, the service only raises the process priority.
@pragma('vm:entry-point')
void _serviceEntry() => FlutterForegroundTask.setTaskHandler(_IdleHandler());

class _IdleHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}
  @override
  void onRepeatEvent(DateTime timestamp) {}
  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}
}

class ForegroundServiceKeepAlive implements KeepAlive {
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    // Android 13+ hides the notification without this permission.
    await FlutterForegroundTask.requestNotificationPermission();
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'umbela_service',
        channelName: 'Umbela',
        channelDescription: 'Muestra que tu servicio está en uso.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  @override
  Future<void> show(String text) async {
    if (!Platform.isAndroid) return;
    await _init();
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'Umbela',
        notificationText: text,
      );
    } else {
      await FlutterForegroundTask.startService(
        serviceId: 4711,
        serviceTypes: [ForegroundServiceTypes.dataSync],
        notificationTitle: 'Umbela',
        notificationText: text,
        callback: _serviceEntry,
      );
    }
  }

  @override
  Future<void> stop() async {
    if (!Platform.isAndroid) return;
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }
}

final keepAliveProvider = Provider<KeepAlive>(
  (_) => useMock ? NoopKeepAlive() : ForegroundServiceKeepAlive(),
);

const unlockedNotice = 'Tu servicio está desbloqueado';
const uploadingNotice = 'Subiendo fotos…';

/// Shows the notification while the vault is unlocked, and "uploading" while
/// photos go up. Locking removes it, and with it the reason to stay alive.
final keepAliveControllerProvider = Provider<void>((ref) {
  final keep = ref.watch(keepAliveProvider);
  String? shown;

  Future<void> apply() async {
    final unlocked = ref.read(sessionTokenProvider) != null;
    final uploading = ref.read(backupProvider).status == BackupStatus.uploading;
    final want = !unlocked
        ? null
        : (uploading ? uploadingNotice : unlockedNotice);
    if (want == shown) return;
    shown = want;
    try {
      await (want == null ? keep.stop() : keep.show(want));
    } catch (_) {
      shown = null; // try again on the next change
    }
  }

  ref.listen(sessionTokenProvider, (_, _) => apply());
  ref.listen(backupProvider.select((s) => s.status), (_, _) => apply());
  ref.onDispose(() => keep.stop());
  apply();
});
