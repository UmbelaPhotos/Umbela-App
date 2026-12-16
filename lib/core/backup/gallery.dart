import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:photo_manager/photo_manager.dart';

import '../data/repositories.dart' show PhotoVersions;

/// One photo of the phone's gallery.
class GalleryPhoto {
  const GalleryPhoto({
    required this.id,
    required this.takenAt,
    required this.filename,
    required this.file,
    required this.versions,
  });
  final String id;
  final DateTime takenAt;
  final String filename;

  /// The original file, or null when the system cannot give it (iCloud only).
  final Future<File?> Function() file;

  /// The thumbnail, the 1080 px version and what the system knows of it.
  final Future<PhotoVersions> Function() versions;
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

  static const _thumbWidth = 320;
  static const _interWidth = 1080;

  @override
  Future<bool> requestAccess() async {
    final p = await PhotoManager.requestPermissionExtend(
      requestOption: const PermissionRequestOption(
        androidPermission: AndroidPermission(
          type: RequestType.image,
          // Without it Android hides where the photos were taken.
          mediaLocation: true,
        ),
      ),
    );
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
            versions: () => _versions(a),
          ),
        );
      }
    }
    return out;
  }

  static Future<PhotoVersions> _versions(AssetEntity a) async {
    final width = a.orientatedWidth, height = a.orientatedHeight;
    final place = await a.latlngAsync();
    return PhotoVersions(
      thumb: await _scaled(a, _thumbWidth, 50),
      inter: await _scaled(a, _interWidth, 80),
      width: width,
      height: height,
      latitude: place?.latitude ?? 0,
      longitude: place?.longitude ?? 0,
    );
  }

  /// A JPEG [width] wide, or less when the original is narrower.
  static Future<Uint8List> _scaled(
    AssetEntity a,
    int width,
    int quality,
  ) async {
    final original = a.orientatedWidth;
    final target = original > 0 && original < width ? original : width;
    final size = ThumbnailSize(
      target,
      original > 0 ? (a.orientatedHeight * target / original).round() : target,
    );
    final bytes = await a.thumbnailDataWithOption(
      Platform.isIOS
          ? ThumbnailOption.ios(
              size: size,
              quality: quality,
              deliveryMode: DeliveryMode.highQualityFormat,
              resizeMode: ResizeMode.exact,
            )
          : ThumbnailOption(size: size, quality: quality),
    );
    if (bytes == null) throw StateError('Could not read ${a.title ?? a.id}.');
    return bytes;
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
