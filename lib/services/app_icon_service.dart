import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../models/app_icon.dart';
import '../models/app_icon_variants.dart';

part 'app_icon_service.g.dart';

/// The variant with [id]; unknown or null falls back to the default icon.
AppIconVariant appIconById(String? id) => appIconVariants.firstWhere(
  (v) => v.id == id,
  orElse: () => appIconVariants.first,
);

/// Switches the launcher icon through the `io.devopen.subzilla/app_icon`
/// method channel (iOS alternate icons, Android activity-aliases).
class AppIconService {
  const AppIconService();

  static const _channel = MethodChannel('io.devopen.subzilla/app_icon');

  /// Throws [PlatformException] when the platform refuses.
  Future<void> setIcon(AppIconVariant variant) async {
    try {
      await _channel.invokeMethod<void>('set', variant.id);
    } on MissingPluginException {
      // Platform without alternate icons (tests, desktop): nothing to do.
    }
  }

  Future<AppIconVariant> currentIcon() async {
    try {
      return appIconById(await _channel.invokeMethod<String>('get'));
    } on MissingPluginException {
      return appIconById(null);
    } on PlatformException {
      return appIconById(null);
    }
  }
}

@Riverpod(keepAlive: true)
AppIconService appIconService(Ref ref) => const AppIconService();

/// The launcher icon in use, read from the platform (the source of truth).
/// Invalidate after [AppIconService.setIcon].
@riverpod
Future<AppIconVariant> currentAppIcon(Ref ref) =>
    ref.watch(appIconServiceProvider).currentIcon();
