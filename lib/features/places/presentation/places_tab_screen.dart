import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/data/models.dart';
import '../../../core/map/place_clusters.dart';
import '../../../core/providers.dart';
import '../../../core/utils/thumb_interest.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/map_widgets.dart';
import 'place_detail_screen.dart';

class PlacesTabScreen extends ConsumerStatefulWidget {
  const PlacesTabScreen({super.key});

  @override
  ConsumerState<PlacesTabScreen> createState() => _PlacesTabScreenState();
}

class _PlacesTabScreenState extends ConsumerState<PlacesTabScreen> {
  bool _alertOpen = false;
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    ref.invalidate(placePhotosProvider);
    await reloadProvider(ref, placesProvider);
    if (mounted) setState(() => _refreshing = false);
  }

  Future<void> _alert(Object error) async {
    if (_alertOpen) return;
    _alertOpen = true;
    final retry = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r28),
        ),
        title: const Text('Map unavailable'),
        content: Text(
          'The map could not be loaded through Tor.\n\n$error',
          maxLines: 8,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
    _alertOpen = false;
    if (retry == true) ref.invalidate(mapStyleProvider);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(mapStyleProvider, (_, next) {
      if (next.hasError && !next.isLoading) _alert(next.error!);
    });
    final places = ref.watch(placesProvider);
    final map = ref.watch(mapStyleProvider);
    final style = map.value;
    return ColoredBox(
      color: AppColors.background,
      child: places.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => SafeArea(
          child: ErrorView(
            error: e,
            onRetry: () => reloadProvider(ref, placesProvider),
          ),
        ),
        data: (list) => Stack(
          children: [
            Positioned.fill(
              child: style == null
                  ? const CustomPaint(painter: GridMapPainter())
                  : _TileMap(style, ref.watch(tileStorageProvider), list),
            ),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: AppHeader(translucent: true),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 76,
              right: 16,
              child: _RefreshButton(busy: _refreshing, onTap: _refresh),
            ),
            if (map.isLoading)
              const Positioned(
                left: 0,
                right: 0,
                bottom: 130,
                child: Center(child: _LoadingPill()),
              ),
          ],
        ),
      ),
    );
  }
}

class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.busy, required this.onTap});
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('places-refresh'),
      onTap: busy ? null : onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [BoxShadow(color: Color(0x30000000), blurRadius: 8)],
        ),
        child: Center(
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, color: AppColors.ink),
        ),
      ),
    );
  }
}

class _LoadingPill extends StatelessWidget {
  const _LoadingPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.r28),
        boxShadow: const [BoxShadow(color: Color(0x30000000), blurRadius: 8)],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text(
            'Loading map over Tor…',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// A marker opens its photos only from this zoom; below it, a tap zooms in.
const _openZoom = 15.0;

/// Where the map starts and the lowest zoom it allows.
const _worldZoom = 2.0;

class _TileMap extends StatefulWidget {
  const _TileMap(this.style, this.storage, this.places);
  final Style style;
  final ByteStorage storage;
  final List<Place> places;

  @override
  State<_TileMap> createState() => _TileMapState();
}

class _TileMapState extends State<_TileMap>
    with SingleTickerProviderStateMixin {
  final _controller = MapController();
  late final AnimationController _fly;
  LatLng _from = const LatLng(0, 0), _to = const LatLng(0, 0);
  double _fromZoom = 0, _toZoom = 0;

  /// Whole zoom level the clusters were made for.
  int _level = 2;
  late List<Place> _located;
  late List<PlaceCluster> _clusters;

  @override
  void initState() {
    super.initState();
    _fly = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..addListener(_flyStep);
    _prepare();
  }

  @override
  void didUpdateWidget(_TileMap old) {
    super.didUpdateWidget(old);
    if (old.places != widget.places) _prepare();
  }

  @override
  void dispose() {
    _fly.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _prepare() {
    // Photos without a location arrive as 0, 0 and have no marker.
    _located = [
      for (final p in widget.places)
        if (p.latitude != 0 || p.longitude != 0) p,
    ];
    _clusters = clusterPlaces(_located, _level);
  }

  void _setLevel(double zoom) {
    final level = zoom.floor();
    if (level == _level) return;
    setState(() {
      _level = level;
      _clusters = clusterPlaces(_located, level);
    });
  }

  void _flyStep() {
    final t = Curves.easeInOut.transform(_fly.value);
    _controller.move(
      LatLng(
        _from.latitude + (_to.latitude - _from.latitude) * t,
        _from.longitude + (_to.longitude - _from.longitude) * t,
      ),
      _fromZoom + (_toZoom - _fromZoom) * t,
    );
  }

  void _flyTo(LatLng center, double zoom) {
    final camera = _controller.camera;
    _from = camera.center;
    _fromZoom = camera.zoom;
    _to = center;
    _toZoom = zoom;
    _fly.forward(from: 0);
  }

  void _tap(PlaceCluster c) {
    final camera = _controller.camera;
    if (camera.zoom < _openZoom - 0.1) {
      if (c.places.length == 1) {
        _flyTo(LatLng(c.latitude, c.longitude), _openZoom);
        return;
      }
      final fit = CameraFit.coordinates(
        coordinates: [
          for (final p in c.places) LatLng(p.latitude, p.longitude),
        ],
        padding: const EdgeInsets.all(80),
        maxZoom: _openZoom,
      ).fit(camera);
      final zoom = fit.zoom > camera.zoom
          ? fit.zoom
          : math.min(camera.zoom + 1, _openZoom);
      _flyTo(fit.center, zoom);
      return;
    }
    context.push(
      '/place/${c.key}',
      extra: PlaceArgs(
        name: c.places.length == 1 ? c.cover.name : '${c.places.length} places',
        photoCount: c.photoCount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        // A fixed world view: the first tiles asked for say nothing about
        // where the photos are. Below this zoom the world repeats.
        initialCenter: const LatLng(0, 0),
        initialZoom: _worldZoom,
        minZoom: _worldZoom,
        maxZoom: 18,
        cameraConstraint: CameraConstraint.containCenter(
          bounds: LatLngBounds(const LatLng(-85, -180), const LatLng(85, 180)),
        ),
        onMapReady: () => _setLevel(_controller.camera.zoom),
        onPositionChanged: (camera, _) => _setLevel(camera.zoom),
      ),
      children: [
        VectorTileLayer(
          theme: widget.style.theme,
          storage: widget.storage,
          sprites: widget.style.sprites,
          tileProviders: widget.style.providers,
          // Tor is slow: draw coarser tiles while the right ones arrive.
          maximumTileSubstitutionDifference: 3,
        ),
        MarkerLayer(
          markers: [
            for (final c in _clusters)
              Marker(
                key: ValueKey('cluster-${c.key}'),
                point: LatLng(c.latitude, c.longitude),
                width: 56,
                height: 56,
                child: _PhotoMarker(c, onTap: () => _tap(c)),
              ),
          ],
        ),
        // Under the glass bar of the tabs, in the strip below it.
        Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: math.max(
              0,
              (12 + MediaQuery.of(context).padding.bottom - 16) / 2 + 3,
            ),
          ),
          child: SimpleAttributionLayer.singleLink(
            text: 'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
            textStyle: const TextStyle(fontSize: 10),
            alignment: Alignment.bottomLeft,
            backgroundColor: const Color(0xCCFFFFFF),
          ),
        ),
      ],
    );
  }
}

/// The cover photo of a place or cluster, round and filling the circle.
class _PhotoMarker extends ConsumerWidget {
  const _PhotoMarker(this.cluster, {required this.onTap});
  final PlaceCluster cluster;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = cluster.cover.coverPhotoId;
    if (id.isNotEmpty) thumbInterest.pin(id);
    final bytes = id.isEmpty ? null : ref.watch(thumbnailProvider(id)).value;
    return GestureDetector(
      key: ValueKey('pin-${cluster.key}'),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.inputBg,
                boxShadow: [BoxShadow(color: Color(0x50000000), blurRadius: 6)],
              ),
              child: ClipOval(
                child: bytes == null || bytes.isEmpty
                    ? const Icon(
                        AppIcons.image,
                        size: 20,
                        color: AppColors.stem,
                      )
                    : Image.memory(
                        bytes,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        cacheWidth: 160,
                      ),
              ),
            ),
          ),
          if (cluster.photoCount > 1)
            Positioned(
              right: -4,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${cluster.photoCount}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
