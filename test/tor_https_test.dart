import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/network/tor_http.dart';
import 'package:umbela_app/core/network/tor_proxy_service.dart';

class _Tor implements TorProxyService {
  _Tor(this.socksPort);
  @override
  final int socksPort;
  @override
  String get socksHost => '127.0.0.1';
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

void main() {
  test('https goes through the SOCKS tunnel with TLS', () async {
    final ctx = SecurityContext()
      ..useCertificateChain('/tmp/claude-1000/s/721175862550/scratchpad/c.pem')
      ..usePrivateKey('/tmp/claude-1000/s/721175862550/scratchpad/k.pem');
    final web = await HttpServer.bindSecure('127.0.0.1', 0, ctx);
    web.listen((r) {
      r.response.write('hola');
      r.response.close();
    });

    final hosts = <String>[];
    final socks = await ServerSocket.bind('127.0.0.1', 0);
    socks.listen((c) async {
      final q = StreamController<int>();
      final sub = c.listen((d) => d.forEach(q.add), onDone: q.close);
      final it = StreamIterator(q.stream);
      Future<List<int>> take(int n) async {
        final o = <int>[];
        while (o.length < n && await it.moveNext()) {
          o.add(it.current);
        }
        return o;
      }

      await take(3);
      c.add([5, 0]);
      final head = await take(5);
      hosts.add(utf8.decode(await take(head[4])));
      await take(2);
      final up = await Socket.connect('127.0.0.1', web.port);
      c.add([5, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
      sub.onData(up.add);
      up.listen((d) => c.add(Uint8List.fromList(d)), onDone: c.close);
    });

    final http = torHttpClient(
      _Tor(socks.port),
      context: SecurityContext(withTrustedRoots: false)
        ..setTrustedCertificates(
          '/tmp/claude-1000/s/721175862550/scratchpad/c.pem',
        ),
    );
    final req = await http.getUrl(Uri.parse('https://map.test:443/x'));
    final res = await req.close();
    expect(await res.transform(utf8.decoder).join(), 'hola');
    expect(hosts, ['map.test']);
  });
}
