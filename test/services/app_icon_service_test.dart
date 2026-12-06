import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subs_tracker/models/app_icon.dart';
import 'package:subs_tracker/models/app_icon_variants.dart';
import 'package:subs_tracker/services/app_icon_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('io.devopen.subzilla/app_icon');
  final calls = <MethodCall>[];
  var current = 'default';

  setUp(() {
    calls.clear();
    current = 'default';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'get') return current;
          if (call.method == 'set') {
            if (call.arguments == 'broken') {
              throw PlatformException(code: 'SET_ICON_FAILED');
            }
            current = call.arguments as String;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('setIcon sends the variant id', () async {
    const service = AppIconService();
    await service.setIcon(
      const AppIconVariant('midnight', AppIconSection.colours),
    );

    expect(calls.single.method, 'set');
    expect(calls.single.arguments, 'midnight');
    expect((await service.currentIcon()).id, 'midnight');
  });

  test('currentIcon falls back to the default for unknown ids', () async {
    current = 'removed_in_a_later_version';
    expect((await const AppIconService().currentIcon()).id, 'default');
  });

  test('setIcon surfaces platform errors', () {
    expect(
      const AppIconService().setIcon(
        const AppIconVariant('broken', AppIconSection.fun),
      ),
      throwsA(isA<PlatformException>()),
    );
  });

  test('without a platform implementation setIcon is a no-op', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    const service = AppIconService();
    await service.setIcon(appIconVariants.last);
    expect((await service.currentIcon()).id, AppIconVariant.defaultId);
  });

  test('registry starts with the default and has unique ids', () {
    expect(appIconVariants.first.id, AppIconVariant.defaultId);
    expect(
      appIconVariants.map((v) => v.id).toSet().length,
      appIconVariants.length,
    );
  });
}
