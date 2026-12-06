import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../models/wrapped.dart';
import '../src/scaffold.dart';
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

class TotalSlide extends StatelessWidget {
  const TotalSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.coral;
    final missing = stats.missingCurrencies;
    final total = stats.total;
    return SlideFrame(
      year: stats.year,
      background: const Blobs(pair: pair, seed: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 2),
          Reveal(
            order: 1,
            child: ExcludeSemantics(child: Lead('wrapped.total_lead'.tr())),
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
                style: displayStyle(context, pair.light, 96),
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
              color: pair.light,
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
    return SlideFrame(
      year: stats.year,
      background: const Blobs(pair: pair, seed: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Reveal(
            order: 1,
            child: Headline(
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
                itemBuilder: (context, i) => Reveal(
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
                  builder: (context, box) => LogoTile(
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
                  money(context, entry.total, symbol),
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
