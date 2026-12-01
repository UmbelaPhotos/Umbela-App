import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:photo_manager/photo_manager.dart';

/// One photo of the phone's gallery.
class GalleryPhoto {
  const GalleryPhoto({
    required this.id,
    required this.takenAt,
    required this.filename,
    required this.file,
  });
  final String id;
  final DateTime takenAt;
  final String filename;

  /// The original file, or null when the system cannot give it (iCloud only).
  final Future<File?> Function() file;
}

/// The phone's own photos. A seam so tests do not need a real gallery.
abstract class Gallery {
  /// Asks for permission if needed; false when the user refuses.
  Future<bool> requestAccess();

  /// Every photo, newest first.
  Future<List<GalleryPhoto>> list();

  /// Fires when photos are added or removed (a new picture was taken).
  Stream<void> get changes;
}

class PhotoManagerGallery implements Gallery {
  final _changes = StreamController<void>.broadcast();
  bool _watching = false;

  @override
  Future<bool> requestAccess() async {
    final p = await PhotoManager.requestPermissionExtend();
    return p.hasAccess;
  }

  @override
  Stream<void> get changes {
    if (!_watching) {
      _watching = true;
      PhotoManager.addChangeCallback((_) => _changes.add(null));
      PhotoManager.startChangeNotify();
    }
    return _changes.stream;
  }

  @override
  Future<List<GalleryPhoto>> list() async {
    final albums = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.image,
      filterOption: FilterOptionGroup(
        orders: [const OrderOption(type: OrderOptionType.createDate)],
      ),
    );
    if (albums.isEmpty) return const [];
    final all = albums.first;
    final total = await all.assetCountAsync;
    final out = <GalleryPhoto>[];
    const page = 200;
    for (var start = 0; start < total; start += page) {
      final assets = await all.getAssetListRange(
        start: start,
        end: start + page,
      );
      for (final a in assets) {
        out.add(
          GalleryPhoto(
            id: a.id,
            takenAt: a.createDateTime,
            filename: a.title ?? '${a.id}.jpg',
            file: () => a.originFile,
          ),
        );
      }
    }
    return out;
  }
}

/// Whether uploads may use the current network (Wi-Fi or cable, never mobile data).
abstract class NetworkGate {
  Future<bool> get allowed;
  Stream<bool> get changes;
}

class ConnectivityNetworkGate implements NetworkGate {
  final _c = Connectivity();

  static bool _ok(List<ConnectivityResult> r) =>
      r.contains(ConnectivityResult.wifi) ||
      r.contains(ConnectivityResult.ethernet);

  @override
  Future<bool> get allowed async => _ok(await _c.checkConnectivity());

  @override
  Stream<bool> get changes => _c.onConnectivityChanged.map(_ok);
}
