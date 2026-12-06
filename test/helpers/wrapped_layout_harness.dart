import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subs_tracker/models/currency.dart';
import 'package:subs_tracker/models/sub_slice.dart';
import 'package:subs_tracker/models/wrapped.dart';
import 'package:subs_tracker/widgets/wrapped/story_player.dart';
import 'package:subs_tracker/widgets/wrapped/wrapped_slides.dart';

SubSlice _sub(String id, String name, {SubStatus? status}) => SubSlice(
  id: id,
  name: name,
  amount: 15,
  color: 0xFF3366FF,
  startDate: DateTime(2026),
  status: status ?? SubStatus.active,
);

/// Every optional slide present, with long user-entered names and big
/// amounts: the worst case for the narrow-phone layout.
WrappedStats longWrappedStats() {
  final subs = [
    _sub('a', 'Adobe Creative Cloud All Apps Plan'),
    _sub('b', 'YouTube Premium Family'),
    _sub('c', 'Microsoft 365 Personal'),
    _sub('d', 'Amazon Prime Video'),
    _sub('e', 'Gym Membership Downtown', status: SubStatus.cancelled),
  ];
  final totals = [
    for (var i = 0; i < subs.length; i++)
      WrappedSubTotal(sub: subs[i], total: 123456.78 / (i + 1)),
  ];
  return WrappedStats(
    year: 2026,
    total: 285432.91,
    subCount: subs.length,
    monthlyAvg: 23786.07,
    topSub: totals.first,
    subTotals: totals,
    categories: const [
      WrappedCategoryShare(
        category: 'Entertainment and Streaming',
        total: 200000,
        share: 0.71,
      ),
      WrappedCategoryShare(category: 'Productivity', total: 85432, share: 0.29),
    ],
    monthTotals: const [9, 9, 9, 9, 99999, 9, 9, 9, 9, 9, 9, 9],
    peakMonth: 5,
    newSubs: subs.take(4).toList(),
    priceHikes: [
      for (final s in subs.take(4))
        WrappedPriceHike(
          sub: s,
          at: DateTime(2026, 4),
          from: 1999.99,
          to: 2999.99,
        ),
    ],
    cancelled: [subs.last, subs[3]],
    savedTotal: 99999.99,
    persona: WrappedPersona.collector,
    missingCurrencies: const [Currency.usd, Currency.eur],
  );
}

Future<void> initWrappedL10n() async {
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
}

/// Loads Roboto from the Flutter SDK so text measures like on a phone (the
/// default test font draws every glyph as a wide square, which overflows
/// layouts that fit on any device). Call from `setUpAll`: the font change
/// notice it triggers must not land inside a widget test.
Future<void> loadRoboto() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final fonts = '$root/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black']) {
    final file = File('$fonts/Roboto-$w.ttf');
    if (!file.existsSync()) return;
    roboto.addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
  }
  await roboto.load();
}

/// Pumps [slide] alone in a [StoryPlayer] at [size] logical pixels.
Future<void> pumpWrappedSlide(
  WidgetTester tester,
  Widget slide, {
  required Locale locale,
  Size size = const Size(320, 568),
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('tr')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: locale,
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: StoryPlayer(key: UniqueKey(), slides: [slide]),
          ),
        ),
      ),
    ),
  );
  // Let easy_localization load its assets.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Every slide at 320×568 with text at 1.3×: none may overflow.
Future<void> expectNoSlideOverflows(WidgetTester tester, Locale locale) async {
  final symbol = locale.languageCode == 'tr' ? '₺' : r'$';
  final slides = wrappedSlides(longWrappedStats(), symbol);
  expect(slides, hasLength(11));
  for (final slide in slides) {
    await pumpWrappedSlide(tester, slide, locale: locale, textScale: 1.3);
    await tester.pump(const Duration(seconds: 2));
    expect(
      tester.takeException(),
      isNull,
      reason: '${slide.runtimeType} overflows at 320×568, text 1.3, $locale',
    );
  }
}
