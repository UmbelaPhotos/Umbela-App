import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/data/models.dart';
import 'package:umbela_app/core/data/repositories.dart';
import 'package:umbela_app/core/providers.dart';
import 'package:umbela_app/core/storage/cache_codecs.dart';
import 'package:umbela_app/core/storage/encrypted_cache.dart';

class FakePeople implements PeopleRepository {
  FakePeople(this.name);
  String name;
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<List<Person>> list() async {
    calls++;
    await gate?.future;
    return [Person(id: 'p1', name: name, photoCount: 3, coverPhotoId: 'c1')];
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test('models survive the trip through the cache codecs', () {
    final details = PhotoDetails(
      photo: Photo(
        id: 'a',
        takenAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        blurhash: 'LEHV',
        aspect: 0.75,
        tall: true,
      ),
      uploader: 'me',
      placeName: 'Lima',
      iso: 100,
      aperture: 1.8,
      encryptedAtRest: true,
      favorite: true,
      faces: [
        const FaceInPhoto(personId: 'p', name: 'Ana', confidence: 0.9, seed: 4),
      ],
      latitude: -12.04,
      longitude: -77.03,
      width: 4000,
      height: 3000,
      title: 't',
      description: 'd',
      addedAt: DateTime.fromMillisecondsSinceEpoch(1700000100000),
      modelResults: [
        ModelResults(
          modelName: 'yolo',
          type: AiModelType.detection,
          detections: [
            Detection(
              label: 'dog',
              confidence: 0.5,
              box: const Rect.fromLTRB(0.1, 0.2, 0.3, 0.4),
            ),
          ],
          classifications: [const Classification(label: 'pet', confidence: 1)],
        ),
      ],
    );
    final back = photoDetailsCodec.decode(photoDetailsCodec.encode(details));
    expect(back.photo.id, 'a');
    expect(back.photo.tall, isTrue);
    expect(back.placeName, 'Lima');
    expect(back.faces.single.name, 'Ana');
    expect(back.addedAt, details.addedAt);
    expect(back.modelResults.single.detections.single.box.right, 0.3);
    expect(back.modelResults.single.classifications.single.label, 'pet');
  });

  test('the first ask answers from disk and the server updates it behind',
      () async {
    final dir = Directory.systemTemp.createTempSync('umbela_lists');
    addTearDown(() => dir.deleteSync(recursive: true));
    final cache = AppCache(dir, Uint8List(32));
    addTearDown(cache.close);

    ProviderContainer open(FakePeople repo) {
      final c = ProviderContainer(
        overrides: [
          peopleRepositoryProvider.overrideWithValue(repo),
          appCacheProvider.overrideWith((ref) => cache),
        ],
      );
      addTearDown(c.dispose);
      c.read(sessionTokenProvider.notifier).set('t');
      return c;
    }

    final first = open(FakePeople('Ana'));
    expect((await first.read(peopleProvider.future)).single.name, 'Ana');
    await cache.data.size();

    final repo = FakePeople('Ana María')..gate = Completer();
    final second = open(repo);
    final shown = await second.read(peopleProvider.future);
    expect(shown.single.name, 'Ana');
    repo.gate!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final updated = await second.read(peopleProvider.future);
    expect(updated.single.name, 'Ana María');
    expect(repo.calls, 1);

    // A later ask (pull to refresh) goes to the server, not to the disk.
    repo.name = 'Ana M.';
    second.invalidate(peopleProvider);
    expect((await second.read(peopleProvider.future)).single.name, 'Ana M.');
  });
}
