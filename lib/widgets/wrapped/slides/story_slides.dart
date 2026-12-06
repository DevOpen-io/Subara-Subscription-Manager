import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../models/sub_slice.dart';
import '../../../models/wrapped.dart';
import '../../brand_logo.dart';
import '../src/scaffold.dart';
import '../story_player.dart';
import '../wrapped_art.dart';

class NewSubsSlide extends StatelessWidget {
  const NewSubsSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    const pair = WrappedPair.violet;
    final count = stats.newSubs.length;
    return SlideFrame(
      year: stats.year,
      background: const Blobs(pair: pair, seed: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Reveal(
            order: 1,
            child: Headline(
              'wrapped.new_subs'.plural(count, args: [em(count)]),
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
              child: Reveal(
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
    return SlideFrame(
      year: stats.year,
      background: const Blobs(pair: pair, seed: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Reveal(
            order: 1,
            child: Headline(
              'wrapped.price_hikes'.plural(count, args: [em(count)]),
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
                itemBuilder: (context, i) => Reveal(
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
              LogoTile(sub: sub, size: 38),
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
                            money(context, hike.from, symbol, exact: true),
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
                            money(context, hike.to, symbol, exact: true),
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
    return SlideFrame(
      year: stats.year,
      background: const Blobs(pair: pair, seed: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 2),
          Reveal(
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
          Reveal(
            order: 2,
            // With savings, the amount's label reads the whole sentence.
            child: ExcludeSemantics(
              excluding: saved > 0,
              child: Headline(
                'wrapped.cut_only'.tr(args: [em(cut)]),
                accent: pair.light,
                size: 36,
              ),
            ),
          ),
          if (saved > 0) ...[
            const SizedBox(height: 24),
            Reveal(
              order: 3,
              child: ExcludeSemantics(child: Lead('wrapped.saved_label'.tr())),
            ),
            Reveal(
              order: 4,
              child: Semantics(
                label: 'wrapped.cut_saved'.tr(
                  args: [cut, money(context, saved, symbol)],
                ),
                excludeSemantics: true,
                child: CountUp(
                  value: saved,
                  format: (v) => money(context, v, symbol, digitsOf: saved),
                  style: displayStyle(context, pair.light, 88),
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
        child: LogoTile(sub: sub, size: 76),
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

class PersonaSlide extends StatelessWidget implements BrightSlide {
  const PersonaSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final key = 'wrapped.persona.${stats.persona.name}';
    final size = MediaQuery.sizeOf(context);
    final burst = math.min(size.width * 0.46, size.height * 0.24);
    return SlideFrame(
      year: stats.year,
      background: const ColoredBox(color: kWrappedCoral),
      labelColor: kWrappedSurface,
      decor: const _PersonaDecor(),
      child: Column(
        children: [
          const Spacer(flex: 2),
          Reveal(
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
          Reveal(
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
          Reveal(
            order: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$key.title'.tr(),
                maxLines: 1,
                style: displayStyle(context, kWrappedSurface, 64),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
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
