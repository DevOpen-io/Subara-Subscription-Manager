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
