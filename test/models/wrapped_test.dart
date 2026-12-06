import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subs_tracker/models/brand.dart';
import 'package:subs_tracker/models/settings_view_model.dart';
import 'package:subs_tracker/models/sub_slice.dart';
import 'package:subs_tracker/models/wrapped.dart';

int _n = 0;

SubSlice sub({
  String? name,
  double amount = 100,
  DateTime? start,
  Frequency frequency = Frequency.monthly,
  SubStatus status = SubStatus.active,
  DateTime? cancelledAt,
  int sharedWith = 1,
  Currency? currency,
  String? category,
  List<PriceChange> priceHistory = const [],
}) {
  _n++;
  return SubSlice(
    id: 'id$_n',
    name: name ?? 'sub$_n',
    amount: amount,
    color: 0,
    startDate: start ?? DateTime(2025, 3, 5),
    frequency: frequency,
    status: status,
    cancelledAt: cancelledAt,
    sharedWith: sharedWith,
    currency: currency,
    category: category,
    priceHistory: priceHistory,
  );
}

const settings = SettingsViewModel(
  theme: ThemeMode.light,
  currency: Currency.try_,
  exchangeRates: {Currency.usd: 30},
);

final now = DateTime(2026, 12, 6);

WrappedStats stats(List<SubSlice> subs, {DateTime? at}) {
  final s = buildWrapped(subs, settings, at ?? now);
  expect(s, isNotNull);
  return s!;
}

void main() {
  group('season', () {
    test('wrappedYear', () {
      expect(wrappedYear(DateTime(2026, 12, 6)), 2026);
      expect(wrappedYear(DateTime(2027, 1, 10)), 2026);
    });

    test('isWrappedSeason', () {
      expect(isWrappedSeason(DateTime(2026, 12)), isTrue);
      expect(isWrappedSeason(DateTime(2027, 1, 31)), isTrue);
      expect(isWrappedSeason(DateTime(2026, 11, 30)), isFalse);
      expect(isWrappedSeason(DateTime(2027, 2)), isFalse);
    });
  });

  group('totals', () {
    test('monthly sub from 2025 counts charges Jan..Dec 6', () {
      final s = stats([sub()]);
      expect(s.year, 2026);
      expect(s.total, 1200);
      expect(s.monthTotals, List.filled(12, 100));
      expect(s.subCount, 1);
      expect(s.monthlyAvg, closeTo(1200 / 12, 1e-9));
    });

    test('monthlyAvg spans from the first charge month', () {
      final s = stats([
        sub(start: DateTime(2026, 10, 5)),
      ], at: DateTime(2026, 12, 31));
      // Charges Oct, Nov, Dec = 300 over 3 months.
      expect(s.total, 300);
      expect(s.monthlyAvg, 100);
    });

    test('price change mid-year uses old price before', () {
      final s = stats([
        sub(
          amount: 120,
          start: DateTime(2025),
          priceHistory: [PriceChange(amount: 100, until: DateTime(2026, 7))],
        ),
      ]);
      expect(s.total, 1320);
      expect(s.priceHikes, hasLength(1));
      expect(s.priceHikes.single.from, 100);
      expect(s.priceHikes.single.to, 120);
      expect(s.priceHikes.single.at, DateTime(2026, 7));
    });

    test('cancelled mid-year stops at cancelledAt', () {
      final c = sub(
        amount: 50,
        start: DateTime(2025, 1, 10),
        status: SubStatus.cancelled,
        cancelledAt: DateTime(2026, 4, 20),
      );
      final s = stats([c, sub()]);
      expect(s.subTotals.firstWhere((t) => t.sub.id == c.id).total, 200);
      expect(s.cancelled.map((x) => x.id), [c.id]);
      expect(s.savedTotal, 350);
    });

    test('cancelled before its first in-year charge still counts as saved', () {
      final c = sub(
        amount: 1200,
        start: DateTime(2025, 2, 10),
        frequency: Frequency.yearly,
        status: SubStatus.cancelled,
        cancelledAt: DateTime(2026, 1, 20),
      );
      final s = stats([c, sub()]);
      expect(s.cancelled.map((x) => x.id), [c.id]);
      expect(s.savedTotal, 1200);
      expect(s.subCount, 1);
      expect(s.total, 1200);
      expect(s.subTotals.any((t) => t.sub.id == c.id), isFalse);
    });

    test('shared cost uses your share', () {
      final s = stats([sub(amount: 90, sharedWith: 3)]);
      expect(s.monthTotals.first, 30);
    });

    test('usd converted', () {
      final s = stats([sub(amount: 10, currency: Currency.usd)]);
      expect(s.monthTotals.first, 300);
    });

    test('paused excluded', () {
      final s = stats([sub(), sub(status: SubStatus.paused)]);
      expect(s.total, 1200);
      expect(s.subCount, 1);
    });

    test('legacy cancelled excluded', () {
      final s = stats([sub(), sub(status: SubStatus.cancelled)]);
      expect(s.total, 1200);
      expect(s.subCount, 1);
      expect(s.cancelled, isEmpty);
    });

    test('future sub contributes nothing', () {
      final s = stats([sub(), sub(start: DateTime(2027))]);
      expect(s.total, 1200);
      expect(s.subCount, 1);
    });

    test('yearly sub single charge', () {
      final y = sub(
        amount: 1200,
        start: DateTime(2024, 2, 10),
        frequency: Frequency.yearly,
      );
      final s = stats([y, sub(), sub()]);
      expect(s.monthTotals[1], 1200 + 200);
      expect(s.subTotals.firstWhere((t) => t.sub.id == y.id).total, 1200);
    });

    test('daily sub counts every day', () {
      final d = sub(
        amount: 1,
        start: DateTime(2026),
        frequency: Frequency.daily,
      );
      final s = stats([d]);
      expect(s.total, 340);
    });

    test('new subs', () {
      final fresh = sub(start: DateTime(2026, 2));
      final old = sub(start: DateTime(2025, 2));
      final s = stats([fresh, old]);
      expect(s.newSubs.map((x) => x.id), [fresh.id]);
    });

    test('january window covers the whole previous year', () {
      final s = stats([sub()], at: DateTime(2027, 1, 10));
      expect(s.year, 2026);
      expect(s.total, 1200);
      expect(s.monthTotals.last, 100);
      expect(s.monthlyAvg, 100);
    });
  });

  group('eligibility', () {
    test('under 3 charged months is null', () {
      expect(
        buildWrapped([sub(start: DateTime(2026, 11))], settings, now),
        isNull,
      );
    });

    test('only unconvertible subs is null', () {
      const noRate = SettingsViewModel(
        theme: ThemeMode.light,
        currency: Currency.try_,
      );
      expect(buildWrapped([sub(currency: Currency.usd)], noRate, now), isNull);
    });

    test('missingCurrencies listed', () {
      final s = stats([sub(), sub(currency: Currency.gbp)]);
      expect(s.missingCurrencies, [Currency.gbp]);
      expect(s.subCount, 1);
    });

    test('empty list is null', () {
      expect(buildWrapped(const [], settings, now), isNull);
    });
  });

  group('rankings', () {
    test('peakMonth is the highest month', () {
      final s = stats([
        sub(),
        sub(
          amount: 500,
          start: DateTime(2025, 3, 10),
          frequency: Frequency.yearly,
        ),
      ]);
      expect(s.peakMonth, 3);
    });

    test('peakMonth ties go to the earliest month', () {
      expect(stats([sub()]).peakMonth, 1);
    });

    test('topSub, subTotals and categories sorted desc', () {
      final big = sub(amount: 300, category: 'Cloud');
      final small = sub(amount: 100, category: 'Music');
      final s = stats([small, big]);
      expect(s.topSub.sub.id, big.id);
      expect(s.subTotals.map((t) => t.total), [3600, 1200]);
      expect(s.categories.map((c) => c.category), ['Cloud', 'Music']);
      expect(
        s.categories.fold<double>(0, (a, c) => a + c.share),
        closeTo(1, 1e-9),
      );
    });

    test('category falls back to brand then Other', () {
      expect(wrappedCategoryOf(sub(category: 'Gaming')), 'Gaming');
      expect(
        wrappedCategoryOf(
          sub().copyWith(
            brand: const Brand(text: 'x', category: 'Music'),
          ),
        ),
        'Music',
      );
      expect(wrappedCategoryOf(sub()), 'Other');
    });
  });

  group('persona', () {
    List<SubSlice> mix(String top, int topCount, int others) => [
      for (var i = 0; i < topCount; i++) sub(category: top),
      for (var i = 0; i < others; i++) sub(category: 'Cat$i'),
    ];

    test('minimalist', () {
      expect(stats(mix('Streaming', 3, 0)).persona, WrappedPersona.minimalist);
    });

    test('collector', () {
      expect(stats(mix('Streaming', 3, 7)).persona, WrappedPersona.collector);
    });

    test('streamer', () {
      expect(stats(mix('Streaming', 3, 2)).persona, WrappedPersona.streamer);
      expect(stats(mix('Music', 3, 2)).persona, WrappedPersona.streamer);
    });

    test('gamer', () {
      expect(stats(mix('Gaming', 3, 2)).persona, WrappedPersona.gamer);
    });

    test('worker', () {
      expect(stats(mix('Developer', 3, 2)).persona, WrappedPersona.worker);
    });

    test('balanced', () {
      expect(stats(mix('Other', 1, 4)).persona, WrappedPersona.balanced);
    });
  });
}
