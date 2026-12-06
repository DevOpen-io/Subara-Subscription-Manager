import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../providers/settings_controller.dart';
import '../providers/theme_provider.dart';
import '../providers/wrapped_provider.dart';
import '../widgets/wrapped/story_player.dart';
import '../widgets/wrapped/wrapped_slides.dart';

/// Year-in-review story. Leaves at once when there is nothing to show.
class WrappedScreen extends HookConsumerWidget {
  const WrappedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(wrappedStatsProvider);
    final symbol = ref.watch(
      settingsControllerProvider.select((s) => s.value?.currency.symbol ?? ''),
    );
    final year = stats?.year;
    // One slow loop shared by every slide's background; still when the
    // user asked for less motion.
    final ambient = useAnimationController(
      duration: const Duration(seconds: 12),
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    useEffect(() {
      if (reduceMotion || year == null) {
        ambient.stop();
      } else {
        ambient.repeat();
      }
      return null;
    }, [reduceMotion, year]);

    useEffect(() {
      // Post-frame: providers can't be modified (nor routes popped) mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (year == null) {
          Navigator.of(context).maybePop();
        } else {
          ref.read(settingsControllerProvider.notifier).markWrappedSeen(year);
        }
      });
      return null;
    }, [year]);

    return Theme(
      data: ref.watch(darkThemeProvider),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          key: const Key('wrapped-screen'),
          backgroundColor: kWrappedSurface,
          body: stats == null
              ? const SizedBox.shrink()
              : WrappedAmbient(
                  animation: ambient,
                  child: StoryPlayer(slides: wrappedSlides(stats, symbol)),
                ),
        ),
      ),
    );
  }
}
