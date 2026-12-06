part of 'wrapped_slides.dart';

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

  /// Receives the rendered PNG. Defaults to [shareWrappedPng].
  final Future<void> Function(Uint8List png)? onShare;

  @override
  Widget build(BuildContext context) {
    final showAmounts = useState(false);
    final busy = useState(false);
    final cardKey = useMemoized(GlobalKey.new);

    Future<void> share(BuildContext buttonContext) async {
      final messenger = ScaffoldMessenger.maybeOf(context);
      busy.value = true;
      try {
        final button = buttonContext.findRenderObject()! as RenderBox;
        final origin = button.localToGlobal(Offset.zero) & button.size;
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
            (png) => shareWrappedPng(png, stats.year, origin: origin))(png);
      } catch (_) {
        messenger?.showSnackBar(
          SnackBar(content: Text('wrapped.share_failed'.tr())),
        );
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    return ColoredBox(
      color: kWrappedSurface,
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
                    // The hairline frames the preview on the same-colored
                    // slide; it sits outside the boundary, so not in the PNG.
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
                const SizedBox(height: 12),
                _AmountsToggle(
                  value: showAmounts.value,
                  onChanged: (v) => showAmounts.value = v,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  // Builder: the share popover anchors to the button (iPad).
                  child: Builder(
                    builder: (buttonContext) => FilledButton.icon(
                      key: const Key('wrapped-share'),
                      style: FilledButton.styleFrom(
                        backgroundColor: kCoralAccent,
                        foregroundColor: kWrappedInk,
                        textStyle: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: busy.value ? null : () => share(buttonContext),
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
                      fontWeight: FontWeight.w500,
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

/// The shared image: a fixed 360×640 (9:16) card, captured at 3× for a
/// 1080×1920 PNG. Amounts are left out unless [showAmounts].
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.stats,
    required this.symbol,
    required this.showAmounts,
  });

  static const size = Size(360, 640);

  final WrappedStats stats;
  final String symbol;
  final bool showAmounts;

  @override
  Widget build(BuildContext context) {
    final persona = 'wrapped.persona.${stats.persona.name}';
    final sub = stats.topSub.sub;
    final category = stats.categories.firstOrNull;
    // The image must look the same on every phone: no text scaling, and a
    // fixed width for [_Headline]'s narrow-screen shrink.
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(size: size, textScaler: TextScaler.noScaling),
      child: SizedBox.fromSize(
        size: size,
        child: ColoredBox(
          color: kWrappedSurface,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Detail(
                  '${'settings.app_name'.tr()} · ${stats.year}',
                  color: kWrappedMuted,
                ),
                const Spacer(flex: 3),
                Text(
                  'wrapped.persona_label'.tr(),
                  style: const TextStyle(
                    color: kWrappedMuted,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$persona.title'.tr(),
                    maxLines: 1,
                    style: const TextStyle(
                      color: kCoralAccent,
                      fontSize: 46,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$persona.tagline'.tr(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: kWrappedInk,
                    fontSize: 17,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(flex: 2),
                const _Rule(),
                _Fact(
                  lead: _LogoTile(sub: sub, size: _Fact.leadSize),
                  text: 'wrapped.top_sub'.tr(args: [_em(sub.name)]),
                ),
                if (category != null)
                  _Fact(
                    lead: _ShareRing(share: category.share),
                    text: 'wrapped.top_category'.tr(
                      args: [
                        _em(category.category),
                        _em((category.share * 100).round()),
                      ],
                    ),
                  ),
                _Fact(
                  lead: const _FactIcon(Icons.receipt_long_rounded),
                  text: showAmounts
                      ? 'wrapped.total'.plural(
                          stats.subCount,
                          args: [
                            _em(_money(context, stats.total, symbol)),
                            _em(stats.subCount),
                          ],
                        )
                      : 'wrapped.card_subs'.plural(
                          stats.subCount,
                          args: [_em(stats.subCount)],
                        ),
                  detail: showAmounts
                      ? 'wrapped.monthly_avg'.tr(
                          args: [_money(context, stats.monthlyAvg, symbol)],
                        )
                      : null,
                ),
                const _Rule(),
                const Spacer(),
                Text(
                  'wrapped.made_with'.tr(args: ['settings.app_name'.tr()]),
                  style: const TextStyle(
                    color: kWrappedMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 1,
    width: double.infinity,
    child: ColoredBox(color: _track),
  );
}

/// One line of the card: a 36pt visual and a sentence with its key value in
/// the accent.
class _Fact extends StatelessWidget {
  const _Fact({required this.lead, required this.text, this.detail});

  static const leadSize = 36.0;

  final Widget lead;
  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SizedBox.square(
            dimension: leadSize,
            child: Center(child: lead),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Headline(text, accent: kCoralAccent, size: 18),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: kWrappedMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FactIcon extends StatelessWidget {
  const _FactIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: kCoralAccent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(_Fact.leadSize * 0.28),
      ),
      child: SizedBox.square(
        dimension: _Fact.leadSize,
        child: Icon(icon, size: 20, color: kCoralAccent),
      ),
    );
  }
}

/// The top category's slice of the year as a ring.
class _ShareRing extends StatelessWidget {
  const _ShareRing({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _Fact.leadSize - 6,
      child: CircularProgressIndicator(
        value: share.clamp(0.0, 1.0),
        strokeWidth: 5,
        strokeCap: StrokeCap.round,
        color: kCoralAccent,
        backgroundColor: _track,
      ),
    );
  }
}
