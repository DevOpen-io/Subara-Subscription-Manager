import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../models/sub_slice.dart';
import '../../brand_logo.dart';
import '../wrapped_art.dart';

// Wraps a translation argument so [Headline] can paint it in the accent.
String em(Object value) => '\u{E000}$value\u{E001}';
final _emPattern = RegExp('\u{E000}(.*?)\u{E001}', unicode: true);

/// Totals of 100 or more drop the cents; [exact] keeps them (prices).
/// [digitsOf] picks the precision from another value, so a count-up keeps
/// one format all the way to its target.
String money(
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

/// Display sizes are designed at 390pt wide; narrow phones get smaller type.
double _scaled(BuildContext context, double size) =>
    size * (MediaQuery.sizeOf(context).width / 390).clamp(0.78, 1.0);

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

TextStyle displayStyle(BuildContext context, Color color, double size) {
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

class Blobs extends StatelessWidget {
  const Blobs({
    super.key,
    required this.pair,
    required this.seed,
    this.still = false,
  });

  final WrappedPair pair;
  final int seed;

  /// Ignores the ambient drift (behind content that must not repaint).
  final bool still;

  @override
  Widget build(BuildContext context) {
    final ambient = WrappedAmbient.maybeOf(context);
    return LiquidBlobs(
      pair: pair,
      seed: seed,
      animation: still || _reduceMotion(context) ? null : ambient,
    );
  }
}

/// Shared slide scaffold: background art, the app/year label on top and the
/// slide's [child] below, revealed in a short stagger (instant when
/// animations are disabled).
class SlideFrame extends StatefulWidget {
  const SlideFrame({
    super.key,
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
  State<SlideFrame> createState() => _SlideFrameState();
}

class _SlideFrameState extends State<SlideFrame>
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
    return RevealScope(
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
                      Reveal(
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
        SubaraMark(size: 20, ring: color),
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

class RevealScope extends InheritedWidget {
  const RevealScope({super.key, required this.animation, required super.child});

  final Animation<double> animation;

  /// Outside a slide (e.g. the share card) everything is fully shown.
  static Animation<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RevealScope>()?.animation ??
      kAlwaysCompleteAnimation;

  @override
  bool updateShouldNotify(RevealScope old) => animation != old.animation;
}

Interval _stagger(int order, Curve curve) {
  final start = math.min(order * 0.08, 0.6);
  return Interval(start, start + 0.4, curve: curve);
}

/// Slides up and fades in at its [order] in the slide's stagger; [pop]
/// scales up instead.
class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.order,
    required this.child,
    this.pop = false,
  });

  final int order;
  final bool pop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (pop) return Pop(order: order, child: child);
    final t = RevealScope.of(
      context,
    ).drive(CurveTween(curve: _stagger(order, Curves.easeOutQuart)));
    return FadeTransition(
      opacity: t,
      child: _Lift(progress: t, child: child),
    );
  }
}

/// Raises [child] into place by a fixed distance. [SlideTransition] moves by
/// a fraction of the child's own height, which would send a tall list much
/// further than a one-line label.
class _Lift extends AnimatedWidget {
  const _Lift({required Animation<double> progress, required this.child})
    : super(listenable: progress);

  static const _distance = 28.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    // Always a Transform: swapping it out at the end would remount the
    // child and restart its count-up.
    return Transform.translate(
      offset: Offset(0, _distance * (1 - t)),
      child: child,
    );
  }
}

class Pop extends StatelessWidget {
  const Pop({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = RevealScope.of(context);
    return FadeTransition(
      opacity: animation.drive(
        CurveTween(curve: _stagger(order, Curves.easeOut)),
      ),
      child: ScaleTransition(
        scale: animation
            .drive(CurveTween(curve: _stagger(order, Curves.easeOutBack)))
            .drive(Tween(begin: 0.6, end: 1)),
        child: child,
      ),
    );
  }
}

/// Animates from 0 to [value] once, on first build (900ms, easeOutCubic);
/// jumps straight to [value] when animations are disabled.
class CountTween extends StatelessWidget {
  const CountTween({super.key, required this.value, required this.builder});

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
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    required this.format,
    required this.style,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return CountTween(
      value: value,
      builder: (context, v) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(format(v), maxLines: 1, style: style),
      ),
    );
  }
}

/// A sentence with the [em]-marked values painted in [accent].
class Headline extends StatelessWidget {
  const Headline(
    this.text, {
    super.key,
    required this.accent,
    this.size = 40,
    this.center = false,
    this.maxLines,
    this.color = kWrappedInk,
  });

  final String text;
  final Color accent;

  /// The text outside the accented values.
  final Color color;
  final double size;
  final bool center;

  /// For sentences around user-entered names, which can be any length.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final size = _scaled(context, this.size);
    final base = TextStyle(
      color: color,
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
class Lead extends StatelessWidget {
  const Lead(this.text, {super.key, this.color = kWrappedInk});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: _scaled(context, 24),
        height: 1.15,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
    );
  }
}

class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.color = kWrappedInk});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 13,
        height: 1.35,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// A solid pill, dark text unless [ink] says otherwise.
class StatChip extends StatelessWidget {
  const StatChip(
    this.text, {
    super.key,
    required this.color,
    this.small = false,
    this.ink = kWrappedSurface,
  });

  final String text;
  final Color color;
  final bool small;
  final Color ink;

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
            color: ink,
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
class LogoTile extends StatelessWidget {
  const LogoTile({super.key, required this.sub, required this.size});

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
