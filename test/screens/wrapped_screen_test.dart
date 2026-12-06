import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subs_tracker/models/settings_view_model.dart';
import 'package:subs_tracker/models/sub_slice.dart';
import 'package:subs_tracker/models/wrapped.dart';
import 'package:subs_tracker/providers/settings_controller.dart';
import 'package:subs_tracker/providers/wrapped_provider.dart';
import 'package:subs_tracker/screens/wrapped_screen.dart';
import 'package:subs_tracker/widgets/wrapped/story_player.dart';
import 'package:subs_tracker/widgets/wrapped/wrapped_slides.dart';

class _Settings extends SettingsController {
  @override
  FutureOr<SettingsViewModel> build() =>
      const SettingsViewModel(theme: ThemeMode.light, currency: Currency.try_);
}

SubSlice _sub(String id, String name, {SubStatus? status}) => SubSlice(
  id: id,
  name: name,
  amount: 15,
  color: 0xFF000000,
  startDate: DateTime(2026),
  status: status ?? SubStatus.active,
  cancelledAt: status == SubStatus.cancelled ? DateTime(2026, 6) : null,
);

WrappedStats _stats({bool extras = true, bool single = false}) {
  final netflix = _sub('n', 'Netflix');
  final gym = _sub('g', 'Gym', status: SubStatus.cancelled);
  final top = WrappedSubTotal(sub: netflix, total: 165);
  return WrappedStats(
    year: 2026,
    total: 240,
    subCount: single ? 1 : 2,
    monthlyAvg: 21.8,
    topSub: top,
    subTotals: [
      top,
      if (!single) WrappedSubTotal(sub: gym, total: 75),
    ],
    categories: const [
      WrappedCategoryShare(category: 'Streaming', total: 165, share: 0.69),
      WrappedCategoryShare(category: 'Other', total: 75, share: 0.31),
    ],
    monthTotals: const [20, 20, 20, 20, 20, 15, 15, 15, 15, 15, 15, 15],
    peakMonth: 1,
    newSubs: extras ? [netflix, gym] : const [],
    priceHikes: extras
        ? [
            WrappedPriceHike(
              sub: netflix,
              at: DateTime(2026, 4),
              from: 12,
              to: 15,
            ),
          ]
        : const [],
    cancelled: extras ? [gym] : const [],
    savedTotal: extras ? 90 : 0,
    persona: WrappedPersona.minimalist,
    missingCurrencies: const [],
  );
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Right side of the screen, clear of the close button.
const _right = Offset(330, 420);
const _left = Offset(30, 420);

Future<void> _pumpPlayer(
  WidgetTester tester, {
  bool reduceMotion = false,
}) async {
  _phone(tester);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: StoryPlayer(
          slides: [for (var i = 0; i < 3; i++) Center(child: Text('slide $i'))],
        ),
      ),
    ),
  );
  await tester.pump(); // first tick starts the slide timer
}

void main() {
  testWidgets('shows first slide, right tap advances, left tap goes back', (
    tester,
  ) async {
    await _pumpPlayer(tester);
    expect(find.text('slide 0'), findsOneWidget);

    await tester.tapAt(_right);
    await tester.pump();
    expect(find.text('slide 1'), findsOneWidget);

    await tester.tapAt(_left);
    await tester.pump();
    expect(find.text('slide 0'), findsOneWidget);
  });

  testWidgets('last slide: no auto-advance, tap next stays', (tester) async {
    await _pumpPlayer(tester);
    await tester.tapAt(_right);
    await tester.pump();
    await tester.tapAt(_right);
    await tester.pump();
    expect(find.text('slide 2'), findsOneWidget);

    await tester.tapAt(_right);
    await tester.pump(const Duration(seconds: 7));
    await tester.pump();
    expect(find.text('slide 2'), findsOneWidget);
  });

  testWidgets('auto-advances after perSlide', (tester) async {
    await _pumpPlayer(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('slide 0'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    // AnimationController completes on the first frame past its duration.
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('slide 1'), findsOneWidget);
  });

  testWidgets('long-press pauses auto-advance', (tester) async {
    await _pumpPlayer(tester);
    final gesture = await tester.startGesture(_right);
    await tester.pump(const Duration(seconds: 1)); // long-press recognized
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('slide 0'), findsOneWidget);
    await gesture.up();
    await tester.pump();
    expect(find.text('slide 0'), findsOneWidget);
  });

  testWidgets('reduced motion: no auto-advance', (tester) async {
    await _pumpPlayer(tester, reduceMotion: true);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('slide 0'), findsOneWidget);
  });

  testWidgets('reduced motion: taps step through every slide', (tester) async {
    await _pumpPlayer(tester, reduceMotion: true);
    List<double> bars() => tester
        .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
        .map((b) => b.widthFactor!)
        .toList();
    expect(find.text('slide 0'), findsOneWidget);
    expect(bars(), [1, 0, 0]);

    await tester.tapAt(_right);
    await tester.pump();
    expect(find.text('slide 1'), findsOneWidget);
    expect(bars(), [1, 1, 0]);

    await tester.tapAt(_right);
    await tester.pump();
    expect(find.text('slide 2'), findsOneWidget);
    expect(bars(), [1, 1, 1]);
  });

  test('skips empty slides', () {
    final full = wrappedSlides(_stats(), '₺').map((w) => w.runtimeType);
    expect(full, [
      IntroSlide,
      TotalSlide,
      TopSubsSlide,
      TopSubSlide,
      TopCategorySlide,
      PeakMonthSlide,
      NewSubsSlide,
      PriceHikesSlide,
      CutSavedSlide,
      PersonaSlide,
      ShareSlide,
    ]);

    // Top 5 needs at least two subs with spending.
    final lean = wrappedSlides(_stats(extras: false, single: true), '₺');
    expect(lean.map((w) => w.runtimeType), [
      IntroSlide,
      TotalSlide,
      TopSubSlide,
      TopCategorySlide,
      PeakMonthSlide,
      PersonaSlide,
      ShareSlide,
    ]);
  });

  testWidgets('WrappedScreen pops when there is nothing to show', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsControllerProvider.overrideWith(_Settings.new),
          wrappedStatsProvider.overrideWithValue(null),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const WrappedScreen()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(WrappedScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('WrappedScreen: marks seen, intro then total, every slide '
      'builds, close pops', (tester) async {
    _phone(tester);
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    final container = ProviderContainer(
      overrides: [
        settingsControllerProvider.overrideWith(_Settings.new),
        wrappedStatsProvider.overrideWithValue(_stats()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(settingsControllerProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('tr')],
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          startLocale: const Locale('en'),
          child: Builder(
            builder: (context) => MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const WrappedScreen(),
                      ),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Let easy_localization load its assets.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(IntroSlide), findsOneWidget);
    expect(find.text('Tap to continue'), findsOneWidget);
    expect(find.text('Subara · 2026'), findsOneWidget);
    expect(
      container.read(settingsControllerProvider).value!.wrappedSeenYear,
      2026,
    );

    await tester.tapAt(_right);
    await tester.pump();
    expect(find.byType(TotalSlide), findsOneWidget);
    // The total counts up and lands on the exact formatted amount.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('₺240'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('₺240'), findsOneWidget);
    await tester.tapAt(_left);
    await tester.pump();
    expect(find.byType(IntroSlide), findsOneWidget);

    for (var i = 0; i < 9; i++) {
      await tester.tapAt(_right);
      await tester.pump();
      if (i == 1) expect(find.byType(TopSubsSlide), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    }
    expect(find.byType(PersonaSlide), findsOneWidget);

    await tester.tap(find.byKey(const Key('wrapped-close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(WrappedScreen), findsNothing);
  });
}
