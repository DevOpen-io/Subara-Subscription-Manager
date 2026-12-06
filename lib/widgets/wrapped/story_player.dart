import 'package:flutter/material.dart';

import 'wrapped_art.dart';

/// Marks a slide with a bright, flat background: the player draws its
/// chrome dark on it and leaves out the top scrim, which would muddy it.
abstract interface class BrightSlide {}

/// Full-screen story: tap the left third to go back, anywhere else to go
/// forward, long-press to pause. Each slide advances after [perSlide] unless
/// it is the last one or animations are disabled.
class StoryPlayer extends StatefulWidget {
  const StoryPlayer({
    super.key,
    required this.slides,
    this.perSlide = const Duration(seconds: 6),
    this.onClose,
  });

  final List<Widget> slides;
  final Duration perSlide;

  /// Defaults to popping the route.
  final VoidCallback? onClose;

  @override
  State<StoryPlayer> createState() => _StoryPlayerState();
}

class _StoryPlayerState extends State<StoryPlayer>
    with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final _progress = AnimationController(
    vsync: this,
    duration: widget.perSlide,
  )..addStatusListener(_onStatus);
  var _index = 0;
  bool? _reduceMotion;

  bool get _isLast => _index >= widget.slides.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce == _reduceMotion) return;
    _reduceMotion = reduce;
    _play();
  }

  @override
  void didUpdateWidget(StoryPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _progress.duration = widget.perSlide;
    if (_index >= widget.slides.length && widget.slides.isNotEmpty) {
      _go(widget.slides.length - 1);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    // Under reduced motion [_play] sets the value to 1 itself; that
    // completion must not advance.
    if (_reduceMotion ?? false) return;
    if (status == AnimationStatus.completed && !_isLast) _go(_index + 1);
  }

  void _play() {
    if (_reduceMotion ?? false) {
      _progress.value = 1;
    } else {
      _progress.forward(from: 0);
    }
  }

  void _go(int index) {
    if (index < 0 || index >= widget.slides.length) return;
    setState(() => _index = index);
    if (_pages.hasClients) _pages.jumpToPage(index);
    _play();
  }

  void _onTapUp(TapUpDetails details) {
    final width = context.size?.width ?? 0;
    if (details.localPosition.dx < width / 3) {
      _go(_index - 1);
    } else if (!_isLast) {
      _go(_index + 1);
    }
  }

  void _pause() => _progress.stop();

  void _resume() {
    if (!(_reduceMotion ?? false) && !_progress.isCompleted) {
      _progress.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bright =
        _index < widget.slides.length && widget.slides[_index] is BrightSlide;
    final chrome = bright ? kWrappedSurface : kWrappedInk;
    // Only positioned children: the stack fills the screen.
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: _onTapUp,
            onLongPressStart: (_) => _pause(),
            onLongPressEnd: (_) => _resume(),
            onLongPressCancel: _resume,
            child: PageView.builder(
              controller: _pages,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.slides.length,
              itemBuilder: (context, i) => widget.slides[i],
            ),
          ),
        ),
        // Keeps the light chrome legible over bright spots in the art.
        if (!bright)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            // Covers the chrome below the notch too.
            height: MediaQuery.paddingOf(context).top + 100,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x66000000), Color(0x00000000)],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _ProgressBars(
                      count: widget.slides.length,
                      index: _index,
                      progress: _progress,
                      color: chrome,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    key: const Key('wrapped-close'),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    color: chrome,
                    icon: const Icon(Icons.close_rounded),
                    onPressed:
                        widget.onClose ??
                        () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressBars extends StatelessWidget {
  const _ProgressBars({
    required this.count,
    required this.index,
    required this.progress,
    required this.color,
  });

  final int count;
  final int index;
  final Animation<double> progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) => Row(
        children: List.generate(
          count,
          (i) => Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _ProgressBar(
                color: color,
                fill: i < index
                    ? 1
                    : i == index
                    ? progress.value
                    : 0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.fill, required this.color});

  final double fill;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        height: 3,
        child: ColoredBox(
          color: color.withValues(alpha: 0.24),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: fill,
            child: ColoredBox(color: color),
          ),
        ),
      ),
    );
  }
}
