import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subs_tracker/models/settings_view_model.dart';
import 'package:subs_tracker/models/sub_slice.dart';
import 'package:subs_tracker/providers/settings_controller.dart';
import 'package:subs_tracker/providers/subs_controller.dart';
import 'package:subs_tracker/providers/wrapped_provider.dart';

class _Subs extends SubsController {
  @override
  Future<List<SubSlice>> build() async => [
    SubSlice(
      id: 'n',
      name: 'Netflix',
      amount: 15,
      color: 0xFF000000,
      startDate: DateTime(2025),
    ),
  ];
}

class _Settings extends SettingsController {
  @override
  FutureOr<SettingsViewModel> build() =>
      const SettingsViewModel(theme: ThemeMode.light, currency: Currency.usd);
}

Future<ProviderContainer> _container(DateTime now) async {
  final c = ProviderContainer(
    overrides: [
      subsControllerProvider.overrideWith(_Subs.new),
      settingsControllerProvider.overrideWith(_Settings.new),
      clockNowProvider.overrideWithValue(now),
    ],
  );
  addTearDown(c.dispose);
  await c.read(subsControllerProvider.future);
  await c.read(settingsControllerProvider.future);
  return c;
}

void main() {
  test('wrappedStats null outside season', () async {
    final c = await _container(DateTime(2026, 11, 20));
    expect(c.read(wrappedStatsProvider), isNull);
  });

  test('wrappedStats non-null in December with eligible subs', () async {
    final c = await _container(DateTime(2026, 12, 6));
    final stats = c.read(wrappedStatsProvider);
    expect(stats, isNotNull);
    expect(stats!.year, 2026);
  });

  test('markWrappedSeen stores year', () async {
    final c = await _container(DateTime(2026, 12, 6));
    c.read(settingsControllerProvider.notifier).markWrappedSeen(2026);
    expect(c.read(settingsControllerProvider).value!.wrappedSeenYear, 2026);
  });

  test('settings JSON without wrappedSeenYear decodes to null', () {
    final s = SettingsViewModel.fromJson({
      'theme': 'light',
      'currency': 'usd',
    });
    expect(s.wrappedSeenYear, isNull);
  });
}
