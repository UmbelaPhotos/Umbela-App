import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart';

import '../network/tor_http.dart';
import '../network/tor_proxy_service.dart';

/// OpenFreeMap: no API key, so nothing in the requests names this app.
const mapStyleUrl = 'https://tiles.openfreemap.org/styles/liberty';

/// Reads a MapLibre style and everything it points to (TileJSON, sprites,
/// tiles) through Tor. `StyleReader` from vector_map_tiles is not used: it
/// fetches with the global `http.get`, straight from this device's IP.
Future<Style> loadTorMapStyle(TorProxyService tor) async {
  if (tor.status != TorStatus.connected) await tor.start();
  final client = IOClient(torHttpClient(tor));

  final style = jsonDecode(await _getText(client, mapStyleUrl));
  if (style is! Map<String, dynamic> || style['sources'] is! Map) {
    throw FormatException('not a map style: $mapStyleUrl');
  }

  final providers = <String, VectorTileProvider>{};
  for (final MapEntry(:key, :value) in (style['sources'] as Map).entries) {
    if (value is! Map || value['type'] != 'vector') continue;
    final url = value['url'];
    final source = url is String
        ? jsonDecode(await _getText(client, url)) as Map
        : value;
    final tiles = source['tiles'];
    if (tiles is! List || tiles.isEmpty) continue;
    providers[key as String] = TorTileProvider(
      client: client,
      urlTemplate: tiles.first as String,
      minimumZoom: source['minzoom'] as int? ?? 0,
      maximumZoom: source['maxzoom'] as int? ?? 14,
    );
  }
  if (providers.isEmpty) throw StateError('map style has no vector source');

  SpriteStyle? sprites;
  final sprite = style['sprite'];
  if (sprite is String && sprite.isNotEmpty) {
    try {
      final index = jsonDecode(await _getText(client, '$sprite.json'));
      sprites = SpriteStyle(
        atlasProvider: () => _getBytes(client, '$sprite.png'),
        index: SpriteIndexReader().read(index),
      );
    } catch (_) {
      // Without sprites the map still draws, only without icons.
    }
  }

  return Style(
    theme: ThemeReader().read(style),
    providers: TileProviders(providers),
    sprites: sprites,
  );
}

class TorTileProvider extends VectorTileProvider {
  TorTileProvider({
    required this.client,
    required this.urlTemplate,
    required this.minimumZoom,
    required this.maximumZoom,
  });

  final http.Client client;
  final String urlTemplate;
  @override
  final int minimumZoom;
  @override
  final int maximumZoom;
  @override
  TileOffset get tileOffset => TileOffset.DEFAULT;

  @override
  Future<Uint8List> provide(TileIdentity tile) async {
    final url = urlTemplate
        .replaceAll('{z}', '${tile.z}')
        .replaceAll('{x}', '${tile.x}')
        .replaceAll('{y}', '${tile.y}');
    try {
      final res = await client.get(Uri.parse(url));
      if (res.statusCode == 200) return res.bodyBytes;
      throw ProviderException(
        message: 'HTTP ${res.statusCode}: $url',
        statusCode: res.statusCode,
        retryable: res.statusCode >= 500 || res.statusCode == 408
            ? Retryable.retry
            : Retryable.none,
      );
    } on ProviderException {
      rethrow;
    } catch (e) {
      // A Tor circuit dropping mid-request is worth another try.
      throw ProviderException(message: '$e', retryable: Retryable.retry);
    }
  }
}

Future<String> _getText(http.Client client, String url) async =>
    utf8.decode(await _getBytes(client, url));

Future<Uint8List> _getBytes(http.Client client, String url) async {
  final res = await client.get(Uri.parse(url));
  if (res.statusCode != 200) {
    throw http.ClientException('HTTP ${res.statusCode}', Uri.parse(url));
  }
  return res.bodyBytes;
}
