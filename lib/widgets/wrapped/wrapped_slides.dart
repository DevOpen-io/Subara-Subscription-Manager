import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/sub_slice.dart';
import '../../models/wrapped.dart';
import '../../utils/app_theme.dart';
import '../brand_logo.dart';
import 'wrapped_art.dart';

export 'wrapped_art.dart';

part 'share_card.dart';

/// Hairlines and empty tracks on the dark surface.
const _track = Color(0xFF2E2829);

/// Top 5 needs at least this many subscriptions with spending.
const _minRanked = 2;

/// The slides in story order. Slides with nothing to say are left out.
List<Widget> wrappedSlides(WrappedStats s, String symbol) => [
  IntroSlide(stats: s, symbol: symbol),
  TotalSlide(stats: s, symbol: symbol),
  if (s.subTotals.length >= _minRanked) TopSubsSlide(stats: s, symbol: symbol),
  TopSubSlide(stats: s, symbol: symbol),
  TopCategorySlide(stats: s, symbol: symbol),
  PeakMonthSlide(stats: s, symbol: symbol),
  if (s.newSubs.isNotEmpty) NewSubsSlide(stats: s, symbol: symbol),
  if (s.priceHikes.isNotEmpty) PriceHikesSlide(stats: s, symbol: symbol),
  if (s.cancelled.isNotEmpty) CutSavedSlide(stats: s, symbol: symbol),
  PersonaSlide(stats: s, symbol: symbol),
  ShareSlide(stats: s, symbol: symbol),
];

// Wraps a translation argument so [_Headline] can paint it in the accent.
String _em(Object value) => '\u{E000}$value\u{E001}';
final _emPattern = RegExp('\u{E000}(.*?)\u{E001}', unicode: true);

/// Totals of 100 or more drop the cents; [exact] keeps them (prices).
/// [digitsOf] picks the precision from another value, so a count-up keeps
/// one format all the way to its target.
String _money(
  BuildContext context,
  double value,
  String symbol, {
  bool exact = false,
  double? digitsOf,
}) {
  final digits = !exact && (digitsOf ?? value).abs() >= 100 ? 0 : 2;
  final format = NumberFormat.decimalPatternDigits(
    locale: context.locale.toString(),
    decimalDigits: digits,
  );
  return '$symbol${format.format(value)}';
}

/// Brand colors are often black or very dark; keep the hue, lift the
/// lightness so it reads on the dark surface. Greys fall back to [fallback].
Color _legibleOnDark(Color c, Color fallback) {
  final hsl = HSLColor.fromColor(c);
  if (hsl.saturation < 0.2) return fallback;
  if (hsl.lightness >= 0.55) return c;
  return hsl.withLightness(0.62).toColor();
}

/// Display sizes are designed at 390pt wide; narrow phones get smaller type.
double _scaled(BuildContext context, double size) =>
    size * (MediaQuery.sizeOf(context).width / 390).clamp(0.78, 1.0);

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

class IntroSlide extends StatelessWidget {
  const IntroSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.violet;
    return _SlideFrame(
      year: stats.year,
      background: const ColoredBox(color: kWrappedViolet),
      decor: const _IntroDecor(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          // A giant sideways year fills the space above the headline, poster
          // style, bleeding off the right edge.
          Expanded(
            child: _Reveal(order: 0, child: _SideYear(year: stats.year)),
          ),
          const SizedBox(height: 12),
          // Bleeds off the left edge, through the slide padding.
          Transform.translate(
            offset: const Offset(-24, 0),
            child: const CheckerBlock(columns: 6, rows: 2, cell: 18),
          ),
          const SizedBox(height: 20),
          _Reveal(
            order: 1,
            child: _Headline(
              'wrapped.intro_title'.tr(args: [_em(stats.year)]),
              accent: pair.light,
              size: 52,
            ),
          ),
          const SizedBox(height: 20),
          const _Reveal(order: 2, child: _TapHint()),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _SideYear extends StatelessWidget {
  const _SideYear({required this.year});

  final int year;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: 0.46,
        child: Transform.translate(
          offset: const Offset(18, 0),
          child: RotatedBox(
            quarterTurns: 1,
            child: FittedBox(
              child: Text(
                '$year',
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  color: kWrappedLime,
                  fontSize: 200,
                  height: 0.86,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -10,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TapHint extends StatelessWidget {
  const _TapHint();

  @override
  Widget build(BuildContext context) {
    return Text(
      'wrapped.tap_hint'.tr(),
      style: const TextStyle(
        color: kWrappedInk,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _IntroDecor extends StatelessWidget {
  const _IntroDecor();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(
          bottom: 14,
          right: 24,
          child: Squiggle(
            color: kWrappedSurface,
            size: Size(140, 38),
            stroke: 4,
          ),
        ),
      ],
    );
  }
}

class TotalSlide extends StatelessWidget {
  const TotalSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.coral;
    final missing = stats.missingCurrencies;
    final total = stats.total;
    return _SlideFrame(
      year: stats.year,
      background: const _Blobs(pair: pair, seed: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 2),
          _Reveal(
            order: 1,
            child: ExcludeSemantics(child: _Lead('wrapped.total_lead'.tr())),
          ),
          const SizedBox(height: 4),
          _Reveal(
            order: 2,
            child: Semantics(
              label: 'wrapped.total'.plural(
                stats.subCount,
                args: [_money(context, total, symbol), '${stats.subCount}'],
              ),
              excludeSemantics: true,
              child: _CountUp(
                value: total,
                format: (v) => _money(context, v, symbol, digitsOf: total),
                style: _display(context, pair.light, 96),
              ),
            ),
          ),
          const SizedBox(height: 4),
          _Reveal(
            order: 3,
            // The number's label already reads the whole sentence.
            child: ExcludeSemantics(
              child: _Lead(
                'wrapped.total_subs'.plural(
                  stats.subCount,
                  args: ['${stats.subCount}'],
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          _Reveal(
            order: 4,
            child: _Chip(
              'wrapped.monthly_avg'.tr(
                args: [_money(context, stats.monthlyAvg, symbol)],
              ),
              color: pair.light,
            ),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 14),
            _Reveal(
              order: 5,
              child: _Note(
                'wrapped.missing_rates'.tr(
                  args: [missing.map((c) => c.code).join(', ')],
                ),
              ),
            ),
          ],
          const Spacer(flex: 3),
        ],
      ),
    );
  }
}

/// Like Spotify's "Top Artists": the five biggest spends, ranked, each on a
/// bar sized to its share of the leader.
class TopSubsSlide extends StatelessWidget {
  const TopSubsSlide({super.key, required this.stats, required this.symbol});

  static const _max = 5;

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.violet;
    final ranked = stats.subTotals.take(_max).toList();
    final top = ranked.first.total;
    return _SlideFrame(
      year: stats.year,
      background: const _Blobs(pair: pair, seed: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          _Reveal(
            order: 1,
            child: _Headline(
              'wrapped.top_subs_title'.tr(),
              accent: pair.light,
              size: 42,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            flex: 8,
            child: LayoutBuilder(
              builder: (context, box) => ListView.builder(
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemExtent: math.min(76, box.maxHeight / _max),
                itemCount: ranked.length,
                itemBuilder: (context, i) => _Reveal(
                  order: 2 + i,
                  child: _RankRow(
                    rank: i + 1,
                    entry: ranked[i],
                    fraction: top <= 0 ? 0 : ranked[i].total / top,
                    symbol: symbol,
                    pair: pair,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.entry,
    required this.fraction,
    required this.symbol,
    required this.pair,
  });

  final int rank;
  final WrappedSubTotal entry;
  final double fraction;
  final String symbol;
  final WrappedPair pair;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Stack(
        children: [
          Positioned.fill(
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fraction.clamp(0.28, 1.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: pair.deep.withValues(alpha: rank == 1 ? 0.75 : 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$rank',
                      style: TextStyle(
                        color: pair.light,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                LayoutBuilder(
                  builder: (context, box) => _LogoTile(
                    sub: entry.sub,
                    size: math.min(40, box.maxHeight - 8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entry.sub.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kWrappedInk,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _money(context, entry.total, symbol),
                  style: const TextStyle(
                    color: kWrappedInk,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TopSubSlide extends StatelessWidget {
  const TopSubSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.blue;
    final top = stats.topSub;
    final sub = top.sub;
    final accent = _legibleOnDark(Color(sub.color), pair.light);
    final size = MediaQuery.sizeOf(context);
    final art = math.min(size.width * 0.6, size.height * 0.3);
    final share = stats.total <= 0 ? 0.0 : top.total / stats.total * 100;
    return _SlideFrame(
      year: stats.year,
      background: const _Blobs(pair: pair, seed: 2),
      child: Column(
        children: [
          const Spacer(flex: 2),
          _Reveal(
            order: 1,
            pop: true,
            child: Burst(
              color: accent,
              size: art,
              points: 14,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: kWrappedInk,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.all(art * 0.13),
                  child: SubLeadingIcon(
                    name: sub.name,
                    color: Color(sub.color),
                    brand: sub.brand,
                    size: art * 0.36,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          _Reveal(
            order: 2,
            child: _Headline(
              'wrapped.top_sub'.tr(args: [_em(sub.name)]),
              accent: pair.light,
              size: 36,
              center: true,
              maxLines: 4,
            ),
          ),
          const SizedBox(height: 18),
          _Reveal(
            order: 3,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _Chip(
                  'wrapped.this_year'.tr(
                    args: [_money(context, top.total, symbol)],
                  ),
                  color: pair.light,
                ),
                _Chip(
                  'wrapped.top_sub_share'.tr(args: ['${share.round()}']),
                  color: kWrappedInk,
                ),
              ],
            ),
          ),
          const Spacer(flex: 3),
        ],
      ),
    );
  }
}

class TopCategorySlide extends StatelessWidget {
  const TopCategorySlide({
    super.key,
    required this.stats,
    required this.symbol,
  });

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.magenta;
    final top = stats.categories.first;
    final size = MediaQuery.sizeOf(context);
    final ring = math.min(size.width * 0.62, size.height * 0.32);
    return _SlideFrame(
      year: stats.year,
      background: const _Blobs(pair: pair, seed: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 2),
          _Reveal(
            order: 1,
            child: Center(
              child: _ShareRing(share: top.share, size: ring, pair: pair),
            ),
          ),
          const SizedBox(height: 32),
          _Reveal(
            order: 2,
            child: _Headline(
              'wrapped.top_category'.tr(
                args: [_em(top.category), _em((top.share * 100).round())],
              ),
              accent: pair.light,
              size: 36,
              maxLines: 4,
            ),
          ),
          const SizedBox(height: 16),
          _Reveal(
            order: 3,
            child: _Chip(
              'wrapped.this_year'.tr(
                args: [_money(context, top.total, symbol)],
              ),
              color: pair.light,
            ),
          ),
          const Spacer(flex: 3),
        ],
      ),
    );
  }
}

/// Donut of the top category's share, with the percentage counting up in
/// the middle.
class _ShareRing extends StatelessWidget {
  const _ShareRing({
    required this.share,
    required this.size,
    required this.pair,
  });

  final double share;
  final double size;
  final WrappedPair pair;

  @override
  Widget build(BuildContext context) {
    final target = (share * 100).round().toDouble();
    return _Tween(
      value: target,
      builder: (context, v) => CustomPaint(
        painter: _RingPainter(
          fraction: v / 100,
          color: pair.light,
          track: pair.deep.withValues(alpha: 0.45),
        ),
        child: SizedBox.square(
          dimension: size,
          child: Padding(
            padding: EdgeInsets.all(size * 0.2),
            child: FittedBox(
              child: Text(
                '${v.round()}%',
                style: _display(context, pair.light, 72),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double fraction;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.14;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(rect, 0, 2 * math.pi, false, paint..color = track)
      ..drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * fraction.clamp(0.0, 1.0),
        false,
        paint..color = color,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}

class PeakMonthSlide extends StatelessWidget {
  const PeakMonthSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.coral;
    final locale = context.locale.toString();
    final month = DateFormat.MMMM(
      locale,
    ).format(DateTime(stats.year, stats.peakMonth));
    return _SlideFrame(
      year: stats.year,
      background: const _Blobs(pair: pair, seed: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          _Reveal(
            order: 1,
            child: _Headline(
              'wrapped.peak_month'.tr(args: [_em(month)]),
              accent: pair.light,
              size: 42,
            ),
          ),
          const SizedBox(height: 32),
          Flexible(
            flex: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: _Reveal(
                order: 2,
                child: _MonthBars(
                  totals: stats.monthTotals,
                  peak: stats.peakMonth - 1,
                  year: stats.year,
                  locale: locale,
                  pair: pair,
                  peakLabel: 'wrapped.peak_month_amount'.tr(
                    args: [
                      _money(
                        context,
                        stats.monthTotals[stats.peakMonth - 1],
                        symbol,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _MonthBars extends StatelessWidget {
  const _MonthBars({
    required this.totals,
    required this.peak,
    required this.year,
    required this.locale,
    required this.pair,
    required this.peakLabel,
  });

  final List<double> totals;
  final int peak;
  final int year;
  final String locale;
  final WrappedPair pair;
  final String peakLabel;

  @override
  Widget build(BuildContext context) {
    final max = totals.fold<double>(0, (a, b) => b > a ? b : a);
    final initial = DateFormat('MMMMM', locale);
    final grow = _RevealScope.of(context);
    return Column(
      children: [
        // Align keeps the pill inside the row even over January/December.
        Align(
          alignment: Alignment(-1 + 2 * (peak + 0.5) / 12, 0),
          child: _Chip(peakLabel, color: pair.light, small: true),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: AnimatedBuilder(
            animation: grow,
            builder: (context, _) {
              final t = const Interval(
                0.25,
                0.85,
                curve: Curves.easeOutQuart,
              ).transform(grow.value);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(
                  12,
                  (i) => Expanded(
                    child: _MonthBar(
                      fraction: (max <= 0 ? 0 : totals[i] / max) * t,
                      label: initial.format(DateTime(year, i + 1)),
                      color: i == peak
                          ? pair.light
                          : kWrappedInk.withValues(alpha: 0.22),
                      labelColor: i == peak ? pair.light : kWrappedInk,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.fraction,
    required this.label,
    required this.color,
    required this.labelColor,
  });

  final double fraction;
  final String label;
  final Color color;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.5),
      child: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: fraction.clamp(0.04, 1.0),
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class NewSubsSlide extends StatelessWidget {
  const NewSubsSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.violet;
    final count = stats.newSubs.length;
    return _SlideFrame(
      year: stats.year,
      background: const _Blobs(pair: pair, seed: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          _Reveal(
            order: 1,
            child: _Headline(
              'wrapped.new_subs'.plural(count, args: [_em(count)]),
              accent: pair.light,
              size: 42,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            flex: 3,
            child: _CardStack(subs: stats.newSubs, pair: pair),
          ),
        ],
      ),
    );
  }
}

/// Up to four tilted, overlapping cards, like a hand of trading cards.
class _CardStack extends StatelessWidget {
  const _CardStack({required this.subs, required this.pair});

  static const _shown = 4;
  static const _tilts = [-0.12, 0.09, -0.05, 0.14];
  static const _xs = [-0.85, 0.8, -0.3, 0.9];
  static const _ys = [-0.85, -0.3, 0.9, 0.95];

  final List<SubSlice> subs;
  final WrappedPair pair;

  @override
  Widget build(BuildContext context) {
    final shown = math.min(subs.length, _shown);
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(box.maxWidth * 0.42, box.maxHeight * 0.48);
        // A single card sits in the middle; several fan out.
        // Earlier cards paint last, so no card hides the name strip of the
        // one above it.
        return Stack(
          children: List.generate(shown, (j) {
            final i = shown - 1 - j;
            return Align(
              alignment: shown == 1
                  ? Alignment.center
                  : Alignment(_xs[i], _ys[i]),
              child: _Reveal(
                order: 2 + i,
                pop: true,
                child: Transform.rotate(
                  angle: _tilts[i],
                  child: _SubCard(
                    sub: subs[i],
                    width: width,
                    border: i.isEven ? pair.light : kWrappedInk,
                    more: i == shown - 1 ? subs.length - shown : 0,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _SubCard extends StatelessWidget {
  const _SubCard({
    required this.sub,
    required this.width,
    required this.border,
    this.more = 0,
  });

  final SubSlice sub;
  final double width;
  final Color border;

  /// Subscriptions not shown; a badge counts them.
  final int more;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * 1.22,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF231D1E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(width * 0.1),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: kWrappedInk,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(width * 0.1),
                      child: SubLeadingIcon(
                        name: sub.name,
                        color: Color(sub.color),
                        brand: sub.brand,
                        size: width * 0.32,
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sub.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: kWrappedInk,
                        fontSize: width * 0.13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  if (more > 0)
                    Text(
                      '+$more',
                      style: TextStyle(
                        color: border,
                        fontSize: width * 0.12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PriceHikesSlide extends StatelessWidget {
  const PriceHikesSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.blue;
    final count = stats.priceHikes.length;
    return _SlideFrame(
      year: stats.year,
      background: const _Blobs(pair: pair, seed: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          _Reveal(
            order: 1,
            child: _Headline(
              'wrapped.price_hikes'.plural(count, args: [_em(count)]),
              accent: pair.light,
              size: 42,
            ),
          ),
          const SizedBox(height: 24),
          Flexible(
            flex: 8,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: _HikeRow.height * count.clamp(1, 4),
              ),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemExtent: _HikeRow.height,
                itemCount: count,
                itemBuilder: (context, i) => _Reveal(
                  order: 2 + i,
                  child: _HikeRow(
                    hike: stats.priceHikes[i],
                    symbol: symbol,
                    accent: pair.light,
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _HikeRow extends StatelessWidget {
  const _HikeRow({
    required this.hike,
    required this.symbol,
    required this.accent,
  });

  static const height = 68.0;

  final WrappedPriceHike hike;
  final String symbol;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final sub = hike.sub;
    const price = TextStyle(
      color: kWrappedInk,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: kWrappedSurface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              _LogoTile(sub: sub, size: 38),
              const SizedBox(width: 12),
              // Name on its own line, so it never gets squeezed out by the
              // prices; the prices keep their natural width below it.
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kWrappedInk,
                        fontSize: 16,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _money(context, hike.from, symbol, exact: true),
                            style: price,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: accent,
                            ),
                          ),
                          Text(
                            _money(context, hike.to, symbol, exact: true),
                            style: price.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CutSavedSlide extends StatelessWidget {
  const CutSavedSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.magenta;
    final cut = 'wrapped.cut_count'.plural(stats.cancelled.length);
    final saved = stats.savedTotal;
    return _SlideFrame(
      year: stats.year,
      background: const _Blobs(pair: pair, seed: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 2),
          _Reveal(
            order: 1,
            pop: true,
            child: SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                itemCount: stats.cancelled.length,
                separatorBuilder: (context, i) => const SizedBox(width: 12),
                itemBuilder: (context, i) =>
                    _CutTile(sub: stats.cancelled[i], stamp: pair.light),
              ),
            ),
          ),
          const SizedBox(height: 28),
          _Reveal(
            order: 2,
            // With savings, the amount's label reads the whole sentence.
            child: ExcludeSemantics(
              excluding: saved > 0,
              child: _Headline(
                'wrapped.cut_only'.tr(args: [_em(cut)]),
                accent: pair.light,
                size: 36,
              ),
            ),
          ),
          if (saved > 0) ...[
            const SizedBox(height: 24),
            _Reveal(
              order: 3,
              child: ExcludeSemantics(child: _Lead('wrapped.saved_label'.tr())),
            ),
            _Reveal(
              order: 4,
              child: Semantics(
                label: 'wrapped.cut_saved'.tr(
                  args: [cut, _money(context, saved, symbol)],
                ),
                excludeSemantics: true,
                child: _CountUp(
                  value: saved,
                  format: (v) => _money(context, v, symbol, digitsOf: saved),
                  style: _display(context, pair.light, 88),
                ),
              ),
            ),
          ],
          const Spacer(flex: 3),
        ],
      ),
    );
  }
}

/// A cancelled subscription: greyed logo with a slash through it.
class _CutTile extends StatelessWidget {
  const _CutTile({required this.sub, required this.stamp});

  static const _grey = ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 0.7, 0,
  ]);

  final SubSlice sub;
  final Color stamp;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _SlashPainter(stamp),
      child: ColorFiltered(
        colorFilter: _grey,
        child: _LogoTile(sub: sub, size: 76),
      ),
    );
  }
}

class _SlashPainter extends CustomPainter {
  _SlashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(size.width * 0.08, size.height * 0.92),
      Offset(size.width * 0.92, size.height * 0.08),
      Paint()
        ..color = color
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SlashPainter old) => old.color != color;
}

class PersonaSlide extends StatelessWidget {
  const PersonaSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final key = 'wrapped.persona.${stats.persona.name}';
    final size = MediaQuery.sizeOf(context);
    final burst = math.min(size.width * 0.46, size.height * 0.24);
    return _SlideFrame(
      year: stats.year,
      background: const ColoredBox(color: kWrappedCoral),
      labelColor: kWrappedSurface,
      decor: const _PersonaDecor(),
      child: Column(
        children: [
          const Spacer(flex: 2),
          _Reveal(
            order: 1,
            pop: true,
            child: Burst(
              color: WrappedPair.magenta.light,
              size: burst,
              child: Icon(
                switch (stats.persona) {
                  WrappedPersona.minimalist => Icons.spa_outlined,
                  WrappedPersona.collector =>
                    Icons.auto_awesome_motion_outlined,
                  WrappedPersona.streamer => Icons.play_circle_outline_rounded,
                  WrappedPersona.gamer => Icons.sports_esports_outlined,
                  WrappedPersona.worker => Icons.work_outline_rounded,
                  WrappedPersona.balanced => Icons.balance_rounded,
                },
                size: burst * 0.36,
                color: kWrappedSurface,
              ),
            ),
          ),
          const SizedBox(height: 28),
          _Reveal(
            order: 2,
            child: Text(
              'wrapped.persona_label'.tr(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kWrappedSurface,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 6),
          _Reveal(
            order: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$key.title'.tr(),
                maxLines: 1,
                style: _display(context, kWrappedSurface, 64),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _Reveal(
            order: 4,
            child: Text(
              '$key.tagline'.tr(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kWrappedSurface,
                fontSize: 20,
                height: 1.3,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const Spacer(flex: 3),
        ],
      ),
    );
  }
}

class _PersonaDecor extends StatelessWidget {
  const _PersonaDecor();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 40,
          child: _CheckerStrip(),
        ),
        Positioned(
          top: 96,
          right: -24,
          child: Burst(
            color: kWrappedSurface,
            size: 96,
            points: 9,
            depth: 0.35,
            outline: true,
          ),
        ),
        Positioned(
          bottom: 64,
          left: 18,
          child: Squiggle(
            color: kWrappedSurface,
            size: Size(120, 34),
            stroke: 4,
          ),
        ),
      ],
    );
  }
}

/// A checker strip that fills its width with square cells.
class _CheckerStrip extends StatelessWidget {
  const _CheckerStrip();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const rows = 2;
        final cell = box.maxHeight / rows;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: double.infinity,
            child: CheckerBlock(
              columns: (box.maxWidth / cell).ceil(),
              rows: rows,
              cell: cell,
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Slide scaffolding

TextStyle _display(BuildContext context, Color color, double size) {
  final s = _scaled(context, size);
  return TextStyle(
    color: color,
    fontSize: s,
    height: 1,
    fontWeight: FontWeight.w900,
    letterSpacing: -s * 0.045,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

class _Blobs extends StatelessWidget {
  const _Blobs({required this.pair, required this.seed});

  final WrappedPair pair;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final ambient = WrappedAmbient.maybeOf(context);
    return LiquidBlobs(
      pair: pair,
      seed: seed,
      animation: _reduceMotion(context) ? null : ambient,
    );
  }
}

/// Shared slide scaffold: background art, the app/year label on top and the
/// slide's [child] below, revealed in a short stagger (instant when
/// animations are disabled).
class _SlideFrame extends StatefulWidget {
  const _SlideFrame({
    required this.year,
    required this.background,
    required this.child,
    this.decor,
    this.labelColor = kWrappedInk,
  });

  final int year;
  final Widget background;

  /// Painted motifs between the background and the content.
  final Widget? decor;
  final Color labelColor;
  final Widget child;

  @override
  State<_SlideFrame> createState() => _SlideFrameState();
}

class _SlideFrameState extends State<_SlideFrame>
    with SingleTickerProviderStateMixin {
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_reduceMotion(context)) {
      _reveal.value = 1;
    } else {
      _reveal.forward();
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decor = widget.decor;
    return _RevealScope(
      animation: _reveal,
      child: Stack(
        children: [
          Positioned.fill(child: widget.background),
          if (decor != null) Positioned.fill(child: decor),
          Positioned.fill(
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Reveal(
                        order: 0,
                        child: _TopLabel(
                          year: widget.year,
                          color: widget.labelColor,
                        ),
                      ),
                      Expanded(child: widget.child),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopLabel extends StatelessWidget {
  const _TopLabel({required this.year, required this.color});

  final int year;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SubaraMark(size: 20),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '${'settings.app_name'.tr()} · $year',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _RevealScope extends InheritedWidget {
  const _RevealScope({required this.animation, required super.child});

  final Animation<double> animation;

  /// Outside a slide (e.g. the share card) everything is fully shown.
  static Animation<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RevealScope>()?.animation ??
      kAlwaysCompleteAnimation;

  @override
  bool updateShouldNotify(_RevealScope old) => animation != old.animation;
}

Interval _stagger(int order, Curve curve) {
  final start = math.min(order * 0.08, 0.6);
  return Interval(start, start + 0.4, curve: curve);
}

/// Slides up and fades in at its [order] in the slide's stagger; [pop]
/// scales up instead.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.order, required this.child, this.pop = false});

  final int order;
  final bool pop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (pop) return _Pop(order: order, child: child);
    final animation = _RevealScope.of(context);
    final interval = _stagger(order, Curves.easeOutQuart);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = interval.transform(animation.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 28 * (1 - t)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _Pop extends StatelessWidget {
  const _Pop({required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = _RevealScope.of(context);
    final scale = _stagger(order, Curves.easeOutBack);
    final fade = _stagger(order, Curves.easeOut);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Opacity(
        opacity: fade.transform(animation.value),
        child: Transform.scale(
          scale: 0.6 + 0.4 * scale.transform(animation.value),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Animates from 0 to [value] once, on first build (900ms, easeOutCubic);
/// jumps straight to [value] when animations are disabled.
class _Tween extends StatelessWidget {
  const _Tween({required this.value, required this.builder});

  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) {
    final still = _reduceMotion(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? value : 0, end: value),
      duration: still ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => builder(context, v),
    );
  }
}

/// A big number counting up to [value], scaled down to fit its line.
class _CountUp extends StatelessWidget {
  const _CountUp({
    required this.value,
    required this.format,
    required this.style,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return _Tween(
      value: value,
      builder: (context, v) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(format(v), maxLines: 1, style: style),
      ),
    );
  }
}

/// A sentence with the [_em]-marked values painted in [accent].
class _Headline extends StatelessWidget {
  const _Headline(
    this.text, {
    required this.accent,
    this.size = 40,
    this.center = false,
    this.maxLines,
  });

  final String text;
  final Color accent;
  final double size;
  final bool center;

  /// For sentences around user-entered names, which can be any length.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final size = _scaled(context, this.size);
    final base = TextStyle(
      color: kWrappedInk,
      fontSize: size,
      height: 1.05,
      fontWeight: FontWeight.w900,
      letterSpacing: -size * 0.035,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final emphasis = TextStyle(color: accent);
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in _emPattern.allMatches(text)) {
      spans
        ..add(TextSpan(text: text.substring(at, m.start)))
        ..add(TextSpan(text: m.group(1), style: emphasis));
      at = m.end;
    }
    spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(
      TextSpan(style: base, children: spans),
      textAlign: center ? TextAlign.center : TextAlign.start,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}

/// Medium line above or below a big number.
class _Lead extends StatelessWidget {
  const _Lead(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: kWrappedInk,
        fontSize: _scaled(context, 24),
        height: 1.15,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: kWrappedInk,
        fontSize: 13,
        height: 1.35,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// A solid pill with dark text.
class _Chip extends StatelessWidget {
  const _Chip(this.text, {required this.color, this.small = false});

  final String text;
  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: small ? 12 : 16,
          vertical: small ? 6 : 9,
        ),
        child: Text(
          text,
          style: TextStyle(
            color: kWrappedSurface,
            fontSize: small ? 13 : 15,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// Logo on a light plate: brand marks are often black, which would vanish
/// on the dark surface.
class _LogoTile extends StatelessWidget {
  const _LogoTile({required this.sub, required this.size});

  final SubSlice sub;
  final double size;

  @override
  Widget build(BuildContext context) {
    final inset = size * 0.12;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: kWrappedInk,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Padding(
        padding: EdgeInsets.all(inset),
        child: SubLeadingIcon(
          name: sub.name,
          color: Color(sub.color),
          brand: sub.brand,
          size: size - inset * 2,
        ),
      ),
    );
  }
}
