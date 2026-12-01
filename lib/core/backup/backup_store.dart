import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class BackupData {
  const BackupData({this.enabled = false, this.done = const {}});
  final bool enabled;

  /// Gallery ids already handled (uploaded, or the vault had them).
  final Set<String> done;
}

/// What backup remembers per profile. Gallery ids are not secret, so this is
/// a plain file: the Keystore is not made for lists of thousands of ids.
abstract class BackupStore {
  Future<BackupData> read(String profileId);
  Future<void> write(String profileId, BackupData data);
}

class FileBackupStore implements BackupStore {
  Future<File> _file(String profileId) async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/backup_$profileId.json');
  }

  @override
  Future<BackupData> read(String profileId) async {
    try {
      final f = await _file(profileId);
      if (!await f.exists()) return const BackupData();
      final json = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return BackupData(
        enabled: json['enabled'] == true,
        done: {for (final id in json['done'] as List) id as String},
      );
    } catch (_) {
      return const BackupData();
    }
  }

  @override
  Future<void> write(String profileId, BackupData data) async {
    final f = await _file(profileId);
    await f.writeAsString(
      jsonEncode({'enabled': data.enabled, 'done': data.done.toList()}),
    );
  }
}
