import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subs_tracker/widgets/wrapped/wrapped_slides.dart';

import '../helpers/wrapped_layout_harness.dart';

// easy_localization loads once per test file: one test per file.
void main() {
  setUpAll(loadRoboto);

  testWidgets('EN: no slide overflows at 320x568 with text 1.3; reduced '
      'motion renders every slide static', (tester) async {
    await initWrappedL10n();
    await expectNoSlideOverflows(tester, const Locale('en'));

    // Reduced motion: no entrance, count-up or ambient animation, so each
    // slide is final on its first frame and nothing is left scheduled.
    for (final slide in wrappedSlides(longWrappedStats(), r'$')) {
      await pumpWrappedSlide(
        tester,
        slide,
        locale: const Locale('en'),
        size: const Size(390, 844),
        reduceMotion: true,
      );
      expect(
        tester.binding.hasScheduledFrame,
        isFalse,
        reason: '${slide.runtimeType} still animates under reduced motion',
      );
    }
  });
}
