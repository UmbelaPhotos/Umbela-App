import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../providers.dart';
import '../utils/lifo_gate.dart';

/// What is known about one month's photos.
class MonthData {
  const MonthData({
    this.photos = const [],
    this.loading = false,
    this.stale = false,
    this.error,
  });

  /// Newest first. May be a prefix of the month (a load in flight).
  final List<Photo> photos;
  final bool loading;

  /// Loaded before, but the library has changed since: reload when seen.
  final bool stale;
  final Object? error;

  MonthData copyWith({List<Photo>? photos, bool? loading, Object? error}) =>
      MonthData(
        photos: photos ?? this.photos,
        loading: loading ?? this.loading,
        stale: stale,
        error: error ?? this.error,
      );
}

class TimelineState {
  TimelineState({
    this.buckets = const [],
    this.months = const {},
    this.connecting = false,
    this.error,
  });

  /// Every month of the library, newest first. Always complete.
  final List<TimelineBucket> buckets;
  final Map<int, MonthData> months;

  /// The server has not answered yet and there is nothing to show.
  final bool connecting;

  /// Last failed refresh. What is on screen stays.
  final Object? error;

  late final Map<int, TimelineBucket> bucketByKey = {
    for (final b in buckets) b.key: b,
  };

  MonthData month(int key) => months[key] ?? const MonthData();

  bool needsLoad(TimelineBucket b) {
    final m = month(b.key);
    return m.stale || m.photos.length != b.count;
  }

  int get totalPhotos => buckets.fold(0, (n, b) => n + b.count);

  /// Photos loaded so far, newest first (search, viewer lookups).
  Iterable<Photo> get loadedPhotos sync* {
    for (final b in buckets) {
      yield* month(b.key).photos;
    }
  }

  List<Photo> get allPhotos => loadedPhotos.toList();

  /// Square cells a photo takes on average (its aspect ratio: a wide photo
  /// is wider than a cell); used to size months that are not loaded yet.
  late final double unitsPerPhoto = () {
    var photos = 0;
    var units = 0.0;
    for (final m in months.values) {
      for (final p in m.photos) {
        photos++;
        units += p.layoutAspect;
      }
    }
    return photos < 30 ? 1.25 : units / photos;
  }();

  TimelineState copyWith({
    List<TimelineBucket>? buckets,
    Map<int, MonthData>? months,
    bool? connecting,
    Object? error,
    bool clearError = false,
  }) => TimelineState(
    buckets: buckets ?? this.buckets,
    months: months ?? this.months,
    connecting: connecting ?? this.connecting,
    error: clearError ? null : error ?? this.error,
  );
}

/// The timeline as a list of months. The month list (counts only) comes first,
/// so the whole library can be laid out and scrubbed through at once; a
/// month's photos (blurhashes) are loaded only when that month has been on
/// screen for a moment, so flinging through years loads nothing.
class TimelineController extends AsyncNotifier<TimelineState> {
  /// How long the visible months must stay put before they are fetched.
  static const settle = Duration(milliseconds: 180);
  static const _pageSize = 500;

  final _visible = <int, int>{};
  final _retry = <int>{};
  final _gate = LifoGate(2);
  Timer? _debounce;
  bool _reloading = false;
  bool _again = false;

  @override
  Future<TimelineState> build() async {
    final state = await _build();
    // Months already on screen asked for photos before this state existed
    // (e.g. after switching profile): ask again now that the buckets are here.
    Future(() {
      if (ref.mounted) _scheduleLoad();
    });
    return state;
  }

  Future<TimelineState> _build() async {
    final unlocked = ref.watch(unlockedProvider);
    // A different profile is a different library: start over.
    ref.watch(activeProfileIdProvider);
    final repo = ref.watch(photoRepositoryProvider);
    ref.onDispose(() => _debounce?.cancel());
    ref.listen(libraryRevisionProvider, (_, _) => _reload());
    ref.listen(serverReachableProvider, (_, _) => _reload());

    if (!unlocked) return TimelineState(connecting: true);
    final buckets = await repo.timelineBuckets();
    return TimelineState(buckets: buckets, connecting: _connecting(buckets));
  }

  bool _connecting(List<TimelineBucket> buckets) =>
      buckets.isEmpty && !ref.read(serverReachableProvider);

  /// Pull-to-refresh and the retry after a failure.
  Future<void> refresh() async {
    if (!ref.mounted || !ref.read(unlockedProvider)) return;
    try {
      await (await ref.read(libraryProvider.future))?.sync();
    } catch (e, st) {
      if (!ref.mounted) return;
      final current = state.value;
      state = current == null || current.buckets.isEmpty
          ? AsyncError(e, st)
          : AsyncData(current.copyWith(error: e));
      return;
    }
    await _reload();
  }

  /// Reads the month list again; the months already loaded reload when seen.
  Future<void> _reload() async {
    if (!ref.mounted || !ref.read(unlockedProvider)) return;
    if (_reloading) {
      _again = true;
      return;
    }
    _reloading = true;
    try {
      do {
        _again = false;
        final buckets = await ref
            .read(photoRepositoryProvider)
            .timelineBuckets();
        if (!ref.mounted) return;
        final current = state.value ?? TimelineState();
        state = AsyncData(
          TimelineState(
            buckets: buckets,
            months: {
              for (final b in buckets)
                if (current.months[b.key] case final m?)
                  b.key: MonthData(
                    photos: m.photos,
                    loading: m.loading,
                    stale: true,
                  ),
            },
            connecting: _connecting(buckets),
          ),
        );
      } while (_again);
      _scheduleLoad(immediately: true);
    } catch (e, st) {
      if (!ref.mounted) return;
      final current = state.value;
      state = current == null || current.buckets.isEmpty
          ? AsyncError(e, st)
          : AsyncData(current.copyWith(error: e));
    } finally {
      _reloading = false;
    }
  }

  /// A widget showing (a piece of) [monthKey] appeared (+1) or went away (-1).
  void track(int monthKey, int delta) {
    final n = (_visible[monthKey] ?? 0) + delta;
    if (n <= 0) {
      _visible.remove(monthKey);
      return;
    }
    _visible[monthKey] = n;
    if (delta > 0) {
      final s = state.value;
      final bucket = s?.bucketByKey[monthKey];
      // A month that is already complete has nothing to fetch.
      if (s != null && bucket != null && !s.needsLoad(bucket)) return;
      // Coming back to a month that failed earns it one more try.
      _retry.add(monthKey);
      _scheduleLoad();
    }
  }

  void _scheduleLoad({bool immediately = false}) {
    _debounce?.cancel();
    if (immediately) return _loadVisible();
    _debounce = Timer(settle, _loadVisible);
  }

  void _loadVisible() {
    final s = state.value;
    if (s == null || !ref.mounted) return;
    if (!ref.read(unlockedProvider)) return;
    for (final key in _visible.keys.toList()) {
      final b = s.bucketByKey[key];
      if (b == null) continue;
      final m = s.month(key);
      if (m.loading || !s.needsLoad(b)) continue;
      if (m.error != null && !_retry.contains(key)) continue;
      _patch(key, (m) => m.copyWith(loading: true));
      unawaited(_gate.run(() => _fetchMonth(key)));
    }
    _retry.clear();
  }

  Future<void> _fetchMonth(int key) async {
    final s = state.value;
    final bucket = s?.bucketByKey[key];
    if (s == null || bucket == null || !ref.mounted) return;
    // Scrolled away while waiting for a slot.
    if (!_visible.containsKey(key)) {
      _patch(key, (m) => m.copyWith(loading: false));
      return;
    }
    final repo = ref.read(photoRepositoryProvider);
    final revision = ref.read(libraryRevisionProvider);
    final showProgress = s.month(key).photos.isEmpty;
    final fresh = <Photo>[];
    var cursor = '';
    try {
      do {
        final page = await repo.timelinePage(
          from: bucket.from,
          to: bucket.to,
          cursor: cursor,
          pageSize: _pageSize,
        );
        if (!ref.mounted) return;
        fresh.addAll(page.photos);
        cursor = page.photos.isEmpty ? '' : page.nextCursor;
        if (showProgress && cursor.isNotEmpty) {
          _patch(key, (m) => m.copyWith(photos: List.of(fresh)));
        }
      } while (cursor.isNotEmpty);
      // Changed while it was being read: read it once more.
      final changed = revision != ref.read(libraryRevisionProvider);
      _patch(key, (_) => MonthData(photos: fresh, stale: changed));
      if (changed) _scheduleLoad();
    } catch (e) {
      if (!ref.mounted) return;
      _patch(key, (m) => m.copyWith(loading: false, error: e));
    }
  }

  void _patch(int key, MonthData Function(MonthData) change) {
    final s = state.value;
    if (s == null || !ref.mounted) return;
    state = AsyncData(
      s.copyWith(months: {...s.months, key: change(s.month(key))}),
    );
  }
}

final timelineProvider =
    AsyncNotifierProvider<TimelineController, TimelineState>(
      TimelineController.new,
    );

/// What we know about a photo before its details arrive: the timeline entry
/// (blurhash, aspect), else whatever the details have.
final photoMetaProvider = Provider.family<Photo?, String>((ref, id) {
  final timeline = ref.watch(timelineProvider).value;
  if (timeline != null) {
    for (final p in timeline.loadedPhotos) {
      if (p.id == id) return p;
    }
  }
  return ref.watch(photoDetailsProvider(id)).value?.photo;
});
