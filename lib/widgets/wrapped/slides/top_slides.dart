import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../models/wrapped.dart';
import '../../brand_logo.dart';
import '../src/scaffold.dart';
import '../wrapped_art.dart';

/// Brand colors are often black or very dark; keep the hue, lift the
/// lightness so it reads on the dark surface. Greys fall back to [fallback].
Color _legibleOnDark(Color c, Color fallback) {
  final hsl = HSLColor.fromColor(c);
  if (hsl.saturation < 0.2) return fallback;
  if (hsl.lightness >= 0.55) return c;
  return hsl.withLightness(0.62).toColor();
}

class TopSubSlide extends StatelessWidget {
  const TopSubSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.coral;
    final top = stats.topSub;
    final sub = top.sub;
    final accent = _legibleOnDark(Color(sub.color), pair.light);
    final share = stats.total <= 0 ? 0.0 : top.total / stats.total * 100;
    return SlideFrame(
      year: stats.year,
      background: const Blobs(pair: pair, seed: 2),
      child: Column(
        children: [
          const Spacer(),
          // The art takes what the text leaves, so large text never
          // pushes the slide past the screen.
          Expanded(
            flex: 6,
            child: _ArtSpace(
              widthFactor: 0.62,
              builder: (art) => Reveal(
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
            ),
          ),
          const SizedBox(height: 24),
          Reveal(
            order: 2,
            child: Headline(
              'wrapped.top_sub'.tr(args: [em(sub.name)]),
              accent: pair.light,
              size: 36,
              center: true,
              maxLines: 4,
            ),
          ),
          const SizedBox(height: 16),
          Reveal(
            order: 3,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                StatChip(
                  'wrapped.this_year'.tr(
                    args: [money(context, top.total, symbol)],
                  ),
                  color: pair.light,
                ),
                StatChip(
                  'wrapped.top_sub_share'.tr(args: ['${share.round()}']),
                  color: kWrappedInk,
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

/// Centres a square of [widthFactor] of the width, shrunk to the height
/// the rest of the slide leaves.
class _ArtSpace extends StatelessWidget {
  const _ArtSpace({required this.widthFactor, required this.builder});

  final double widthFactor;
  final Widget Function(double size) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Center(
        child: builder(math.min(box.maxWidth * widthFactor, box.maxHeight)),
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
    final percent = NumberFormat.percentPattern(context.locale.toString());
    return SlideFrame(
      year: stats.year,
      background: const Blobs(pair: pair, seed: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Expanded(
            flex: 6,
            child: _ArtSpace(
              widthFactor: 0.64,
              builder: (ring) => Reveal(
                order: 1,
                child: _ShareRing(
                  share: top.share,
                  size: ring,
                  pair: pair,
                  percent: percent,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Reveal(
            order: 2,
            child: Headline(
              // The percent sign sits inside the accent ("48%", "%48").
              'wrapped.top_category'.tr(
                args: [em(top.category), em(percent.format(top.share))],
              ),
              accent: pair.light,
              size: 36,
              maxLines: 4,
            ),
          ),
          const SizedBox(height: 16),
          Reveal(
            order: 3,
            child: StatChip(
              'wrapped.this_year'.tr(args: [money(context, top.total, symbol)]),
              color: pair.light,
            ),
          ),
          const Spacer(),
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
    required this.percent,
  });

  final double share;
  final double size;
  final WrappedPair pair;
  final NumberFormat percent;

  @override
  Widget build(BuildContext context) {
    final target = (share * 100).round().toDouble();
    return CountTween(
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
                percent.format(v.round() / 100),
                style: displayStyle(context, pair.light, 72),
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
    const pair = WrappedPair.blue;
    final locale = context.locale.toString();
    final month = DateFormat.MMMM(
      locale,
    ).format(DateTime(stats.year, stats.peakMonth));
    return SlideFrame(
      year: stats.year,
      background: const ColoredBox(color: kWrappedBlue),
      decor: const _PeakDecor(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Reveal(
            order: 1,
            child: Headline(
              'wrapped.peak_month'.tr(args: [em(month)]),
              accent: pair.light,
              size: 42,
            ),
          ),
          const SizedBox(height: 32),
          Flexible(
            flex: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: Reveal(
                order: 2,
                child: _MonthBars(
                  totals: stats.monthTotals,
                  peak: stats.peakMonth - 1,
                  year: stats.year,
                  locale: locale,
                  pair: pair,
                  peakLabel: 'wrapped.peak_month_amount'.tr(
                    args: [
                      money(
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

class _PeakDecor extends StatelessWidget {
  const _PeakDecor();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        // Bottom corners: clear of the headline on any width.
        Positioned(
          bottom: -72,
          right: -56,
          child: Burst(
            color: kWrappedCyan,
            size: 150,
            points: 10,
            depth: 0.3,
            outline: true,
          ),
        ),
        Positioned(
          left: 0,
          bottom: 0,
          child: CheckerBlock(
            columns: 6,
            rows: 2,
            cell: 16,
            dark: kWrappedBlue,
            light: kWrappedCyan,
          ),
        ),
      ],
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
    final grow = RevealScope.of(context);
    return Column(
      children: [
        // Align keeps the pill inside the row even over January/December.
        Align(
          alignment: Alignment(-1 + 2 * (peak + 0.5) / 12, 0),
          child: StatChip(peakLabel, color: pair.light, small: true),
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
