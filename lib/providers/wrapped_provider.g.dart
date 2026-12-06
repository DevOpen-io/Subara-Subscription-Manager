// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wrapped_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Current time; override in tests.

@ProviderFor(clockNow)
final clockNowProvider = ClockNowProvider._();

/// Current time; override in tests.

final class ClockNowProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// Current time; override in tests.
  ClockNowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clockNowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clockNowHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return clockNow(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$clockNowHash() => r'b7f2fbddf60a26a7fdf0461bba859d1dbe68af5d';

/// Null unless in Wrapped season, data is loaded and the user is eligible.

@ProviderFor(wrappedStats)
final wrappedStatsProvider = WrappedStatsProvider._();

/// Null unless in Wrapped season, data is loaded and the user is eligible.

final class WrappedStatsProvider
    extends $FunctionalProvider<WrappedStats?, WrappedStats?, WrappedStats?>
    with $Provider<WrappedStats?> {
  /// Null unless in Wrapped season, data is loaded and the user is eligible.
  WrappedStatsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wrappedStatsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wrappedStatsHash();

  @$internal
  @override
  $ProviderElement<WrappedStats?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WrappedStats? create(Ref ref) {
    return wrappedStats(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WrappedStats? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WrappedStats?>(value),
    );
  }
}

String _$wrappedStatsHash() => r'b37a076b29ae72672b5ec4b72835464d81250263';
