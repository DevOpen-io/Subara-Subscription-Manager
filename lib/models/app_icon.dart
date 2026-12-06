import 'package:flutter/foundation.dart';

/// Picker groups, in display order. A group without icons is hidden.
enum AppIconSection { colours, textures, inspired, fun }

/// One selectable app icon. The list lives in `app_icon_variants.dart`,
/// generated from `tool/app_icons/icons.json` (see `tool/app_icons/generate.py`
/// for how to add one).
@immutable
class AppIconVariant {
  const AppIconVariant(this.id, this.section);

  /// The primary launcher icon.
  static const defaultId = 'default';

  final String id;
  final AppIconSection section;

  String get assetPath => 'assets/app_icons/$id.png';

  /// Translation key of the display name.
  String get labelKey => 'app_icon.names.$id';

  @override
  bool operator ==(Object other) => other is AppIconVariant && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
