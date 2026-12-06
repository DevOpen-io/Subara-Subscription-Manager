import 'dart:math';

import 'billing.dart';
import 'money.dart';
import 'settings_view_model.dart';
import 'sub_slice.dart';

enum WrappedPersona { minimalist, collector, streamer, gamer, worker, balanced }

class WrappedSubTotal {
  const WrappedSubTotal({required this.sub, required this.total});

  /// The original (unconverted) subscription.
  final SubSlice sub;

  /// Spent in the year, in the main currency.
  final double total;
}

class WrappedCategoryShare {
  const WrappedCategoryShare({
    required this.category,
    required this.total,
    required this.share,
  });

  final String category;
  final double total;

  /// Fraction of the year's total, 0..1.
  final double share;
}

class WrappedPriceHike {
  const WrappedPriceHike({
    required this.sub,
    required this.at,
    required this.from,
    required this.to,
  });

  final SubSlice sub;
  final DateTime at;

  /// Your share per charge, in the main currency.
  final double from;
  final double to;
}

class WrappedStats {
  const WrappedStats({
    required this.year,
    required this.total,
    required this.subCount,
    required this.monthlyAvg,
    required this.topSub,
    required this.subTotals,
    required this.categories,
    required this.monthTotals,
    required this.peakMonth,
    required this.newSubs,
    required this.priceHikes,
    required this.cancelled,
    required this.savedTotal,
    required this.persona,
    required this.missingCurrencies,
  });

  final int year;
  final double total;
  final int subCount;
  final double monthlyAvg;
  final WrappedSubTotal topSub;

  /// Descending by total.
  final List<WrappedSubTotal> subTotals;

  /// Descending by total.
  final List<WrappedCategoryShare> categories;

  /// Length 12, January = index 0.
  final List<double> monthTotals;

  /// 1..12.
  final int peakMonth;
  final List<SubSlice> newSubs;
  final List<WrappedPriceHike> priceHikes;
  final List<SubSlice> cancelled;
  final double savedTotal;
  final WrappedPersona persona;
  final List<Currency> missingCurrencies;
}

const _streamingCategories = {'Streaming', 'Music'};
const _workCategories = {'Productivity', 'AI', 'Cloud', 'Developer'};
const _minChargedMonths = 3;

/// The year shown: in January it is still the previous year.
int wrappedYear(DateTime now) => now.month == 1 ? now.year - 1 : now.year;

bool isWrappedSeason(DateTime now) => now.month == 12 || now.month == 1;

String wrappedCategoryOf(SubSlice s) =>
    s.category ?? s.brand?.category ?? 'Other';

/// Year-in-review numbers, or null when there is too little data (fewer than
/// 3 months with spending, or nothing convertible to the main currency).
WrappedStats? buildWrapped(
  List<SubSlice> subs,
  SettingsViewModel settings,
  DateTime now,
) {
  final year = wrappedYear(now);
  final today = DateTime(now.year, now.month, now.day);
  final from = DateTime(year);
  final yearEnd = DateTime(year, 12, 31);
  final to = today.isBefore(yearEnd) ? today : yearEnd;

  final monthTotals = List<double>.filled(12, 0);
  final missing = <Currency>{};
  final subTotals = <WrappedSubTotal>[];
  final categoryTotals = <String, double>{};
  final priceHikes = <WrappedPriceHike>[];
  final cancelled = <SubSlice>[];
  final newSubs = <SubSlice>[];
  var savedTotal = 0.0;

  double? convert(SubSlice s, double amount, Currency? currency) =>
      settings.toMain(amount / s.people, currency ?? settings.currency);

  for (final s in subs) {
    if (s.status == SubStatus.paused) continue;
    if (s.status == SubStatus.cancelled && s.cancelledAt == null) continue;

    var total = 0.0;
    for (final d in s.paymentDates(to, limit: 400)) {
      if (d.isBefore(from)) continue;
      final p = s.priceOn(d);
      final v = convert(s, p.amount, p.currency);
      if (v == null) {
        missing.add(p.currency ?? settings.currency);
        continue;
      }
      total += v;
      monthTotals[d.month - 1] += v;
    }

    // Cancelled this year, even before its first charge of the year.
    final at = s.cancelledAt;
    if (s.status == SubStatus.cancelled && at != null && at.year == year) {
      cancelled.add(s);
      final saved = convert(s, s.savedSinceCancel(to), s.currency);
      if (saved != null) savedTotal += saved;
    }
    if (total <= 0) continue;

    subTotals.add(WrappedSubTotal(sub: s, total: total));
    final category = wrappedCategoryOf(s);
    categoryTotals[category] = (categoryTotals[category] ?? 0) + total;
    if (s.startDate.year == year) newSubs.add(s);

    for (final c in s.priceChanges) {
      if (c.at.year != year) continue;
      final a = convert(s, c.from.amount, c.from.currency);
      final b = convert(s, c.to.amount, c.to.currency);
      if (a != null && b != null && b > a) {
        priceHikes.add(WrappedPriceHike(sub: s, at: c.at, from: a, to: b));
      }
    }
  }

  final total = monthTotals.fold<double>(0, (a, b) => a + b);
  final chargedMonths = monthTotals.where((m) => m > 0).length;
  if (total <= 0 || chargedMonths < _minChargedMonths) return null;

  subTotals.sort((a, b) => b.total.compareTo(a.total));
  final categories = [
    for (final e in categoryTotals.entries)
      WrappedCategoryShare(
        category: e.key,
        total: e.value,
        share: e.value / total,
      ),
  ]..sort((a, b) => b.total.compareTo(a.total));

  final firstMonth = monthTotals.indexWhere((m) => m > 0) + 1;
  var peak = 0;
  for (var i = 1; i < 12; i++) {
    if (monthTotals[i] > monthTotals[peak]) peak = i;
  }

  return WrappedStats(
    year: year,
    total: total,
    subCount: subTotals.length,
    monthlyAvg: total / max(1, to.month - firstMonth + 1),
    topSub: subTotals.first,
    subTotals: subTotals,
    categories: categories,
    monthTotals: monthTotals,
    peakMonth: peak + 1,
    newSubs: newSubs,
    priceHikes: priceHikes,
    cancelled: cancelled,
    savedTotal: savedTotal,
    persona: _persona(subTotals.length, categories.first),
    missingCurrencies: missing.toList(),
  );
}

WrappedPersona _persona(int subCount, WrappedCategoryShare top) {
  if (subCount <= 3) return WrappedPersona.minimalist;
  if (subCount >= 10) return WrappedPersona.collector;
  if (top.share >= 0.5) {
    if (_streamingCategories.contains(top.category)) {
      return WrappedPersona.streamer;
    }
    if (top.category == 'Gaming') return WrappedPersona.gamer;
    if (_workCategories.contains(top.category)) return WrappedPersona.worker;
  }
  return WrappedPersona.balanced;
}
