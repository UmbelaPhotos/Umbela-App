import 'dart:math' as math;

import '../data/models.dart';

/// Places that fall close together on the screen at some zoom level.
class PlaceCluster {
  PlaceCluster(Place first)
    : places = [first],
      latitude = first.latitude,
      longitude = first.longitude,
      photoCount = first.photoCount,
      cover = first;

  final List<Place> places;
  double latitude;
  double longitude;
  int photoCount;

  /// The place with most photos: its cover stands for the whole cluster.
  Place cover;

  String get key => places.map((p) => p.id).join(',');

  void _add(Place p) {
    final total = photoCount + p.photoCount;
    latitude = (latitude * photoCount + p.latitude * p.photoCount) / total;
    longitude = (longitude * photoCount + p.longitude * p.photoCount) / total;
    photoCount = total;
    places.add(p);
    if (p.photoCount > cover.photoCount) cover = p;
  }
}

const _tilePx = 256.0;

/// Groups [places] that are closer than [radiusPx] on a map drawn at
/// [level] (a whole zoom level). A low level has few pixels per kilometre, so
/// the places of a whole city merge; zooming in splits them again.
List<PlaceCluster> clusterPlaces(
  List<Place> places,
  int level, {
  double radiusPx = 56,
}) {
  final world = _tilePx * math.pow(2, level);
  double x(double lon) => (lon + 180) / 360 * world;
  double y(double lat) {
    final s = math.sin(lat.clamp(-85.05, 85.05) * math.pi / 180);
    return (0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * world;
  }

  final sorted = [...places]
    ..sort((a, b) => b.photoCount.compareTo(a.photoCount));
  final clusters = <PlaceCluster>[];
  for (final p in sorted) {
    final px = x(p.longitude), py = y(p.latitude);
    PlaceCluster? home;
    for (final c in clusters) {
      final dx = x(c.longitude) - px, dy = y(c.latitude) - py;
      if (dx * dx + dy * dy <= radiusPx * radiusPx) {
        home = c;
        break;
      }
    }
    if (home == null) {
      clusters.add(PlaceCluster(p));
    } else {
      home._add(p);
    }
  }
  return clusters;
}
