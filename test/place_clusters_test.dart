import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/data/models.dart';
import 'package:umbela_app/core/map/place_clusters.dart';

Place _p(String id, double lat, double lon, int n) =>
    Place(id: id, name: id, photoCount: n, latitude: lat, longitude: lon);

void main() {
  // Three districts of one city, 5 to 10 km apart, and a far-away city.
  final places = [
    _p('centro', 19.43, -99.13, 30),
    _p('norte', 19.50, -99.13, 10),
    _p('sur', 19.36, -99.18, 5),
    _p('tokyo', 35.68, 139.65, 8),
  ];

  test('zooming out merges the places of a city, zooming in splits them', () {
    expect(clusterPlaces(places, 4).length, 2);
    expect(clusterPlaces(places, 9).length, 2);
    expect(clusterPlaces(places, 12).length, 4);
  });

  test('a cluster adds up its photos and takes the biggest cover', () {
    final c = clusterPlaces(places, 4).firstWhere((c) => c.places.length == 3);
    expect(c.photoCount, 45);
    expect(c.cover.id, 'centro');
    expect(c.latitude, closeTo(19.43, 0.05));
    expect(c.key, 'centro,norte,sur');
  });
}
