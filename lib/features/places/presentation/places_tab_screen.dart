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
import '../../../core/providers.dart';
import '../../../core/utils/thumb_interest.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/map_widgets.dart';

class PlacesTabScreen extends ConsumerStatefulWidget {
  const PlacesTabScreen({super.key});

  @override
  ConsumerState<PlacesTabScreen> createState() => _PlacesTabScreenState();
}

class _PlacesTabScreenState extends ConsumerState<PlacesTabScreen> {
  bool _alertOpen = false;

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
                  : _TileMap(style, list),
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

class _TileMap extends StatelessWidget {
  const _TileMap(this.style, this.places);
  final Style style;
  final List<Place> places;

  @override
  Widget build(BuildContext context) {
    // Photos without a location arrive as 0, 0 and have no marker.
    final located = [
      for (final p in places)
        if (p.latitude != 0 || p.longitude != 0) p,
    ];
    return FlutterMap(
      options: MapOptions(
        initialCenter: const LatLng(21.12, -101.68),
        initialZoom: 3,
        maxZoom: 18,
        initialCameraFit: located.isEmpty
            ? null
            : CameraFit.coordinates(
                coordinates: [
                  for (final p in located) LatLng(p.latitude, p.longitude),
                ],
                padding: const EdgeInsets.fromLTRB(60, 140, 60, 140),
                maxZoom: 14,
              ),
      ),
      children: [
        VectorTileLayer(
          theme: style.theme,
          sprites: style.sprites,
          tileProviders: style.providers,
          // Tor is slow: draw coarser tiles while the right ones arrive.
          maximumTileSubstitutionDifference: 3,
        ),
        MarkerLayer(
          markers: [
            for (final p in located)
              Marker(
                point: LatLng(p.latitude, p.longitude),
                width: 56,
                height: 56,
                child: _PhotoMarker(p),
              ),
          ],
        ),
        SimpleAttributionLayer.singleLink(
          text: 'OpenFreeMap © OpenStreetMap',
          alignment: Alignment.topRight,
        ),
      ],
    );
  }
}

/// The cover photo of a place, round, with a white ring.
class _PhotoMarker extends ConsumerWidget {
  const _PhotoMarker(this.place);
  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = place.coverPhotoId;
    if (id.isNotEmpty) thumbInterest.pin(id);
    final bytes = id.isEmpty ? null : ref.watch(thumbnailProvider(id)).value;
    return GestureDetector(
      key: ValueKey('pin-${place.id}'),
      onTap: () => context.go('/albums'),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          color: AppColors.inputBg,
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6)],
        ),
        clipBehavior: Clip.antiAlias,
        child: bytes == null || bytes.isEmpty
            ? const Icon(AppIcons.image, size: 20, color: AppColors.stem)
            : Image.memory(
                bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                cacheWidth: 160,
              ),
      ),
    );
  }
}
