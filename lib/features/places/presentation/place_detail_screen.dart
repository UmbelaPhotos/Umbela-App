import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo_grid.dart';
import '../../viewer/presentation/photo_viewer_screen.dart';

class PlaceArgs {
  const PlaceArgs({required this.name, required this.photoCount});
  final String name;
  final int photoCount;
}

/// The photos of one marker of the map, by date, like an album.
class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({super.key, required this.placeIds, this.args});

  /// Place ids joined with commas: a cluster opens all of them together.
  final String placeIds;
  final PlaceArgs? args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(placePhotosProvider(placeIds));
    final count = photos.value?.length ?? args?.photoCount ?? 0;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: PullRefresh(
        onRefresh: () => reloadProvider(ref, placePhotosProvider(placeIds)),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _Header(args?.name ?? '', count)),
            ...photos.when(
              skipLoadingOnReload: true,
              loading: () => [
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [
                SliverFillRemaining(
                  child: Center(
                    child: Text(
                      'Could not load. Pull down to retry.\n$e',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
              data: (list) => [
                ...timelineSlivers(list, (p) => openPhoto(context, p, list)),
                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.name, this.count);
  final String name;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 10,
        16,
        20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.r28),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RoundBackButton(),
          const SizedBox(height: 8),
          Text(
            name,
            key: const ValueKey('place-title'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$count photos',
            style: const TextStyle(fontSize: 12.5, color: AppColors.stem),
          ),
        ],
      ),
    );
  }
}
