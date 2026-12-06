import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subs_tracker/screens/analytics_screen.dart';

import '../helpers/wrapped_entry_harness.dart';

void main() {
  testWidgets('tile appears with stats and opens Wrapped', (tester) async {
    final c = await pumpWrappedEntry(tester, const AnalyticsScreen());
    expect(find.byType(AnalyticsScreen), findsOneWidget);
    expect(find.byKey(const Key('wrapped-tile')), findsNothing);

    c.setStats(wrappedTestStats());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wrapped-tile')), findsOneWidget);

    await tester.tap(find.byKey(const Key('wrapped-tile')));
    await tester.pumpAndSettle();
    expect(find.text('wrapped-open'), findsOneWidget);
  });
}
