// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_icon_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appIconService)
final appIconServiceProvider = AppIconServiceProvider._();

final class AppIconServiceProvider
    extends $FunctionalProvider<AppIconService, AppIconService, AppIconService>
    with $Provider<AppIconService> {
  AppIconServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appIconServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appIconServiceHash();

  @$internal
  @override
  $ProviderElement<AppIconService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppIconService create(Ref ref) {
    return appIconService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppIconService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppIconService>(value),
    );
  }
}

String _$appIconServiceHash() => r'ae5afc2cd76c67ef5d9bbb3c67d08e609cad8ac9';

/// The launcher icon in use, read from the platform (the source of truth).
/// Invalidate after [AppIconService.setIcon].

@ProviderFor(currentAppIcon)
final currentAppIconProvider = CurrentAppIconProvider._();

/// The launcher icon in use, read from the platform (the source of truth).
/// Invalidate after [AppIconService.setIcon].

final class CurrentAppIconProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppIconVariant>,
          AppIconVariant,
          FutureOr<AppIconVariant>
        >
    with $FutureModifier<AppIconVariant>, $FutureProvider<AppIconVariant> {
  /// The launcher icon in use, read from the platform (the source of truth).
  /// Invalidate after [AppIconService.setIcon].
  CurrentAppIconProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentAppIconProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentAppIconHash();

  @$internal
  @override
  $FutureProviderElement<AppIconVariant> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AppIconVariant> create(Ref ref) {
    return currentAppIcon(ref);
  }
}

String _$currentAppIconHash() => r'044a38a1c788baa2574abbae5f5f96685d892d5f';
