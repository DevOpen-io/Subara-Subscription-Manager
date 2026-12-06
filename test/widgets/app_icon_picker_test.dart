import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subs_tracker/models/app_icon.dart';
import 'package:subs_tracker/models/settings_view_model.dart';
import 'package:subs_tracker/providers/settings_controller.dart';
import 'package:subs_tracker/services/app_icon_service.dart';
import 'package:subs_tracker/widgets/app_icon_picker.dart';

class _FakeSettings extends SettingsController {
  @override
  FutureOr<SettingsViewModel> build() =>
      const SettingsViewModel(theme: ThemeMode.light, currency: Currency.usd);
}

class _FakeService extends AppIconService {
  _FakeService({this.fail = false});
  bool fail;
  String current = 'default';
  final set = <String>[];

  @override
  Future<void> setIcon(AppIconVariant variant) async {
    if (fail) throw PlatformException(code: 'SET_ICON_FAILED');
    set.add(variant.id);
    current = variant.id;
  }

  @override
  Future<AppIconVariant> currentIcon() async => appIconById(current);
}

const _variants = [
  AppIconVariant('default', AppIconSection.colors),
  AppIconVariant('midnight', AppIconSection.colors),
  AppIconVariant('dots', AppIconSection.textures),
];

Future<void> _pump(WidgetTester tester, _FakeService service) async {
  final container = ProviderContainer(
    overrides: [
      settingsControllerProvider.overrideWith(_FakeSettings.new),
      appIconServiceProvider.overrideWithValue(service),
    ],
  );
  addTearDown(container.dispose);
  await container.read(settingsControllerProvider.future);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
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
            home: const Scaffold(body: AppIconPicker(variants: _variants)),
          ),
        ),
      ),
    ),
  );
  // Translations load through real async asset IO.
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  // One test: easy_localization only loads its assets once per test run.
  testWidgets('picker switches the icon, shows the selection, handles errors', (
    tester,
  ) async {
    final service = _FakeService(fail: true);
    await _pump(tester, service);
    String stored() => service.current;

    expect(find.text('Colors'), findsOneWidget);
    expect(find.text('Textures'), findsOneWidget);
    expect(find.text('Fun'), findsNothing); // empty section is hidden
    expect(find.byIcon(Icons.check), findsOneWidget); // default selected
    final size = tester.getSize(find.byType(AppIconTile).first);
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));

    // A platform failure keeps the old selection.
    await tester.tap(find.text('Dots'));
    await tester.pumpAndSettle();
    expect(stored(), 'default');

    service.fail = false;
    await tester.tap(find.text('Midnight'));
    await tester.pumpAndSettle();

    expect(service.set, ['midnight']);
    expect(stored(), 'midnight');
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.byIcon(Icons.check),
          matching: find.byType(AppIconTile),
        ),
        matching: find.text('Midnight'),
      ),
      findsOneWidget,
    );
  });
}
