import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subs_tracker/models/settings_view_model.dart';
import 'package:subs_tracker/models/sub_slice.dart';
import 'package:subs_tracker/models/wrapped.dart';
import 'package:subs_tracker/providers/app_lock.dart';
import 'package:subs_tracker/providers/settings_controller.dart';
import 'package:subs_tracker/providers/subs_controller.dart';
import 'package:subs_tracker/providers/wrapped_provider.dart';

final _netflix = SubSlice(
  id: 'n',
  name: 'Netflix',
  amount: 15,
  color: 0xFF000000,
  startDate: DateTime(2026),
);

class _Subs extends SubsController {
  @override
  Future<List<SubSlice>> build() async => [_netflix];
}

class _Settings extends SettingsController {
  _Settings(this.seenYear, this.appLock);
  final int? seenYear;
  final bool appLock;

  @override
  FutureOr<SettingsViewModel> build() => SettingsViewModel(
    theme: ThemeMode.light,
    currency: Currency.try_,
    isFirstTime: false,
    wrappedSeenYear: seenYear,
    appLock: appLock,
  );
}

/// Lets a test flip the lock after the first frame.
class TestLock extends AppLock {
  @override
  bool build() => false;

  // ignore: use_setters_to_change_properties
  void set({required bool locked}) => state = locked;
}

class _StatsHolder extends Notifier<WrappedStats?> {
  @override
  WrappedStats? build() => null;

  // ignore: use_setters_to_change_properties
  void set(WrappedStats? stats) => state = stats;
}

final _statsHolder = NotifierProvider<_StatsHolder, WrappedStats?>(
  _StatsHolder.new,
);

WrappedStats wrappedTestStats() {
  final top = WrappedSubTotal(sub: _netflix, total: 165);
  return WrappedStats(
    year: 2026,
    total: 165,
    subCount: 1,
    monthlyAvg: 13.75,
    topSub: top,
    subTotals: [top],
    categories: const [],
    monthTotals: const [15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 0],
    peakMonth: 1,
    newSubs: const [],
    priceHikes: const [],
    cancelled: const [],
    savedTotal: 0,
    persona: WrappedPersona.minimalist,
    missingCurrencies: const [],
  );
}

/// Pumps [home] at `/` with a stub `/wrapped` route (text `wrapped-open`).
/// easy_localization only loads once per test file, so each file using this
/// holds a single test; drive state changes through the returned container.
Future<ProviderContainer> pumpWrappedEntry(
  WidgetTester tester,
  Widget home, {
  int? seenYear,
  bool appLock = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
  tester.view.physicalSize = const Size(1800, 3600);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(
        path: '/wrapped',
        builder: (_, _) => const Scaffold(body: Text('wrapped-open')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        subsControllerProvider.overrideWith(_Subs.new),
        settingsControllerProvider.overrideWith(
          () => _Settings(seenYear, appLock),
        ),
        wrappedStatsProvider.overrideWith((ref) => ref.watch(_statsHolder)),
        appLockProvider.overrideWith(TestLock.new),
      ],
      child: EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('tr')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        child: Builder(
          builder: (context) => MaterialApp.router(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            routerConfig: router,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(Navigator)));
}

extension WrappedEntryDriver on ProviderContainer {
  void setStats(WrappedStats? stats) => read(_statsHolder.notifier).set(stats);

  void setLocked({required bool locked}) =>
      (read(appLockProvider.notifier) as TestLock).set(locked: locked);
}
