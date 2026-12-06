import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../models/wrapped.dart';
import 'settings_controller.dart';
import 'subs_controller.dart';

part 'wrapped_provider.g.dart';

/// Current time; override in tests.
@riverpod
DateTime clockNow(Ref ref) => DateTime.now();

/// Null unless in Wrapped season, data is loaded and the user is eligible.
@riverpod
WrappedStats? wrappedStats(Ref ref) {
  final now = ref.watch(clockNowProvider);
  if (!isWrappedSeason(now)) return null;
  final subs = ref.watch(subsControllerProvider).value;
  final settings = ref.watch(settingsControllerProvider).value;
  if (subs == null || settings == null) return null;
  return buildWrapped(subs, settings, now);
}
