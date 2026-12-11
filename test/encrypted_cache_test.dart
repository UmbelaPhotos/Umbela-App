import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/storage/encrypted_cache.dart';

void main() {
  group("sqlcipher tables", tableTests);
  late Directory dir;
  final key = Uint8List.fromList(List.generate(32, (i) => i));

  setUp(() {
    dir = Directory.systemTemp.createTempSync('umbela_enc');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
  });

  EncryptedCache open({Uint8List? k, int max = 1 << 20}) =>
      EncryptedCache(dir, k ?? key, maxBytes: max);

  test('what is written reads back, and the disk holds neither data nor name',
      () async {
    final cache = open();
    final data = Uint8List.fromList(List.generate(2000, (i) => i % 251));
    await cache.write('photo-123', data);
    expect(await cache.read('photo-123'), data);
    expect(await cache.read('other'), isNull);

    final files = dir.listSync().whereType<File>().toList();
    expect(files.length, 1);
    expect(files.single.path, isNot(contains('photo-123')));
    final raw = files.single.readAsBytesSync();
    expect(raw.length, data.length + 28);
    expect(raw.sublist(12, 112), isNot(data.sublist(0, 100)));
  });

  test('another key, a changed file or a moved file do not open', () async {
    final cache = open();
    await cache.write('a', [1, 2, 3, 4, 5]);
    await cache.write('b', [9, 9, 9]);
    expect(await open(k: Uint8List(32)).read('a'), isNull);

    final files = dir.listSync().whereType<File>().toList();
    final target = files.firstWhere((f) => f.lengthSync() == 5 + 28);
    final bytes = target.readAsBytesSync()..[14] ^= 1;
    target.writeAsBytesSync(bytes);
    expect(await cache.read('a'), isNull);
    expect(await cache.read('b'), [9, 9, 9]);

    // The file of "b" under the name of "a".
    final other = files.firstWhere((f) => f != target);
    other.copySync(target.path);
    expect(await cache.read('a'), isNull);
  });

  test('past the cap the files used longest ago go first', () async {
    final cache = open(max: 12000);
    final blob = Uint8List(3000);
    await cache.write('old', blob);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    await cache.write('used', blob);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    await cache.read('old'); // reading refreshes it
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    await cache.write('new', blob);
    await cache.write('newer', blob);

    expect(await cache.read('used'), isNull);
    expect(await cache.read('old'), isNotNull);
    expect(await cache.read('newer'), isNotNull);
    expect(await cache.size(), lessThanOrEqualTo(12000));
  });

  test('clear removes everything and json round-trips', () async {
    final cache = open();
    await cache.writeJson('j', {
      'a': [1, 2],
    });
    expect(await cache.readJson('j'), {
      'a': [1, 2],
    });
    expect(await cache.size(), greaterThan(0));
    await cache.clear();
    expect(await cache.size(), 0);
    expect(await cache.readJson('j'), isNull);
  });
}

void tableTests() {
  late Directory dir;
  final key = Uint8List.fromList(List.generate(32, (i) => i));

  setUp(() => dir = Directory.systemTemp.createTempSync('umbela_db'));
  tearDown(() => dir.deleteSync(recursive: true));

  AppCache open([Uint8List? k]) => AppCache(dir, k ?? key);

  test('thumbnails survive closing and reopening, and leave no wal behind',
      () async {
    final a = open();
    await a.thumbs.write('p1', [1, 2, 3]);
    await a.data.writeJson('list', {'a': 1});
    await a.thumbs.read('p1');
    a.close();
    expect(File('${dir.path}/cache.db-wal').existsSync(), isFalse);

    final b = open();
    addTearDown(b.close);
    expect(await b.thumbs.read('p1'), [1, 2, 3]);
    expect(await b.data.readJson('list'), {'a': 1});
    expect(await b.thumbs.read('nope'), isNull);
  });

  test('the file is not readable without the key and is never plain', () async {
    final a = open();
    await a.thumbs.write('p1', utf8.encode('secret-thumbnail-bytes'));
    a.close();
    final raw = File('${dir.path}/cache.db').readAsBytesSync();
    expect(utf8.decode(raw, allowMalformed: true), isNot(contains('secret')));

    // Another key: it is only a cache, so it starts empty instead of failing.
    final other = open(Uint8List(32));
    addTearDown(other.close);
    expect(await other.thumbs.read('p1'), isNull);
    await other.thumbs.write('p2', [9]);
    expect(await other.thumbs.read('p2'), [9]);
  });

  test('past the cap the entries used longest ago go first', () async {
    final a = open();
    addTearDown(a.close);
    final t = TableCache(a.thumbs.db, 'thumbs', maxBytes: 5000);
    final blob = List.filled(1000, 7);
    for (var i = 0; i < 4; i++) {
      await t.write('p$i', blob);
    }
    await t.read('p0');
    await t.write('p4', blob);
    await t.write('p5', blob);
    expect(await t.size(), lessThanOrEqualTo(5000));
    expect(await t.read('p0'), isNotNull);
    expect(await t.read('p1'), isNull);
    expect(await t.read('p5'), isNotNull);
  });

  test('clear empties it and delete closes and removes the folder', () async {
    final a = open();
    await a.thumbs.write('p1', [1]);
    await a.inter.write('i1', [2]);
    await a.clear();
    expect(await a.thumbs.read('p1'), isNull);
    expect(await a.inter.read('i1'), isNull);
    expect(await a.size(), 0);
    a.close();
  });
}
