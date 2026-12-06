import 'dart:io';

import 'package:path_provider/path_provider.dart';

class BridgeParse {
  const BridgeParse(this.lines, [this.error]);

  /// Clean "IP:port FINGERPRINT" lines, ready for Tor.
  final List<String> lines;

  /// What is wrong with the text, in words for the user. Null when fine.
  final String? error;
}

final _addr = RegExp(
  r'^(?:(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})|\[[0-9A-Fa-f:]+\]):(\d{1,5})$',
);
final _fingerprint = RegExp(r'^[0-9A-Fa-f]{40}$');
final _transport = RegExp(
  r'^(obfs\d|snowflake|meek\w*|webtunnel|scramblesuit|conjure)$',
  caseSensitive: false,
);

/// Plain bridges only: `IP:port FINGERPRINT`, one per line. A leading
/// "Bridge" (as bridges.torproject.org shows them) and `#` comments are fine.
BridgeParse parseBridges(String text) {
  final out = <String>[];
  var n = 0;
  for (final raw in text.split('\n')) {
    n++;
    var line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    if (line.toLowerCase().startsWith('bridge ')) line = line.substring(7);
    final parts = line.split(RegExp(r'\s+'));
    if (_transport.hasMatch(parts.first)) {
      return BridgeParse(
        const [],
        'Line $n: only plain bridges are supported (IP:port FINGERPRINT). '
        'obfs4, snowflake and meek are not supported yet.',
      );
    }
    final m = _addr.firstMatch(parts.first);
    final port = m == null ? 0 : int.parse(m.group(5)!);
    final octets = [
      for (var i = 1; i <= 4; i++)
        if (m?.group(i) != null) int.parse(m!.group(i)!),
    ];
    if (m == null || port < 1 || port > 65535 || octets.any((o) => o > 255)) {
      return BridgeParse(
        const [],
        'Line $n: write the address as IP:port, for example 203.0.113.7:443.',
      );
    }
    if (parts.length != 2 || !_fingerprint.hasMatch(parts[1])) {
      return BridgeParse(
        const [],
        'Line $n: the address must be followed by the fingerprint, 40 characters.',
      );
    }
    out.add('${parts.first} ${parts[1].toUpperCase()}');
  }
  return BridgeParse(out);
}

/// The bridge list lives in the file the Tor plugin reads when it starts
/// (see tool/patch_tor_bridges.sh), so saving here is all it takes.
class BridgeStore {
  Future<File> _file() async {
    final base = (await getApplicationSupportDirectory()).path;
    return File('$base/tor_state/bridges.txt');
  }

  Future<List<String>> read() async {
    final f = await _file();
    if (!await f.exists()) return const [];
    return parseBridges(await f.readAsString()).lines;
  }

  Future<void> write(List<String> lines) async {
    final f = await _file();
    if (lines.isEmpty) {
      if (await f.exists()) await f.delete();
      return;
    }
    await f.parent.create(recursive: true);
    await f.writeAsString('${lines.join('\n')}\n');
  }
}
