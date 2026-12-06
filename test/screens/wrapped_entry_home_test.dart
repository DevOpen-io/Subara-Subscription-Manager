import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subs_tracker/screens/home_screen.dart';

import '../helpers/wrapped_entry_harness.dart';

void main() {
  testWidgets('auto-opens once, only when unlocked and unseen', (tester) async {
    final c = await pumpWrappedEntry(tester, const HomeScreen());
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.byKey(const Key('wrapped-banner')), findsNothing);
    expect(find.text('wrapped-open'), findsNothing);

    // Eligible but locked: banner only.
    c.setLocked(locked: true);
    c.setStats(wrappedTestStats());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wrapped-banner')), findsOneWidget);
    expect(find.text('wrapped-open'), findsNothing);

    // Unlock: opens once; back does not reopen.
    c.setLocked(locked: false);
    await tester.pumpAndSettle();
    expect(find.text('wrapped-open'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(find.text('wrapped-open'), findsNothing);
    expect(find.byKey(const Key('wrapped-banner')), findsOneWidget);
  });
}
