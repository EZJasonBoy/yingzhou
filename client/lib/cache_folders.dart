import 'cache_folders_stub.dart' if (dart.library.io) 'cache_folders_io.dart' as impl;

/// Local to this installation. A running engine and its download manager keep open
/// stores, so all consumers adopt a new location together on the next launch.
abstract class CacheFolder {
  static CacheFolder? playback;
  static CacheFolder? general;

  static Future<void> initialize() => impl.initializeCacheFolders();

  /// Parent chosen by the user. Empty means the platform defaults.
  String get selected;
  bool get pending;
  bool get unavailable;

  /// A private subfolder of the active location, or null for the platform default.
  String? directory(String name);

  /// Android offers its app-specific cache locations. Desktop uses a system folder picker.
  Future<List<String>> volumes();
  Future<void> save(String parent);
}
