import 'dart:io';

import 'cache_folders.dart';

String? _dir;
bool _looked = false;

/// The folder libmpv writes its cache files to on desktop; null elsewhere, or when it cannot be made.
///
/// libmpv deletes a cache file when its video is closed. What a crash left behind is swept away the first time the
/// folder is asked for; a file another running copy of the app has open cannot be deleted, and stays.
String? playerCacheDir() {
  if (_looked) return _dir;
  _looked = true;
  if (!(Platform.isWindows || Platform.isMacOS || Platform.isLinux)) return null;
  try {
    final custom = CacheFolder.playback?.directory('player');
    final dir = Directory(custom ?? '${Directory.systemTemp.path}${Platform.pathSeparator}yingzhou-player-cache')..createSync(recursive: true);
    for (final leftover in dir.listSync(followLinks: false)) {
      if (leftover is! File || leftover.uri.pathSegments.last == '.yingzhou-cache') continue;
      try {
        leftover.deleteSync();
      } on FileSystemException {
        // In use.
      }
    }
    _dir = dir.path;
  } on FileSystemException {
    _dir = null;
  }
  return _dir;
}
