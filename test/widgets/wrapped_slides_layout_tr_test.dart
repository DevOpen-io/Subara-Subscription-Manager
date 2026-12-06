import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/wrapped_layout_harness.dart';

// easy_localization loads once per test file: one test per file.
void main() {
  setUpAll(loadRoboto);

  testWidgets('TR: no slide overflows at 320x568 with text 1.3', (
    tester,
  ) async {
    await initWrappedL10n();
    await expectNoSlideOverflows(tester, const Locale('tr'));
  });
}
