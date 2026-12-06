import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Near-black, tinted warm toward the coral accent.
const kWrappedSurface = Color(0xFF141112);
const kWrappedMuted = Color(0xFFA59D9A);

/// Off-white used for the player chrome and slide text.
const kWrappedInk = Color(0xFFF5F0EE);

const kWrappedCoral = Color(0xFFFF5A4E);
const kWrappedPink = Color(0xFFFFB3C7);
const kWrappedViolet = Color(0xFF6E4BFF);
const kWrappedLime = Color(0xFFC6F432);
const kWrappedBlue = Color(0xFF1E2A78);
const kWrappedCyan = Color(0xFF5CE1E6);
const kWrappedMagenta = Color(0xFFE0218A);
const kWrappedYellow = Color(0xFFFFD23F);

/// One of Wrapped's duotone colour pairs. [deep] is saturated (backgrounds,
/// blobs); [light] is bright enough for text on [kWrappedSurface].
class WrappedPair {
  const WrappedPair(this.deep, this.light);

  final Color deep;
  final Color light;

  static const coral = WrappedPair(kWrappedCoral, kWrappedPink);
  static const violet = WrappedPair(kWrappedViolet, kWrappedLime);
  static const blue = WrappedPair(kWrappedBlue, kWrappedCyan);
  static const magenta = WrappedPair(kWrappedMagenta, kWrappedYellow);
}

/// Drives the slides' ambient drift (0..1, looping). Absent, or a
/// [kAlwaysDismissedAnimation], means a still frame.
class WrappedAmbient extends InheritedWidget {
  const WrappedAmbient({
    super.key,
    required this.animation,
    required super.child,
  });

  final Animation<double> animation;

  static Animation<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WrappedAmbient>()?.animation;

  @override
  bool updateShouldNotify(WrappedAmbient oldWidget) =>
      animation != oldWidget.animation;
}

/// Large soft colour blobs over [kWrappedSurface]. Without [animation] the
/// frame at [phase] is painted once (the share card relies on that).
class LiquidBlobs extends StatelessWidget {
  const LiquidBlobs({
    super.key,
    required this.pair,
    this.animation,
    this.phase = 0,
    this.psychedelic = false,
    this.seed = 0,
  });

  final WrappedPair pair;
  final Animation<double>? animation;
  final double phase;

  /// Ringed, full-strength blobs for art areas with no text on them.
  final bool psychedelic;

  /// Varies blob placement between slides.
  final int seed;

  @override
  Widget build(BuildContext context) {
    final animation = this.animation;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _BlobsPainter(
          pair: pair,
          animation: animation,
          phase: phase,
          psychedelic: psychedelic,
          seed: seed,
        ),
      ),
    );
  }
}

/// [LiquidBlobs] at a fixed [phase], painted once into an image at
/// [pixelRatio] and then only drawn. Impeller has no raster cache, so the
/// blurred psychedelic art would otherwise be re-rasterized on every frame
/// the screen produces.
class FrozenLiquidBlobs extends StatefulWidget {
  const FrozenLiquidBlobs({
    super.key,
    required this.pair,
    this.phase = 0,
    this.psychedelic = false,
    this.seed = 0,
    this.pixelRatio = 3,
  });

  final WrappedPair pair;
  final double phase;
  final bool psychedelic;
  final int seed;

  /// Resolution of the image; match the highest scale it is captured at.
  final double pixelRatio;

  @override
  State<FrozenLiquidBlobs> createState() => _FrozenLiquidBlobsState();
}

class _FrozenLiquidBlobsState extends State<FrozenLiquidBlobs> {
  ui.Image? _image;
  Size? _size;

  ui.Image _render(Size size) {
    final ratio = widget.pixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);
    _BlobsPainter(
      pair: widget.pair,
      animation: null,
      phase: widget.phase,
      psychedelic: widget.psychedelic,
      seed: widget.seed,
    ).paint(canvas, size);
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(
        (size.width * ratio).ceil(),
        (size.height * ratio).ceil(),
      );
    } finally {
      picture.dispose();
    }
  }

  @override
  void didUpdateWidget(FrozenLiquidBlobs old) {
    super.didUpdateWidget(old);
    if (old.pair != widget.pair ||
        old.phase != widget.phase ||
        old.psychedelic != widget.psychedelic ||
        old.seed != widget.seed ||
        old.pixelRatio != widget.pixelRatio) {
      _size = null;
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        if (size.isEmpty || !size.isFinite) return const SizedBox.shrink();
        if (size != _size) {
          _image?.dispose();
          _image = _render(size);
          _size = size;
        }
        return RawImage(
          image: _image,
          width: size.width,
          height: size.height,
          fit: BoxFit.fill,
        );
      },
    );
  }
}

class _BlobsPainter extends CustomPainter {
  _BlobsPainter({
    required this.pair,
    required this.animation,
    required this.phase,
    required this.psychedelic,
    required this.seed,
  }) : super(repaint: animation);

  final WrappedPair pair;
  final Animation<double>? animation;
  final double phase;
  final bool psychedelic;
  final int seed;

  // Anchors (fractions of the box) and radii (fractions of the longer side).
  // The text column sits left/centre, so soft blobs hug the edges.
  static const _anchors = [
    Offset(1.05, 0.12),
    Offset(-0.1, 0.92),
    Offset(1, 0.78),
    Offset(0.2, -0.08),
  ];
  static const _radii = [0.42, 0.46, 0.34, 0.3];

  @override
  void paint(Canvas canvas, Size size) {
    // Blobs reach past the box; keep them in it (the share card's art sits
    // right above its text panel).
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = kWrappedSurface);
    final t = ((animation?.value ?? 0) + phase) * 2 * math.pi;
    if (psychedelic) {
      _paintLiquid(canvas, size, t);
    } else {
      _paintSoft(canvas, size, t);
    }
  }

  void _paintSoft(Canvas canvas, Size size, double t) {
    final side = math.max(size.width, size.height);
    for (var i = 0; i < _anchors.length; i++) {
      final k = (i + seed) % _anchors.length;
      final anchor = _anchors[k];
      // Integer frequencies, so the loop is seamless.
      final drift = Offset(
        math.sin(t * (1 + i % 2) + i * 1.7) * 0.07,
        math.cos(t + i * 2.3) * 0.06,
      );
      final c = Offset(
        (anchor.dx + drift.dx) * size.width,
        (anchor.dy + drift.dy) * size.height,
      );
      final r = side * _radii[k];
      final color = i.isEven ? pair.deep : pair.light;
      // Capped so light text stays >= 4.5:1 even where a blob drifts under
      // it (bright colours get the lower cap).
      final peak = i.isEven ? 0.55 : 0.32;
      final shader = RadialGradient(
        colors: [
          color.withValues(alpha: peak),
          color.withValues(alpha: peak * 0.4),
          color.withValues(alpha: 0),
        ],
        stops: const [0, 0.5, 1],
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = shader.createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
  }

  /// Wobbly concentric contour bands, softened: the liquid, psychedelic art
  /// of Spotify's summary cards.
  void _paintLiquid(Canvas canvas, Size size, double t) {
    final rect = Offset.zero & size;
    final side = math.max(size.width, size.height);
    final bands = [
      pair.deep,
      pair.light,
      kWrappedSurface,
      Color.lerp(pair.deep, pair.light, 0.5)!,
      pair.light,
      pair.deep,
    ];
    const centers = [Offset(0.12, 0.2), Offset(0.92, 0.35), Offset(0.45, 1.1)];
    const steps = 10;
    canvas.saveLayer(
      rect,
      Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: 2.5,
          sigmaY: 2.5,
          tileMode: TileMode.clamp,
        ),
    );
    for (var i = 0; i < centers.length; i++) {
      final k = (i + seed) % centers.length;
      final c = Offset(centers[k].dx * size.width, centers[k].dy * size.height);
      final maxR = side * (0.55 - i * 0.08);
      for (var j = 0; j < steps; j++) {
        final r = maxR * (1 - j / steps);
        final path = Path();
        const points = 90;
        for (var p = 0; p <= points; p++) {
          final a = p / points * 2 * math.pi;
          // The phase shifts ring by ring, so the bands swirl.
          final wobble =
              1 +
              0.16 * math.sin(3 * a + t + i * 2.1 + j * 0.45) +
              0.07 * math.sin(5 * a - t * 2 - j * 0.6);
          final o = c + Offset(math.cos(a), math.sin(a)) * r * wobble;
          if (p == 0) {
            path.moveTo(o.dx, o.dy);
          } else {
            path.lineTo(o.dx, o.dy);
          }
        }
        canvas.drawPath(
          path..close(),
          Paint()..color = bands[(j + i * 2) % bands.length],
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BlobsPainter old) =>
      old.pair != pair ||
      old.phase != phase ||
      old.psychedelic != psychedelic ||
      old.seed != seed ||
      old.animation != animation;
}

/// A strip of black/white squares (poster motif).
class CheckerBlock extends StatelessWidget {
  const CheckerBlock({
    super.key,
    required this.columns,
    required this.rows,
    this.cell = 14,
    this.dark = kWrappedSurface,
    this.light = kWrappedInk,
  });

  final int columns;
  final int rows;
  final double cell;
  final Color dark;
  final Color light;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(columns * cell, rows * cell),
      painter: _CheckerPainter(rows, columns, dark, light),
    );
  }
}

class _CheckerPainter extends CustomPainter {
  _CheckerPainter(this.rows, this.columns, this.dark, this.light);

  final int rows;
  final int columns;
  final Color dark;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / columns;
    final h = size.height / rows;
    final a = Paint()..color = dark;
    final b = Paint()..color = light;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < columns; x++) {
        canvas.drawRect(
          Rect.fromLTWH(x * w, y * h, w + 0.5, h + 0.5),
          (x + y).isEven ? a : b,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter old) =>
      old.rows != rows ||
      old.columns != columns ||
      old.dark != dark ||
      old.light != light;
}

/// A loose, hand-drawn-looking wavy line.
class Squiggle extends StatelessWidget {
  const Squiggle({
    super.key,
    required this.color,
    this.size = const Size(160, 48),
    this.stroke = 3,
    this.waves = 4,
  });

  final Color color;
  final Size size;
  final double stroke;
  final int waves;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _SquigglePainter(color, stroke, waves));
}

class _SquigglePainter extends CustomPainter {
  _SquigglePainter(this.color, this.stroke, this.waves);

  final Color color;
  final double stroke;
  final int waves;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, size.height / 2);
    const steps = 80;
    for (var i = 1; i <= steps; i++) {
      final f = i / steps;
      // Uneven amplitude and a slight lean read as hand drawn.
      final amp = size.height / 2 * (0.55 + 0.45 * math.sin(f * math.pi * 1.3));
      final y =
          size.height / 2 +
          math.sin(f * waves * 2 * math.pi) * amp -
          (f - 0.5) * size.height * 0.2;
      path.lineTo(f * size.width, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SquigglePainter old) =>
      old.color != color || old.stroke != stroke || old.waves != waves;
}

/// A rounded spiky star. [outline] draws only its edge.
class Burst extends StatelessWidget {
  const Burst({
    super.key,
    required this.color,
    required this.size,
    this.points = 12,
    this.depth = 0.22,
    this.outline = false,
    this.child,
  });

  final Color color;
  final double size;
  final int points;

  /// How deep the notches cut, as a fraction of the radius.
  final double depth;
  final bool outline;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BurstPainter(color, points, depth, outline),
    child: SizedBox.square(
      dimension: size,
      child: Center(child: child),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.color, this.points, this.depth, this.outline);

  final Color color;
  final int points;
  final double depth;
  final bool outline;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * (1 - depth);
    final n = points * 2;
    Offset at(int i) {
      final a = -math.pi / 2 + i * math.pi / points;
      final r = i.isEven ? outer : inner;
      return c + Offset(math.cos(a), math.sin(a)) * r;
    }

    // Quadratic curves through the midpoints round every tip and notch.
    final path = Path();
    final start = Offset.lerp(at(0), at(1), 0.5)!;
    path.moveTo(start.dx, start.dy);
    for (var i = 1; i <= n; i++) {
      final p = at(i % n);
      final next = Offset.lerp(p, at((i + 1) % n), 0.5)!;
      path.quadraticBezierTo(p.dx, p.dy, next.dx, next.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = outline ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.color != color ||
      old.points != points ||
      old.depth != depth ||
      old.outline != outline;
}

/// The Subara app icon: the cat on violet, in an app-icon rounded square.
/// [ring] draws a thin outline, for flat slides close to the icon's colour.
class SubaraMark extends StatelessWidget {
  const SubaraMark({super.key, this.size = 28, this.ring});

  static const image = AssetImage('assets/wrapped_logo.png');

  final double size;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.22);
    final ring = this.ring;
    return ExcludeSemantics(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: ring == null ? null : Border.all(color: ring, width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Image(
            image: image,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            // filterQuality: medium is Image's default.
          ),
        ),
      ),
    );
  }
}
