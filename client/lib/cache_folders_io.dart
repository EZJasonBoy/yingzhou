import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'cache_folders.dart';

Future<void> initializeCacheFolders() async {
  if (!Platform.isAndroid && !Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) return;
  try {
    // On Android this is filesDir. The embedded engine can start before Flutter.
    final support = await getApplicationSupportDirectory();
    CacheFolder.general = await DiskCacheFolder.open(support, playback: false);
    CacheFolder.playback = await DiskCacheFolder.open(support, playback: true);
  } on Exception {
    // A platform without a usable preferences directory keeps its defaults.
  }
}

class DiskCacheFolder implements CacheFolder {
  DiskCacheFolder._(this._preference, this._areas, this._initial, this._active) : selected = _initial;

  final File _preference;
  final List<String> _areas;
  final String _initial;
  final Directory? _active;

  @override
  String selected;
  @override
  bool get pending => selected != _initial;
  @override
  bool get unavailable => _initial.isNotEmpty && _active == null;

  @override
  String? directory(String name) => _active == null ? null : _child(_active, name).path;

  static Directory _child(Directory parent, String name) => Directory.fromUri(parent.uri.resolve(name));

  static Future<DiskCacheFolder> open(Directory support, {required bool playback}) async {
    final name = playback ? 'playback' : 'general';
    final areas = playback ? ['stream', if (!Platform.isAndroid) 'player'] : ['data', 'posters'];
    final file = File.fromUri(support.uri.resolve('$name-cache-location.txt'));
    String parent = '';
    Directory? root;
    try {
      if (await file.exists()) parent = await file.readAsString();
      if (parent.isNotEmpty) root = await _prepare(parent, areas);
    } on Exception {
      // A removable volume may come back on the next launch. Keep the choice.
    }
    return DiskCacheFolder._(file, areas, parent, root);
  }

  @override
  Future<List<String>> volumes() => _volumes();

  static Future<List<String>> _volumes() async {
    if (!Platform.isAndroid) return const [];
    final external = await getExternalCacheDirectories();
    return [(await getApplicationCacheDirectory()).path, for (final dir in external ?? <Directory>[]) dir.path];
  }

  /// Never hand a user-selected directory directly to a cache that evicts files.
  /// Each managed leaf has its own marker, checked again by the Kotlin engine.
  static Future<Directory> _prepare(String parent, List<String> areas) async {
    final base = Directory(parent);
    if (!base.isAbsolute) throw const FileSystemException('目录不可用');
    if (Platform.isAndroid) {
      final volumes = await _volumes();
      if (!volumes.contains(parent)) {
        if (!volumes.contains(base.parent.path) || await FileSystemEntity.isLink(parent)) throw const FileSystemException('目录不可用');
        await base.create();
      }
    }
    if (!await base.exists()) throw const FileSystemException('目录不可用');
    final root = _child(base, 'YingzhouCache');
    if (await FileSystemEntity.isLink(root.path)) throw const FileSystemException('缓存目录不能是链接');
    for (final name in areas) {
      final dir = _child(root, name);
      if (await FileSystemEntity.isLink(dir.path)) throw const FileSystemException('缓存目录不能是链接');
      await dir.create(recursive: true);
      final marker = File.fromUri(dir.uri.resolve('.yingzhou-cache'));
      if (await dir.list(followLinks: false).isEmpty) {
        await marker.create(exclusive: true);
      } else if (await FileSystemEntity.type(marker.path, followLinks: false) != FileSystemEntityType.file) {
        throw const FileSystemException('子目录已被其他文件占用');
      }
      final probe = await dir.createTemp('.write-');
      await probe.delete();
    }
    return root;
  }

  @override
  Future<void> save(String parent) async {
    if (parent.isNotEmpty) await _prepare(parent, _areas);
    await _preference.parent.create(recursive: true);
    final temp = File('${_preference.path}.tmp');
    await temp.writeAsString(parent, flush: true);
    await temp.rename(_preference.path);
    selected = parent;
  }
}
