import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:window_manager/window_manager.dart';

class FakeWindow extends Fake implements Window {
  @override
  var bounds = const Rect.fromLTWH(50, 80, 1400, 900).toNative();
  @override
  var minimumSize = const Size(800, 520).toNative();
  @override
  bool isFullScreen = false;
  @override
  bool isMaximized = false;
  @override
  bool isAlwaysOnTop = false;
  @override
  bool isFrameless = false;
  @override
  String title = '';

  @override
  bool setFrameless(bool value) {
    isFrameless = value;
    return true;
  }

  @override
  void unmaximize() => isMaximized = false;
  @override
  void maximize() => isMaximized = true;
}
