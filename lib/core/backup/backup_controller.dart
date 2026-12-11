import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:connectrpc/connect.dart' show Code, ConnectException;
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../timeline/timeline_controller.dart';
import 'backup_store.dart';
import 'gallery.dart';

final galleryProvider = Provider<Gallery>((_) => PhotoManagerGallery());
final networkGateProvider = Provider<NetworkGate>(
  (_) => ConnectivityNetworkGate(),
);
final backupStoreProvider = Provider<BackupStore>((_) => FileBackupStore());

enum BackupStatus {
  off,
  needsPermission,
  waitingForWifi,
  waitingForServer,
  uploading,
  upToDate,
  failed,
}

class BackupState {
  const BackupState({
    this.status = BackupStatus.off,
    this.pending = 0,
    this.sent = 0,
    this.error,
  });
  final BackupStatus status;

  /// Why the last pass failed, in words for the user.
  final String? error;

  /// Photos found that the phone had not sent yet, in this pass.
  final int pending;
  final int sent;

  bool get enabled =>
      status != BackupStatus.off && status != BackupStatus.needsPermission;
}

/// Sends the phone's photos (existing and new) to the vault, only on Wi-Fi.
/// It works while the app is open and unlocked: the vault only accepts
/// uploads with a live session.
class BackupController extends Notifier<BackupState> {
  /// Photos handled per round trip to the server.
  static const _batch = 20;

  /// The server refuses bodies above 64 MB.
  static const _maxBytes = 60 << 20;

  BackupData _data = const BackupData();
  String? _profile;
  bool _running = false;
  bool _again = false;
  Timer? _retry;
  StreamSubscription<void>? _galleryWatch;
  StreamSubscription<bool>? _netWatch;

  @override
  BackupState build() {
    final profile = ref.watch(activeProfileIdProvider);
    _profile = profile;
    _data = const BackupData();
    ref.onDispose(_stopWatching);
    // Unlocking (and relocking) is the cue to start (or stop).
    // A renewed token is not a new unlock, so only the change matters.
    ref.listen(unlockedProvider, (_, unlocked) {
      if (unlocked) unawaited(sync());
    });
    if (profile != null) unawaited(_load(profile));
    return const BackupState();
  }

  Future<void> _load(String profile) async {
    final data = await ref.read(backupStoreProvider).read(profile);
    if (!ref.mounted || _profile != profile) return;
    _data = data;
    if (!data.enabled) return;
    state = const BackupState(status: BackupStatus.waitingForServer);
    _startWatching();
    unawaited(sync());
  }

  Future<void> setEnabled(bool on) async {
    final profile = _profile;
    if (profile == null) return;
    if (on) {
      if (!await ref.read(galleryProvider).requestAccess()) {
        if (ref.mounted) {
          state = const BackupState(status: BackupStatus.needsPermission);
        }
        return;
      }
    }
    _data = BackupData(enabled: on, done: _data.done);
    await ref.read(backupStoreProvider).write(profile, _data);
    if (!ref.mounted) return;
    if (on) {
      state = const BackupState(status: BackupStatus.waitingForServer);
      _startWatching();
      unawaited(sync());
    } else {
      _retry?.cancel();
      _stopWatching();
      state = const BackupState();
    }
  }

  void _startWatching() {
    _galleryWatch ??= ref.read(galleryProvider).changes.listen((_) => sync());
    _netWatch ??= ref.read(networkGateProvider).changes.listen((ok) {
      if (ok) sync();
    });
  }

  void _stopWatching() {
    _galleryWatch?.cancel();
    _galleryWatch = null;
    _netWatch?.cancel();
    _netWatch = null;
    _retry?.cancel();
  }

  /// One pass over the gallery. Safe to call any time: it does nothing unless
  /// backup is on, the vault is unlocked and the phone is on Wi-Fi.
  Future<void> sync() async {
    if (!_data.enabled || _profile == null) return;
    if (_running) {
      _again = true; // something new arrived mid-pass
      return;
    }
    _running = true;
    final profile = _profile!;
    try {
      do {
        _again = false;
        await _pass(profile);
      } while (_again && _canGo(profile));
    } catch (e, st) {
      debugPrint('backup failed: $e\n$st');
      if (!ref.mounted) return;
      state = BackupState(
        error: _isAuth(e) ? null : _why(e),
        status: _isAuth(e)
            ? BackupStatus.waitingForServer
            : BackupStatus.failed,
        pending: state.pending,
        sent: state.sent,
      );
      // A dropped circuit is normal over Tor: try again in a minute.
      if (!_isAuth(e)) {
        _retry?.cancel();
        _retry = Timer(const Duration(minutes: 1), sync);
      }
    } finally {
      _running = false;
    }
  }

  /// What went wrong, short enough for the settings sheet.
  static String _why(Object e) {
    if (e is ConnectException) {
      if (e.code == Code.unimplemented) {
        return 'the server does not support photo uploads, update and restart it';
      }
      return '${e.code.name}: ${e.message}';
    }
    return e.toString();
  }

  bool _isAuth(Object e) =>
      e is ConnectException && e.code == Code.unauthenticated;

  bool _canGo(String profile) =>
      ref.mounted &&
      _profile == profile &&
      _data.enabled &&
      ref.read(sessionTokenProvider) != null;

  Future<void> _pass(String profile) async {
    if (!_canGo(profile)) {
      if (ref.mounted && _data.enabled) {
        state = const BackupState(status: BackupStatus.waitingForServer);
      }
      return;
    }
    if (!await ref.read(networkGateProvider).allowed) {
      state = const BackupState(status: BackupStatus.waitingForWifi);
      return;
    }
    final gallery = ref.read(galleryProvider);
    if (!await gallery.requestAccess()) {
      state = const BackupState(status: BackupStatus.needsPermission);
      return;
    }
    final todo = [
      for (final p in await gallery.list())
        if (!_data.done.contains(p.id)) p,
    ];
    if (todo.isEmpty) {
      state = const BackupState(status: BackupStatus.upToDate);
      return;
    }

    final repo = ref.read(backupRepositoryProvider);
    final done = {..._data.done};
    var sent = 0;
    var lastRefresh = DateTime.now();
    state = BackupState(status: BackupStatus.uploading, pending: todo.length);

    for (var i = 0; i < todo.length; i += _batch) {
      if (!_canGo(profile) || !await ref.read(networkGateProvider).allowed) {
        await _save(profile, done);
        state = const BackupState(status: BackupStatus.waitingForWifi);
        return;
      }
      final group = todo.skip(i).take(_batch);

      // Hash first so the vault only receives what it lacks.
      final hashes = <String, ({GalleryPhoto photo, File file})>{};
      for (final p in group) {
        final file = await p.file();
        if (file == null || await file.length() > _maxBytes) {
          done.add(p.id); // nothing we can send
          continue;
        }
        final hash = (await sha256.bind(file.openRead()).first).toString();
        hashes[hash] = (photo: p, file: file);
      }
      final missing = hashes.isEmpty
          ? const <String>[]
          : (await repo.missing(hashes.keys.toList())).toSet().toList();
      for (final entry in hashes.entries) {
        final p = entry.value.photo;
        if (missing.contains(entry.key)) {
          try {
            final ok = await repo.upload(
              data: await entry.value.file.readAsBytes(),
              filename: p.filename,
              takenAt: p.takenAt,
            );
            if (ok) sent++;
          } on ConnectException catch (e) {
            // This file is not accepted: skip it for good. Anything else
            // (network, locked vault) stops the pass and is retried.
            if (e.code != Code.invalidArgument) rethrow;
          }
        }
        done.add(p.id);
        if (!ref.mounted) return;
        state = BackupState(
          status: BackupStatus.uploading,
          pending: todo.length,
          sent: sent,
        );
      }
      await _save(profile, done);
      if (sent > 0 &&
          DateTime.now().difference(lastRefresh) >
              const Duration(seconds: 30)) {
        lastRefresh = DateTime.now();
        unawaited(ref.read(timelineProvider.notifier).refresh());
      }
    }
    if (!ref.mounted) return;
    state = BackupState(
      status: BackupStatus.upToDate,
      pending: todo.length,
      sent: sent,
    );
    if (sent > 0) unawaited(ref.read(timelineProvider.notifier).refresh());
  }

  Future<void> _save(String profile, Set<String> done) async {
    _data = BackupData(enabled: _data.enabled, done: done);
    await ref.read(backupStoreProvider).write(profile, _data);
  }
}

final backupProvider = NotifierProvider<BackupController, BackupState>(
  BackupController.new,
);
