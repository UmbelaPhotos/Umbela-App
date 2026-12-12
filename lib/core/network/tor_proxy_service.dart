import 'dart:async';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:tor/tor.dart';

import 'bridges.dart';
import 'onion_auth.dart';

enum TorStatus { disconnected, connecting, connected }

/// Owns the Tor connection and exposes the local SOCKS5 endpoint.
abstract class TorProxyService {
  TorStatus get status;
  Stream<TorStatus> get statusStream;
  String get socksHost;
  int get socksPort;

  Future<void> start();
  Future<void> stop();

  /// Gives Tor the x25519 key that authorizes this phone on [onion]. Call it
  /// after [start] and before connecting.
  Future<void> authorizeOnion(String onion, Uint8List privateKey);

  /// Deletes the key [authorizeOnion] stored for [onion].
  Future<void> forgetOnion(String onion);

  /// Makes the next [start] connect through [lines] (see [parseBridges]);
  /// empty means directly. If Tor is running with other bridges it is
  /// stopped. Returns true when it was, so callers drop connections that
  /// went through it.
  Future<bool> applyBridges(List<String> lines);
}

class _StatusHolder {
  TorStatus _status = TorStatus.disconnected;
  final _controller = StreamController<TorStatus>.broadcast();

  TorStatus get value => _status;
  Stream<TorStatus> get stream => _controller.stream;

  void set(TorStatus s) {
    if (s == _status) return;
    _status = s;
    _controller.add(s);
  }
}

/// Embedded Tor client (Arti) from the Foundation-Devices `tor` plugin.
class ArtiTorProxyService implements TorProxyService {
  final _holder = _StatusHolder();

  @override
  TorStatus get status => _holder.value;
  @override
  Stream<TorStatus> get statusStream => _holder.stream;
  @override
  String get socksHost => '127.0.0.1';
  @override
  int get socksPort => Tor.instance.port;

  Future<void>? _starting;

  // Two callers (warm-up and unlock) share one start.
  @override
  Future<void> start() => _starting ??= _start().whenComplete(
    () => _starting = null,
  );

  Future<void> _start() async {
    _holder.set(TorStatus.connecting);
    try {
      await Tor.init();
      await Tor.instance.start();
      _holder.set(TorStatus.connected);
    } catch (_) {
      _holder.set(TorStatus.disconnected);
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    await Tor.instance.stop();
    _holder.set(TorStatus.disconnected);
  }

  final _bridges = BridgeStore();

  /// What the running (or last started) Tor was told; null before the first.
  List<String>? _applied;

  @override
  Future<bool> applyBridges(List<String> lines) async {
    final before = _applied ?? await _bridges.read();
    final same =
        before.length == lines.length &&
        [for (var i = 0; i < lines.length; i++) before[i] == lines[i]]
            .every((e) => e);
    _applied = lines;
    if (same) return false;
    await _bridges.write(lines);
    if (status == TorStatus.disconnected) return false;
    await stop();
    return true;
  }

  @override
  Future<void> authorizeOnion(String onion, Uint8List privateKey) async {
    // The plugin keeps Arti's state under <app support>/tor_state.
    final base = (await getApplicationSupportDirectory()).path;
    await writeOnionClientAuth(
      stateDir: '$base/tor_state',
      onion: onion,
      privateKey: privateKey,
    );
  }

  @override
  Future<void> forgetOnion(String onion) async {
    final base = (await getApplicationSupportDirectory()).path;
    await deleteOnionClientAuth(stateDir: '$base/tor_state', onion: onion);
  }
}

/// Uses an already-running SOCKS5 proxy (Orbot, system `tor`, ...). Meant for
/// development on emulators.
class ExternalSocksProxyService implements TorProxyService {
  ExternalSocksProxyService({this.host = '127.0.0.1', this.port = 9050});

  final String host;
  final int port;
  final _holder = _StatusHolder();

  @override
  TorStatus get status => _holder.value;
  @override
  Stream<TorStatus> get statusStream => _holder.stream;
  @override
  String get socksHost => host;
  @override
  int get socksPort => port;

  @override
  Future<void> start() async {
    _holder.set(TorStatus.connecting);
    _holder.set(TorStatus.connected);
  }

  @override
  Future<void> stop() async => _holder.set(TorStatus.disconnected);

  /// An external Tor is configured outside the app: put
  /// `<onion>:descriptor:x25519:<key>` in its `ClientOnionAuthDir`.
  @override
  Future<void> authorizeOnion(String onion, Uint8List privateKey) async {}

  @override
  Future<void> forgetOnion(String onion) async {}

  /// Bridges belong to the Tor you run yourself.
  @override
  Future<bool> applyBridges(List<String> lines) async => false;
}
