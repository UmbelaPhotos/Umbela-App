import 'dart:typed_data';

import 'clip.dart';

/// A face joins a person, and two people are merged, at least this similar.
const _matchThreshold = 0.4;

class _Person {
  _Person(this.id, this.name, this.centroid);

  final String id;
  String name;
  Float32List centroid;
  int samples = 1;
  final photos = <String>{};
}

Float32List _mean(Float32List a, int na, Float32List b, int nb) =>
    normalized([for (var i = 0; i < a.length; i++) a[i] * na + b[i] * nb]);

/// Sorts faces into people, in memory. The server does the same.
class Groups {
  final _people = <String, _Person>{};

  /// Counts a face that is of the person [id].
  void add(String id, String name, String photoId, Float32List embedding) {
    final person = _people[id];
    if (person == null) {
      _people[id] = _Person(id, name, embedding)..photos.add(photoId);
      return;
    }
    person.centroid = _mean(person.centroid, person.samples, embedding, 1);
    person.samples++;
    person.photos.add(photoId);
  }

  /// Who the face is, among the people not in [skip].
  String? match(Float32List embedding, Set<String> skip) {
    String? best;
    var bestSimilarity = _matchThreshold;
    for (final p in _people.values) {
      if (skip.contains(p.id)) continue;
      final s = similarity(p.centroid, embedding);
      if (s >= bestSimilarity) {
        best = p.id;
        bestSimilarity = s;
      }
    }
    return best;
  }

  /// The people to merge, the bigger one keeping its id. Never two who appear
  /// together in a photo or have different names.
  List<({String into, String from})> joins() {
    final people = _people.values.toList()
      ..sort((a, b) => b.samples.compareTo(a.samples));
    final joins = <({String into, String from})>[];
    final gone = <String>{};
    for (var i = 0; i < people.length; i++) {
      final a = people[i];
      if (gone.contains(a.id)) continue;
      for (final b in people.skip(i + 1)) {
        if (gone.contains(b.id) ||
            similarity(a.centroid, b.centroid) < _matchThreshold ||
            (a.name.isNotEmpty && b.name.isNotEmpty && a.name != b.name) ||
            b.photos.any(a.photos.contains)) {
          continue;
        }
        a.centroid = _mean(a.centroid, a.samples, b.centroid, b.samples);
        a.samples += b.samples;
        if (a.name.isEmpty) a.name = b.name;
        a.photos.addAll(b.photos);
        gone.add(b.id);
        joins.add((into: a.id, from: b.id));
      }
    }
    gone.forEach(_people.remove);
    return joins;
  }
}
