import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subs_tracker/models/settings_view_model.dart';
import 'package:subs_tracker/models/sub_slice.dart';
import 'package:subs_tracker/providers/settings_controller.dart';
import 'package:subs_tracker/providers/subs_controller.dart';
import 'package:subs_tracker/screens/sub_detail_screen.dart';

class _Subs extends SubsController {
  @override
  Future<List<SubSlice>> build() async => [
    SubSlice(
      id: 'n',
      name: 'Netflix',
      amount: 15,
      color: 0xFF000000,
      startDate: DateTime(2026),
      // Long user text must not overflow its detail row.
      note: 'Shared with the whole family, renew before the price goes up',
      paymentMethod: 'Company credit card from the marketing budget',
    ),
  ];
}

class _Settings extends SettingsController {
  @override
  FutureOr<SettingsViewModel> build() =>
      const SettingsViewModel(theme: ThemeMode.light, currency: Currency.try_);
}

// Found by monkey testing on iOS: a text sheet on the detail screen is
// closed while the keyboard is still up. The keyboard going down rebuilds
// the closing sheet, which must not touch a disposed TextEditingController.
void main() {
  testWidgets('text sheets survive keyboard changes while closing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subsControllerProvider.overrideWith(_Subs.new),
          settingsControllerProvider.overrideWith(_Settings.new),
        ],
        child: EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('tr')],
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          startLocale: const Locale('en'),
          child: Builder(
            builder: (context) => MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              home: const SubDetailScreen(id: 'n'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'detail rows');

    for (final (row, hint) in [
      ('Note', 'Add a note'),
      ('Payment method', 'e.g. Credit card'),
      ('Manage link', 'netflix.com/account'),
    ]) {
      final opener = find.text(row).first;
      await tester.scrollUntilVisible(
        opener,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(opener);
      await tester.pumpAndSettle();
      expect(find.text(hint), findsOneWidget, reason: row);

      // Keyboard is up while the sheet is open.
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await tester.pump();

      // Close without saving, then the keyboard goes down mid-animation.
      Navigator.of(tester.element(find.text(hint))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: row);
      expect(find.text(hint), findsNothing, reason: row);
    }
  });
}
