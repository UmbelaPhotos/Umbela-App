import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'socks5.dart';
import 'tor_proxy_service.dart';
import 'tunnel_socket.dart';

/// An [HttpClient] whose every connection is a SOCKS5 tunnel through [tor].
/// Host names go to Tor unresolved, so DNS never leaves the device.
/// `https` URLs get TLS on top of the tunnel; `http` ones go as they are.
HttpClient torHttpClient(
  TorProxyService tor, {
  SecurityContext? context,
  bool Function(X509Certificate cert, String host)? acceptCertificate,
}) =>
    HttpClient()
      ..findProxy = ((_) => 'DIRECT')
      ..connectionFactory = (uri, _, _) {
        final tunnel = socks5Connect(
          proxyHost: tor.socksHost,
          proxyPort: tor.socksPort,
          targetHost: uri.host,
          targetPort: uri.port,
        );
        final socket = uri.scheme == 'https'
            ? tunnel.then(
                (t) => _secure(t, uri.host, context, acceptCertificate),
              )
            : tunnel.then<Socket>(TunnelSocket.new);
        return Future.value(ConnectionTask.fromSocket(socket, () {}));
      };

/// `SecureSocket.secure` needs a native socket, which [TunnelSocket] is not.
/// So the tunnel is bridged to a loopback socket pair and TLS runs on the
/// native end. Only ciphertext crosses the loopback.
Future<Socket> _secure(
  Socks5Tunnel tunnel,
  String host,
  SecurityContext? context,
  bool Function(X509Certificate cert, String host)? accept,
) async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  try {
    final accepted = Completer<Socket>();
    server.listen((s) {
      if (accepted.isCompleted) {
        s.destroy();
      } else {
        accepted.complete(s);
      }
    });
    final local = await Socket.connect(server.address, server.port);
    final peer = await accepted.future;

    tunnel.incoming.listen(
      (data) => peer.add(data is Uint8List ? data : Uint8List.fromList(data)),
      onDone: peer.destroy,
      onError: (_) => peer.destroy(),
      cancelOnError: true,
    );
    peer.listen(
      tunnel.socket.add,
      onDone: tunnel.socket.destroy,
      onError: (_) => tunnel.socket.destroy(),
      cancelOnError: true,
    );
    return await SecureSocket.secure(
      local,
      host: host,
      context: context,
      onBadCertificate: accept == null ? null : (cert) => accept(cert, host),
    );
  } catch (_) {
    tunnel.socket.destroy();
    rethrow;
  } finally {
    await server.close();
  }
}
