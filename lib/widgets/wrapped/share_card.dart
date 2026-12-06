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
import 'src/scaffold.dart';
import 'wrapped_art.dart';

/// Hairlines and empty tracks on the dark surface.
const _track = Color(0xFF2E2829);

const kAppStoreUrl = 'https://apps.apple.com/app/id6777425387';
const kPlayStoreUrl =
    'https://play.google.com/store/apps/details?id=io.devopen.subzilla';

/// Caption with both store links, so a receiver on either platform can
/// install.
String wrappedShareText() =>
    'wrapped.share_text'.tr(args: [kAppStoreUrl, kPlayStoreUrl]);

/// Writes [png] to a temp file and opens the share sheet. [origin] is the
/// global rect the iPad share popover points at; without it iPad throws.
Future<void> shareWrappedPng(
  Uint8List png,
  int year, {
  required Rect origin,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/subara-wrapped-$year.png');
  await file.writeAsBytes(png, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'image/png')],
      text: wrappedShareText(),
      sharePositionOrigin: origin,
    ),
  );
}

/// Last slide: a preview of the 9:16 card, an amounts toggle and Share.
class ShareSlide extends HookWidget {
  const ShareSlide({
    super.key,
    required this.stats,
    required this.symbol,
    this.onShare,
  });

  final WrappedStats stats;
  final String symbol;

  /// Receives the rendered PNG and the Share button's global rect (the
  /// iPad popover anchor). Defaults to [shareWrappedPng].
  final Future<void> Function(Uint8List png, Rect origin)? onShare;

  @override
  Widget build(BuildContext context) {
    final showAmounts = useState(false);
    final busy = useState(false);
    final cardKey = useMemoized(GlobalKey.new);
    // Decode the logo now, so the card is never captured without it.
    // Post-frame: hooks can't read inherited widgets while initializing.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) precacheImage(SubaraMark.image, context);
      });
      return null;
    }, const []);

    Future<void> share(BuildContext buttonContext) async {
      final messenger = ScaffoldMessenger.maybeOf(context);
      busy.value = true;
      try {
        final button = buttonContext.findRenderObject()! as RenderBox;
        final origin = button.localToGlobal(Offset.zero) & button.size;
        // Already cached by the effect above; waits only if a tap beats it.
        await precacheImage(SubaraMark.image, context);
        final boundary =
            cardKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 3);
        final ByteData? data;
        try {
          data = await image.toByteData(format: ui.ImageByteFormat.png);
        } finally {
          image.dispose();
        }
        final png = data!.buffer.asUint8List();
        await (onShare ??
            (png, origin) =>
                shareWrappedPng(png, stats.year, origin: origin))(png, origin);
      } catch (_) {
        messenger?.showSnackBar(
          SnackBar(content: Text('wrapped.share_failed'.tr())),
        );
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    return Stack(
      children: [
        // Still: an animated background would repaint the card preview
        // above it on every frame.
        const Positioned.fill(
          child: Blobs(pair: WrappedPair.coral, seed: 2, still: true),
        ),
        Positioned.fill(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: SafeArea(
              child: Padding(
                // Top inset clears the progress bars and close button.
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 16),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            border: Border.all(color: _track),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: FittedBox(
                              child: RepaintBoundary(
                                key: cardKey,
                                child: ShareCard(
                                  stats: stats,
                                  symbol: symbol,
                                  showAmounts: showAmounts.value,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _AmountsToggle(
                      value: showAmounts.value,
                      onChanged: (v) => showAmounts.value = v,
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      // Builder: the share popover anchors to the button
                      // (iPad).
                      child: Builder(
                        builder: (buttonContext) => FilledButton.icon(
                          key: const Key('wrapped-share'),
                          style: FilledButton.styleFrom(
                            backgroundColor: kCoralAccent,
                            foregroundColor: kWrappedInk,
                            // Ink on the brand coral is 4.2:1 (near-black
                            // only 4.0:1), so the label is WCAG large text
                            // (>= 18.66px bold), where 3:1 is enough.
                            textStyle: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: busy.value
                              ? null
                              : () => share(buttonContext),
                          icon: const Icon(Icons.ios_share_rounded),
                          label: Text('wrapped.share'.tr()),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AmountsToggle extends StatelessWidget {
  const _AmountsToggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    // The whole row toggles, so a tap on the label never reaches the
    // player's tap-to-navigate layer.
    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onChanged(!value),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 0, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'wrapped.show_amounts'.tr(),
                    style: const TextStyle(
                      color: kWrappedInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Switch(
                  key: const Key('wrapped-amounts'),
                  value: value,
                  onChanged: onChanged,
                  activeThumbColor: kWrappedInk,
                  activeTrackColor: kCoralAccent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The shared image, laid out like Spotify's summary cards: liquid art with
/// the top logos above, a dark stats panel below. A fixed 360×640 (9:16)
/// card, captured at 3× for a 1080×1920 PNG. Nothing in it animates, so the
/// capture is deterministic. Amounts are left out unless [showAmounts].
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.stats,
    required this.symbol,
    required this.showAmounts,
  });

  static const size = Size(360, 640);
  static const _pair = WrappedPair.coral;
  static const _panel = Color(0xFF221C1D);

  final WrappedStats stats;
  final String symbol;
  final bool showAmounts;

  @override
  Widget build(BuildContext context) {
    final persona = 'wrapped.persona.${stats.persona.name}';
    final subs = [for (final t in stats.subTotals.take(5)) t.sub.name];
    final categories = [for (final c in stats.categories.take(3)) c.category];
    // The image must look the same on every phone: no text scaling, no
    // animations, and a fixed width for the narrow-screen type shrink.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: size,
        textScaler: TextScaler.noScaling,
        disableAnimations: true,
      ),
      child: SizedBox.fromSize(
        size: size,
        child: Material(
          color: _panel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The art takes whatever the stats leave, so the card stays
              // full without the amounts row.
              Expanded(
                child: Stack(
                  children: [
                    // Painted once into an image (at the 3× capture scale).
                    const Positioned.fill(
                      child: FrozenLiquidBlobs(
                        pair: _pair,
                        psychedelic: true,
                        phase: 0.15,
                        seed: 1,
                      ),
                    ),
                    Positioned.fill(
                      child: _LogoCollage(
                        subs: [for (final t in stats.subTotals.take(3)) t.sub],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StatRow(
                      left: _CardStat(
                        label: 'wrapped.card_top_subs'.tr(),
                        child: _RankedNames(names: subs),
                      ),
                      right: _CardStat(
                        label: 'wrapped.card_top_categories'.tr(),
                        child: _RankedNames(names: categories),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _StatRow(
                      left: _CardStat(
                        label: 'wrapped.card_persona'.tr(),
                        child: _CardValue('$persona.title'.tr()),
                      ),
                      right: _CardStat(
                        label: 'wrapped.card_subs_count'.tr(),
                        child: _CardValue('${stats.subCount}'),
                      ),
                    ),
                    if (showAmounts) ...[
                      const SizedBox(height: 14),
                      _StatRow(
                        left: _CardStat(
                          label: 'wrapped.card_total'.tr(),
                          child: _CardValue(
                            money(context, stats.total, symbol),
                          ),
                        ),
                        right: _CardStat(
                          label: 'wrapped.card_monthly'.tr(),
                          child: _CardValue(
                            money(context, stats.monthlyAvg, symbol),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    const _CardFooter(),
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

/// The top logos, tilted and overlapping, on the card's art.
class _LogoCollage extends StatelessWidget {
  const _LogoCollage({required this.subs});

  static const _tile = 112.0;
  static const _spots = [
    (Alignment(-0.05, -0.1), -0.06),
    (Alignment(-0.78, 0.55), -0.16),
    (Alignment(0.74, 0.5), 0.13),
  ];

  final List<SubSlice> subs;

  @override
  Widget build(BuildContext context) {
    // Paint the leader last so it sits on top.
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 20),
      child: Stack(
        children: List.generate(subs.length, (j) {
          final i = subs.length - 1 - j;
          final (align, tilt) = _spots[i];
          return Align(
            alignment: subs.length == 1 ? Alignment.center : align,
            child: Transform.rotate(
              angle: tilt,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_tile * 0.24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: LogoTile(
                  sub: subs[i],
                  size: i == 0 ? _tile : _tile * 0.8,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 16),
        Expanded(child: right),
      ],
    );
  }
}

/// Tiny muted label over a bold value, as on Spotify's cards.
class _CardStat extends StatelessWidget {
  const _CardStat({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: kWrappedMuted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}

class _CardValue extends StatelessWidget {
  const _CardValue(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          color: ShareCard._pair.light,
          fontSize: 24,
          height: 1.15,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.6,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// "1 Netflix", "2 Spotify", … one line each.
class _RankedNames extends StatelessWidget {
  const _RankedNames({required this.names});

  static const _line = 20.0;

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _line * names.length,
      child: ListView.builder(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        itemExtent: _line,
        itemCount: names.length,
        itemBuilder: (context, i) => Text(
          '${i + 1}  ${names[i]}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: ShareCard._pair.light,
            fontSize: 15,
            height: 1.3,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _CardFooter extends StatelessWidget {
  const _CardFooter();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SubaraMark(size: 26),
        const SizedBox(width: 8),
        Text(
          'settings.app_name'.tr(),
          style: const TextStyle(
            color: kWrappedInk,
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            'wrapped.card_store'.tr(),
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: ShareCard._pair.light,
              fontSize: 11,
              height: 1.25,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
