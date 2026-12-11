import '../data/models.dart';
import 'cache_codecs.dart';
import 'encrypted_cache.dart';

class CachedTimeline {
  const CachedTimeline(this.buckets, this.photos);
  const CachedTimeline.empty() : buckets = const [], photos = const [];

  /// Every month, newest first.
  final List<TimelineBucket> buckets;

  /// The newest cached photos (see [TimelineCache.maxPhotos]).
  final List<Photo> photos;
}

/// What the timeline needs to paint before Tor is up: the month list (a few
/// KB, always complete) plus ids, dates and blurhashes of every month that was
/// loaded, one file per month. Never image data. Encrypted on disk.
///
/// Only the newest months are read at start ([maxPhotos]): the whole library's
/// blurhashes would be megabytes to decode. An older month is read from disk
/// when it is scrolled to.
class TimelineCache {
  TimelineCache(this._cache);

  final Future<TableCache?> Function() _cache;

  static const maxPhotos = 1000;
  static const _buckets = 'timeline/buckets';
  static String _month(int key) => 'timeline/month/$key';

  Future<CachedTimeline> read() async {
    try {
      final cache = await _cache();
      final raw = await cache?.readJson(_buckets);
      if (raw == null) return const CachedTimeline.empty();
      final buckets = listOf(bucketCodec).decode(raw);
      final photos = <Photo>[];
      for (final b in buckets) {
        if (photos.length >= maxPhotos) break;
        photos.addAll(await readMonth(b.key));
      }
      return CachedTimeline(buckets, photos);
    } catch (_) {
      return const CachedTimeline.empty();
    }
  }

  /// Newest first; empty when that month is not cached.
  Future<List<Photo>> readMonth(int key) async {
    try {
      final raw = await (await _cache())?.readJson(_month(key));
      return raw == null ? const [] : listOf(photoCodec).decode(raw);
    } catch (_) {
      return const [];
    }
  }

  Future<void> writeBuckets(List<TimelineBucket> buckets) async {
    final cache = await _cache();
    await cache?.writeJson(_buckets, listOf(bucketCodec).encode(buckets));
  }

  /// [photos] must be the whole month.
  Future<void> writeMonth(int key, List<Photo> photos) async {
    final cache = await _cache();
    await cache?.writeJson(_month(key), listOf(photoCodec).encode(photos));
  }
}
