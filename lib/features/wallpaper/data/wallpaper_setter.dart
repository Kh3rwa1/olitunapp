import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/wallpaper_design.dart';

/// What Android did with a moving wallpaper.
enum LiveResult {
  /// It was already on the phone, and now shows the new words.
  changed,

  /// Android opened its own preview, where the person says yes.
  opened,

  /// This phone has no moving wallpapers.
  unavailable,
}

/// Sets the wallpaper of an Android phone (WallpaperChannel.kt). iPhones and
/// browsers do not let an app do this.
class WallpaperSetter {
  const WallpaperSetter();

  static const _channel = MethodChannel('olitun/wallpaper');

  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<LiveResult> setLive(WallpaperDesign design) async {
    final result = await _channel.invokeMethod<String>('live', design.toMap());
    return LiveResult.values.byName(result!);
  }

  Future<bool> setStill(Uint8List png) async =>
      await _channel.invokeMethod<bool>('still', png) ?? false;
}
