import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../models/wrapped.dart';
import '../src/scaffold.dart';
import '../story_player.dart';
import '../wrapped_art.dart';

class IntroSlide extends StatelessWidget {
  const IntroSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.violet;
    return SlideFrame(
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
            child: Reveal(order: 0, child: _SideYear(year: stats.year)),
          ),
          const SizedBox(height: 12),
          // Bleeds off the left edge, through the slide padding.
          Transform.translate(
            offset: const Offset(-24, 0),
            child: const CheckerBlock(columns: 6, rows: 2, cell: 18),
          ),
          const SizedBox(height: 20),
          Reveal(
            order: 1,
            child: Headline(
              'wrapped.intro_title'.tr(args: [em(stats.year)]),
              accent: pair.light,
              size: 52,
            ),
          ),
          const SizedBox(height: 20),
          const Reveal(order: 2, child: _TapHint()),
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

/// Full flat coral, the number in near-black: the loudest slide.
class TotalSlide extends StatelessWidget implements BrightSlide {
  const TotalSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const ink = kWrappedSurface;
    final missing = stats.missingCurrencies;
    final total = stats.total;
    return SlideFrame(
      year: stats.year,
      background: const ColoredBox(color: kWrappedCoral),
      labelColor: ink,
      decor: const _TotalDecor(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 2),
          Reveal(
            order: 1,
            child: ExcludeSemantics(
              child: Lead('wrapped.total_lead'.tr(), color: ink),
            ),
          ),
          const SizedBox(height: 4),
          Reveal(
            order: 2,
            child: Semantics(
              label: 'wrapped.total'.plural(
                stats.subCount,
                args: [money(context, total, symbol), '${stats.subCount}'],
              ),
              excludeSemantics: true,
              child: CountUp(
                value: total,
                format: (v) => money(context, v, symbol, digitsOf: total),
                style: displayStyle(context, ink, 104),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Reveal(
            order: 3,
            // The number's label already reads the whole sentence.
            child: ExcludeSemantics(
              child: Lead(
                'wrapped.total_subs'.plural(
                  stats.subCount,
                  args: ['${stats.subCount}'],
                ),
                color: ink,
              ),
            ),
          ),
          const SizedBox(height: 28),
          Reveal(
            order: 4,
            child: StatChip(
              'wrapped.monthly_avg'.tr(
                args: [money(context, stats.monthlyAvg, symbol)],
              ),
              color: ink,
              ink: kWrappedPink,
            ),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 14),
            Reveal(
              order: 5,
              child: Note(
                'wrapped.missing_rates'.tr(
                  args: [missing.map((c) => c.code).join(', ')],
                ),
                color: ink,
              ),
            ),
          ],
          const Spacer(flex: 3),
        ],
      ),
    );
  }
}

class _TotalDecor extends StatelessWidget {
  const _TotalDecor();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(
          right: -60,
          bottom: -50,
          child: Burst(color: kWrappedPink, size: 230, points: 16),
        ),
        Positioned(
          right: 40,
          bottom: 40,
          child: Burst(
            color: kWrappedSurface,
            size: 70,
            points: 8,
            depth: 0.4,
            outline: true,
          ),
        ),
        Positioned(
          left: 22,
          bottom: 30,
          child: Squiggle(
            color: kWrappedSurface,
            size: Size(110, 30),
            stroke: 4,
          ),
        ),
      ],
    );
  }
}

/// Like Spotify's "Top Artists": the five biggest spends, ranked, each on a
/// dark track filled in proportion to the leader. Flat lime, violet bars.
class TopSubsSlide extends StatelessWidget implements BrightSlide {
  const TopSubsSlide({super.key, required this.stats, required this.symbol});

  static const _max = 5;

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final ranked = stats.subTotals.take(_max).toList();
    final top = ranked.first.total;
    return SlideFrame(
      year: stats.year,
      background: const ColoredBox(color: kWrappedLime),
      labelColor: kWrappedSurface,
      decor: const _TopSubsDecor(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Reveal(
            order: 1,
            child: Headline(
              'wrapped.top_subs_title'.tr(),
              accent: kWrappedViolet,
              color: kWrappedSurface,
              size: 44,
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
                itemBuilder: (context, i) => Reveal(
                  order: 2 + i,
                  child: _RankRow(
                    rank: i + 1,
                    entry: ranked[i],
                    fraction: top <= 0 ? 0 : ranked[i].total / top,
                    symbol: symbol,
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

class _TopSubsDecor extends StatelessWidget {
  const _TopSubsDecor();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(
          top: 92,
          right: -34,
          child: Burst(color: kWrappedViolet, size: 120),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: CheckerBlock(columns: 5, rows: 2, cell: 16),
        ),
      ],
    );
  }
}

/// A row on a full-width dark track; the violet fill inside shows the
/// spend against the leader, and the text always sits on the track.
class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.entry,
    required this.fraction,
    required this.symbol,
  });

  final int rank;
  final WrappedSubTotal entry;
  final double fraction;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: kWrappedSurface),
          child: Stack(
            children: [
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fraction.clamp(0.0, 1.0),
                  // Ink text keeps >= 4.5:1 on either fill (the leader's is
                  // the brightest).
                  child: ColoredBox(
                    color: kWrappedViolet.withValues(
                      alpha: rank == 1 ? 0.85 : 0.6,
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
                          style: const TextStyle(
                            color: kWrappedLime,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, box) => LogoTile(
                        sub: entry.sub,
                        size: math.min(40, box.maxHeight - 12),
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
                      money(context, entry.total, symbol),
                      style: const TextStyle(
                        color: kWrappedInk,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 14),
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
