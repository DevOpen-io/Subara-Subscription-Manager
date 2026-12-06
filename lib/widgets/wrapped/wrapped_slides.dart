import 'dart:io';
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
import 'story_player.dart';

part 'share_card.dart';

/// Near-black, tinted warm toward the coral accent.
const kWrappedSurface = Color(0xFF141112);
const kWrappedMuted = Color(0xFFA59D9A);
const _track = Color(0xFF2E2829);

/// The slides in story order. Slides with nothing to say are left out.
List<Widget> wrappedSlides(WrappedStats s, String symbol) => [
  IntroSlide(stats: s, symbol: symbol),
  TotalSlide(stats: s, symbol: symbol),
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
String _money(
  BuildContext context,
  double value,
  String symbol, {
  bool exact = false,
}) {
  final digits = !exact && value.abs() >= 100 ? 0 : 2;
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

class IntroSlide extends StatelessWidget {
  const IntroSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    return _SlideLayout(
      year: stats.year,
      headline: _Headline(
        'wrapped.intro_title'.tr(args: [_em(stats.year)]),
        accent: kCoralAccent,
        size: 54,
      ),
      detail: _Detail('wrapped.tap_hint'.tr()),
    );
  }
}

class TotalSlide extends StatelessWidget {
  const TotalSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final missing = stats.missingCurrencies;
    return _SlideLayout(
      year: stats.year,
      headline: _Headline(
        'wrapped.total'.plural(
          stats.subCount,
          args: [
            _em(_money(context, stats.total, symbol)),
            _em(stats.subCount),
          ],
        ),
        accent: Theme.of(context).colorScheme.primary,
      ),
      detail: _Detail(
        [
          'wrapped.monthly_avg'.tr(
            args: [_money(context, stats.monthlyAvg, symbol)],
          ),
          if (missing.isNotEmpty)
            'wrapped.missing_rates'.tr(
              args: [missing.map((c) => c.code).join(', ')],
            ),
        ].join('\n'),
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
    final sub = stats.topSub.sub;
    final color = Color(sub.color);
    return _SlideLayout(
      year: stats.year,
      lead: _LogoTile(sub: sub, size: 88),
      headline: _Headline(
        'wrapped.top_sub'.tr(args: [_em(sub.name)]),
        accent: _legibleOnDark(color, Theme.of(context).colorScheme.primary),
      ),
      detail: _Detail(
        'wrapped.this_year'.tr(
          args: [_money(context, stats.topSub.total, symbol)],
        ),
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
    final top = stats.categories.first;
    final accent = Theme.of(context).colorScheme.tertiary;
    return _SlideLayout(
      year: stats.year,
      headline: _Headline(
        'wrapped.top_category'.tr(
          args: [_em(top.category), _em((top.share * 100).round())],
        ),
        accent: accent,
      ),
      visual: _ShareBar(share: top.share, color: accent),
      detail: _Detail(
        'wrapped.this_year'.tr(args: [_money(context, top.total, symbol)]),
      ),
    );
  }
}

class PeakMonthSlide extends StatelessWidget {
  const PeakMonthSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale.toString();
    final month = DateFormat.MMMM(
      locale,
    ).format(DateTime(stats.year, stats.peakMonth));
    final accent = Theme.of(context).colorScheme.secondary;
    return _SlideLayout(
      year: stats.year,
      headline: _Headline(
        'wrapped.peak_month'.tr(args: [_em(month)]),
        accent: accent,
      ),
      visual: _MonthBars(
        totals: stats.monthTotals,
        peak: stats.peakMonth - 1,
        year: stats.year,
        locale: locale,
        accent: accent,
      ),
      detail: _Detail(
        'wrapped.peak_month_amount'.tr(
          args: [
            _money(context, stats.monthTotals[stats.peakMonth - 1], symbol),
          ],
        ),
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
    final count = stats.newSubs.length;
    return _SlideLayout(
      year: stats.year,
      headline: _Headline(
        'wrapped.new_subs'.plural(count, args: [_em(count)]),
        accent: Theme.of(context).colorScheme.primary,
      ),
      visual: _LogoStrip(subs: stats.newSubs),
    );
  }
}

class PriceHikesSlide extends StatelessWidget {
  const PriceHikesSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final count = stats.priceHikes.length;
    return _SlideLayout(
      year: stats.year,
      headline: _Headline(
        'wrapped.price_hikes'.plural(count, args: [_em(count)]),
        accent: kCoralAccent,
      ),
      visual: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: _HikeRow.height * count.clamp(1, 4),
        ),
        child: ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: count,
          itemBuilder: (context, i) =>
              _HikeRow(hike: stats.priceHikes[i], symbol: symbol),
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
    final cut = _em('wrapped.cut_count'.plural(stats.cancelled.length));
    return _SlideLayout(
      year: stats.year,
      headline: _Headline(
        stats.savedTotal > 0
            ? 'wrapped.cut_saved'.tr(
                args: [cut, _em(_money(context, stats.savedTotal, symbol))],
              )
            : 'wrapped.cut_only'.tr(args: [cut]),
        accent: Theme.of(context).colorScheme.tertiary,
      ),
      visual: _LogoStrip(subs: stats.cancelled),
    );
  }
}

class PersonaSlide extends StatelessWidget {
  const PersonaSlide({super.key, required this.stats, required this.symbol});

  final WrappedStats stats;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final key = 'wrapped.persona.${stats.persona.name}';
    return _SlideLayout(
      year: stats.year,
      lead: _PersonaBadge(
        icon: switch (stats.persona) {
          WrappedPersona.minimalist => Icons.spa_outlined,
          WrappedPersona.collector => Icons.auto_awesome_motion_outlined,
          WrappedPersona.streamer => Icons.play_circle_outline_rounded,
          WrappedPersona.gamer => Icons.sports_esports_outlined,
          WrappedPersona.worker => Icons.work_outline_rounded,
          WrappedPersona.balanced => Icons.balance_rounded,
        },
      ),
      headline: _PersonaTitle(
        label: 'wrapped.persona_label'.tr(),
        title: '$key.title'.tr(),
      ),
      detail: _Detail('$key.tagline'.tr(), large: true),
    );
  }
}

/// Shared slide scaffold: brand mark on top, content in the lower half,
/// revealed in a short stagger (instant when animations are disabled).
class _SlideLayout extends StatefulWidget {
  const _SlideLayout({
    required this.year,
    required this.headline,
    this.lead,
    this.visual,
    this.detail,
  });

  final int year;
  final Widget? lead;
  final Widget headline;
  final Widget? visual;
  final Widget? detail;

  @override
  State<_SlideLayout> createState() => _SlideLayoutState();
}

class _SlideLayoutState extends State<_SlideLayout>
    with SingleTickerProviderStateMixin {
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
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
    final lead = widget.lead;
    final visual = widget.visual;
    final detail = widget.detail;
    return ColoredBox(
      color: kWrappedSurface,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 64, 28, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Reveal(
                  animation: _reveal,
                  order: 0,
                  child: _Detail(
                    '${'settings.app_name'.tr()} · ${widget.year}',
                    color: kWrappedMuted,
                  ),
                ),
                const Spacer(flex: 3),
                if (lead != null) ...[
                  _Reveal(animation: _reveal, order: 1, child: lead),
                  const SizedBox(height: 28),
                ],
                _Reveal(animation: _reveal, order: 1, child: widget.headline),
                if (visual != null) ...[
                  const SizedBox(height: 32),
                  Flexible(
                    flex: 4,
                    child: _Reveal(animation: _reveal, order: 2, child: visual),
                  ),
                ],
                if (detail != null) ...[
                  const SizedBox(height: 20),
                  _Reveal(animation: _reveal, order: 3, child: detail),
                ],
                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.animation,
    required this.order,
    required this.child,
  });

  final Animation<double> animation;
  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = order * 0.12;
    final interval = Interval(start, start + 0.6, curve: Curves.easeOutQuart);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = interval.transform(animation.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - t)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// A sentence with the [_em]-marked values painted in [accent].
class _Headline extends StatelessWidget {
  const _Headline(this.text, {required this.accent, this.size = 40});

  final String text;
  final Color accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Designed at 390pt wide; shrink on narrow phones so it stays in frame.
    final scale = (MediaQuery.sizeOf(context).width / 390).clamp(0.8, 1.0);
    final size = this.size * scale;
    final base = TextStyle(
      color: kWrappedInk,
      fontSize: size,
      height: 1.12,
      fontWeight: FontWeight.w600,
      letterSpacing: -size * 0.02,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final emphasis = TextStyle(color: accent, fontWeight: FontWeight.w800);
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in _emPattern.allMatches(text)) {
      spans
        ..add(TextSpan(text: text.substring(at, m.start)))
        ..add(TextSpan(text: m.group(1), style: emphasis));
      at = m.end;
    }
    spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(TextSpan(style: base, children: spans));
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.text, {this.color = kWrappedInk, this.large = false});

  final String text;
  final Color color;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: large ? 22 : 15,
        height: large ? 1.3 : 1.45,
        fontWeight: FontWeight.w500,
        letterSpacing: large ? -0.2 : 0.1,
      ),
    );
  }
}

class _ShareBar extends StatelessWidget {
  const _ShareBar({required this.share, required this.color});

  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: double.infinity,
        height: 16,
        child: ColoredBox(
          color: _track,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: share.clamp(0.0, 1.0),
            child: ColoredBox(color: color),
          ),
        ),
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
    required this.accent,
  });

  final List<double> totals;
  final int peak;
  final int year;
  final String locale;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final max = totals.fold<double>(0, (a, b) => b > a ? b : a);
    final initial = DateFormat('MMMMM', locale);
    return SizedBox(
      height: 168,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(
          12,
          (i) => Expanded(
            child: _MonthBar(
              fraction: max <= 0 ? 0 : totals[i] / max,
              label: initial.format(DateTime(year, i + 1)),
              color: i == peak ? accent : _track,
              labelColor: i == peak ? accent : kWrappedMuted,
            ),
          ),
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 3),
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
                    borderRadius: BorderRadius.circular(4),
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
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoStrip extends StatelessWidget {
  const _LogoStrip({required this.subs});

  final List<SubSlice> subs;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: subs.length,
        separatorBuilder: (context, i) => const SizedBox(width: 12),
        itemBuilder: (context, i) => _LogoTile(sub: subs[i], size: 60),
      ),
    );
  }
}

class _HikeRow extends StatelessWidget {
  const _HikeRow({required this.hike, required this.symbol});

  static const height = 56.0;

  final WrappedPriceHike hike;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final sub = hike.sub;
    const name = TextStyle(
      color: kWrappedInk,
      fontSize: 17,
      fontWeight: FontWeight.w600,
    );
    return SizedBox(
      height: height,
      child: Row(
        children: [
          _LogoTile(sub: sub, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              sub.name,
              style: name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(
                    color: kWrappedMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  children: [
                    TextSpan(
                      text: _money(context, hike.from, symbol, exact: true),
                    ),
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: kWrappedMuted,
                        ),
                      ),
                    ),
                    TextSpan(
                      text: _money(context, hike.to, symbol, exact: true),
                      style: const TextStyle(
                        color: kCoralAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonaBadge extends StatelessWidget {
  const _PersonaBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: kCoralAccent.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Icon(icon, size: 44, color: kCoralAccent),
      ),
    );
  }
}

class _PersonaTitle extends StatelessWidget {
  const _PersonaTitle({required this.label, required this.title});

  final String label;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: kWrappedMuted,
            fontSize: 17,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            maxLines: 1,
            style: const TextStyle(
              color: kCoralAccent,
              fontSize: 54,
              height: 1.05,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.4,
            ),
          ),
        ),
      ],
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
    final inset = size * 0.1;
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
