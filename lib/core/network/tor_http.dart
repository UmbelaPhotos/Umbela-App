import 'dart:async';
import 'dart:io';

import 'socks5.dart';
import 'tor_proxy_service.dart';
import 'tunnel_socket.dart';

/// An [HttpClient] whose every connection is a SOCKS5 tunnel through [tor].
/// Host names go to Tor unresolved, so DNS never leaves the device.
HttpClient torHttpClient(TorProxyService tor) => HttpClient()
  ..findProxy = ((_) => 'DIRECT')
  ..connectionFactory = (uri, _, _) {
    final tunnel = socks5Connect(
      proxyHost: tor.socksHost,
      proxyPort: tor.socksPort,
      targetHost: uri.host,
      targetPort: uri.port,
    );
    return Future.value(
      ConnectionTask.fromSocket(tunnel.then<Socket>(TunnelSocket.new), () {}),
    );
  };
