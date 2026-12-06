import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../models/app_icon.dart';
import '../models/app_icon_variants.dart';
import '../services/app_icon_service.dart';

/// Bottom sheet content: the icons grouped by section, one grid per section.
class AppIconPicker extends ConsumerWidget {
  const AppIconPicker({super.key, this.variants = appIconVariants});

  final List<AppIconVariant> variants;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The platform is the source of truth for the icon in use.
    final selectedId = ref.watch(currentAppIconProvider).value?.id;
    final theme = Theme.of(context);
    final slivers = <Widget>[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Text(
            'app_icon.title'.tr(),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            'app_icon.hint'.tr(),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    ];
    for (final section in AppIconSection.values) {
      final items = variants.where((v) => v.section == section).toList();
      if (items.isEmpty) continue; // e.g. "fun" until it has art
      slivers
        ..add(
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'app_icon.${section.name}'.tr(),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
        )
        ..add(
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 104,
                mainAxisExtent: 112,
              ),
              itemCount: items.length,
              itemBuilder: (context, i) => AppIconTile(
                variant: items[i],
                selected: items[i].id == selectedId,
              ),
            ),
          ),
        );
    }
    slivers.add(
      SliverToBoxAdapter(
        child: SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: CustomScrollView(slivers: slivers),
    );
  }
}

class AppIconTile extends ConsumerStatefulWidget {
  const AppIconTile({super.key, required this.variant, required this.selected});

  final AppIconVariant variant;
  final bool selected;

  @override
  ConsumerState<AppIconTile> createState() => _AppIconTileState();
}

class _AppIconTileState extends ConsumerState<AppIconTile> {
  bool _busy = false;

  AppIconVariant get variant => widget.variant;
  bool get selected => widget.selected;

  Future<void> _select() async {
    if (_busy || selected) return;
    _busy = true;
    // Grab everything needed after the await: this tile (or the sheet) may
    // be gone by then.
    final messenger = ScaffoldMessenger.maybeOf(context);
    final errorText = 'app_icon.error'.tr();
    final service = ref.read(appIconServiceProvider);
    final container = ProviderScope.containerOf(context);
    try {
      await service.setIcon(variant);
      container.invalidate(currentAppIconProvider);
    } on PlatformException {
      messenger?.showSnackBar(SnackBar(content: Text(errorText)));
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: variant.labelKey.tr(),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _select,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? scheme.primary : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        variant.assetPath,
                        fit: BoxFit.cover,
                        cacheWidth: 192,
                      ),
                    ),
                  ),
                  if (selected)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.check,
                          size: 14,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                variant.labelKey.tr(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
