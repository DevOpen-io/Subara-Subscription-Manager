import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subs_tracker/models/sub_slice.dart';
import 'package:subs_tracker/models/wrapped.dart';
import 'package:subs_tracker/widgets/wrapped/story_player.dart';
import 'package:subs_tracker/widgets/wrapped/wrapped_slides.dart';

WrappedStats _stats() {
  final netflix = SubSlice(
    id: 'n',
    name: 'Netflix',
    amount: 15,
    color: 0xFFE50914,
    startDate: DateTime(2026),
  );
  final top = WrappedSubTotal(sub: netflix, total: 165);
  return WrappedStats(
    year: 2026,
    total: 240,
    subCount: 2,
    monthlyAvg: 21.8,
    topSub: top,
    subTotals: [top],
    categories: const [
      WrappedCategoryShare(category: 'Streaming', total: 165, share: 0.69),
    ],
    monthTotals: List.filled(12, 20),
    peakMonth: 1,
    newSubs: const [],
    priceHikes: const [],
    cancelled: const [],
    savedTotal: 0,
    persona: WrappedPersona.streamer,
    missingCurrencies: const [],
  );
}

Future<void> _pump(
  WidgetTester tester,
  Future<void> Function(Uint8List png, Rect origin) onShare,
) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('tr')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          home: Scaffold(
            // The slide sits in the player, as in the app: its controls
            // must get their taps, not the player's tap-to-navigate layer.
            body: StoryPlayer(
              slides: [
                const Center(child: Text('previous slide')),
                ShareSlide(stats: _stats(), symbol: '₺', onShare: onShare),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.tapAt(const Offset(330, 420)); // to the share slide
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
}

/// Taps Share and lets the real image encoding finish.
Future<void> _share(WidgetTester tester) async {
  await tester.runAsync(() async {
    await tester.tap(find.byKey(const Key('wrapped-share')));
    await Future<void>.delayed(const Duration(milliseconds: 500));
  });
  await tester.pump();
}

final _total = find.textContaining('₺240', findRichText: true);

// easy_localization only loads once per test file, so the scenarios run in
// one test, in order.
void main() {
  testWidgets('share slide: amounts hidden by default, toggle shows them, '
      'share passes png bytes, failure shows snackbar', (tester) async {
    Uint8List? shared;
    Rect? origin;
    var fail = false;
    await _pump(tester, (png, at) async {
      if (fail) throw Exception('nope');
      shared = png;
      origin = at;
    });

    // Amounts hidden by default.
    expect(find.byType(ShareCard), findsOneWidget);
    expect(find.text('The Streamer'), findsOneWidget);
    expect(find.textContaining('Netflix', findRichText: true), findsWidgets);
    expect(_total, findsNothing);
    // Privacy: no amount at all on the card, not just the total.
    final cardTexts = find.descendant(
      of: find.byType(ShareCard),
      matching: find.textContaining('₺', findRichText: true),
    );
    expect(cardTexts, findsNothing);

    // Toggle shows amounts; the player does not navigate.
    await tester.tap(find.byKey(const Key('wrapped-amounts')));
    await tester.pump();
    expect(_total, findsOneWidget);
    expect(find.byType(ShareSlide), findsOneWidget);
    expect(find.text('previous slide'), findsNothing);

    // The label (in the player's "back" third) toggles too, no navigation.
    await tester.tap(find.text('Show amounts'));
    await tester.pump();
    expect(_total, findsNothing);
    expect(find.text('previous slide'), findsNothing);
    await tester.tap(find.text('Show amounts'));
    await tester.pump();
    expect(_total, findsOneWidget);

    // Share passes PNG bytes.
    await _share(tester);
    expect(shared, isNotNull);
    expect(shared!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    // The 9:16 card at 3x: 1080x1920 (IHDR width and height, big-endian).
    final header = ByteData.sublistView(shared!, 16, 24);
    expect(header.getUint32(0), 1080);
    expect(header.getUint32(4), 1920);
    // The iPad popover anchors to the Share button.
    expect(origin, tester.getRect(find.byKey(const Key('wrapped-share'))));
    expect(find.text('previous slide'), findsNothing);

    // Share failure shows a snackbar.
    fail = true;
    await _share(tester);
    expect(find.text('wrapped.share_failed'.tr()), findsOneWidget);

    // The share text links both stores, App Store first.
    final text = wrappedShareText();
    expect(text, contains(kAppStoreUrl));
    expect(text, contains(kPlayStoreUrl));
    expect(text.indexOf(kAppStoreUrl), lessThan(text.indexOf(kPlayStoreUrl)));
    expect(text, isNot(contains('{}')));
  });
}
