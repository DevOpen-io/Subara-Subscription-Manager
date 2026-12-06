import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/money.dart';
import '../providers/settings_controller.dart';
import '../providers/subs_controller.dart';
import '../providers/wrapped_provider.dart';
import '../services/live_activity_service.dart';
import '../utils/update_service.dart';

class AppStartup extends ConsumerStatefulWidget {
  const AppStartup({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends ConsumerState<AppStartup>
    with WidgetsBindingObserver {
  bool _liveActivityStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(UpdateService.instance.checkAndUpdate());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The Wrapped season/year depends on the date; refresh it after a long pause.
    if (state == AppLifecycleState.resumed) ref.invalidate(clockNowProvider);
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsControllerProvider);
    return settingsAsync.when(
      data: (settings) {
        if (!_liveActivityStarted) {
          _liveActivityStarted = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final subsAsync = ref.read(subsControllerProvider);
            subsAsync.whenData((subs) {
              unawaited(
                LiveActivityService.instance.startIfDueToday(
                  subs,
                  (s) => settings.currencyOf(s).symbol,
                ),
              );
            });
          });
        }
        return widget.child;
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) =>
          Center(child: Text('common.error_generic'.tr())),
    );
  }
}
