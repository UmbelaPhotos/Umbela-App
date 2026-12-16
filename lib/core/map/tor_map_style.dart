import 'dart:convert';
import 'dart:io';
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
/// The style and sprites are kept in [dir], so the map draws before Tor is up.
/// The tiles are not: they go in [TileStorage], encrypted.
Future<Style> loadTorMapStyle(TorProxyService tor, Directory dir) async {
  final cache = _MapCache(tor, dir);

  final style = _json(await cache.get(mapStyleUrl));
  if (style is! Map<String, dynamic> || style['sources'] is! Map) {
    throw FormatException('not a map style: $mapStyleUrl');
  }

  final providers = <String, VectorTileProvider>{};
  for (final MapEntry(:key, :value) in (style['sources'] as Map).entries) {
    if (value is! Map || value['type'] != 'vector') continue;
    final url = value['url'];
    var source = value;
    Future<Map>? fresh;
    if (url is String) {
      final saved = await cache.read(url);
      source = _json(saved ?? await cache.refresh(url)) as Map;
      if (saved != null) {
        fresh = cache
            .refresh(url)
            .then((bytes) => _json(bytes) as Map)
            .onError((_, _) => source);
      }
    }
    final tiles = source['tiles'];
    if (tiles is! List || tiles.isEmpty) continue;
    // The tile URL is versioned, so a saved one may be gone.
    final template = (fresh ?? Future.value(source)).then(
      (s) => (s['tiles'] as List).first as String,
    )..ignore();
    providers[key as String] = _TorTileProvider(
      cache: cache,
      urlTemplate: template,
      minimumZoom: source['minzoom'] as int? ?? 0,
      maximumZoom: source['maxzoom'] as int? ?? 14,
    );
  }
  if (providers.isEmpty) throw StateError('map style has no vector source');

  SpriteStyle? sprites;
  final sprite = style['sprite'];
  if (sprite is String && sprite.isNotEmpty) {
    try {
      final index = _json(await cache.get('$sprite.json'));
      sprites = SpriteStyle(
        atlasProvider: () => cache.get('$sprite.png'),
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

class _TorTileProvider extends VectorTileProvider {
  _TorTileProvider({
    required this.cache,
    required this.urlTemplate,
    required this.minimumZoom,
    required this.maximumZoom,
  });

  final _MapCache cache;
  final Future<String> urlTemplate;
  @override
  final int minimumZoom;
  @override
  final int maximumZoom;
  @override
  TileOffset get tileOffset => TileOffset.DEFAULT;

  @override
  Future<Uint8List> provide(TileIdentity tile) async {
    try {
      final url = (await urlTemplate)
          .replaceAll('{z}', '${tile.z}')
          .replaceAll('{x}', '${tile.x}')
          .replaceAll('{y}', '${tile.y}');
      await cache.connect();
      final res = await cache.client.get(Uri.parse(url));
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

class _MapCache {
  _MapCache(this.tor, this.dir) : client = IOClient(torHttpClient(tor));

  final TorProxyService tor;
  final Directory dir;
  final http.Client client;

  Future<void> connect() async {
    if (tor.status != TorStatus.connected) await tor.start();
  }

  File _file(String name) => File('${dir.path}/${Uri.encodeComponent(name)}');

  Future<Uint8List?> read(String name) async {
    final file = _file(name);
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<void> write(String name, Uint8List bytes) async {
    try {
      await dir.create(recursive: true);
      final path = _file(name).path;
      await (await File('$path.tmp').writeAsBytes(bytes)).rename(path);
    } on FileSystemException {
      // The map works without the cache.
    }
  }

  Future<Uint8List> refresh(String url) async {
    await connect();
    final bytes = await _getBytes(client, url);
    await write(url, bytes);
    return bytes;
  }

  /// The saved copy if there is one, refreshed behind for the next time.
  Future<Uint8List> get(String url) async {
    final saved = await read(url);
    if (saved == null) return refresh(url);
    refresh(url).ignore();
    return saved;
  }
}

dynamic _json(Uint8List bytes) => jsonDecode(utf8.decode(bytes));

Future<Uint8List> _getBytes(http.Client client, String url) async {
  final res = await client.get(Uri.parse(url));
  if (res.statusCode != 200) {
    throw http.ClientException('HTTP ${res.statusCode}', Uri.parse(url));
  }
  return res.bodyBytes;
}
