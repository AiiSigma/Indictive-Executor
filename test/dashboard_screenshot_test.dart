// Screenshot dashboard untuk verifikasi visual (dijalankan dengan flutter test)
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:indictive_core/dashboard_page.dart';

void main() {
  testWidgets('screenshot dashboard', (tester) async {
    // Ukuran layar HP umum: 360x800 LOGICAL dp (physical = dp x dpr)
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;

    // Mock plugin device_info & battery_plus (tidak tersedia di test env)
    const dummyDevice = MethodChannel('dev.fluttercommunity.plus/device_info');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(dummyDevice, (call) async {
          return <String, dynamic>{
            'version': {
              'sdkInt': 33,
              'baseOS': '',
              'codename': 'REL',
              'release': '13',
              'securityPatch': '',
            },
            'id': 'test-device-id',
            'host': '',
            'product': '',
            'device': '',
            'board': '',
            'bootloader': '',
            'brand': '',
            'model': '',
            'manufacturer': '',
            'supportedAbis': <String>[],
            'display': '',
            'hardware': '',
            'isPhysicalDevice': true,
            'fingerprint': '',
            'supported64BitAbis': <String>[],
            'systemFeatures': <String>[],
            'type': '',
            'tags': '',
            'supported32BitAbis': <String>[],
            'serialNumber': '',
            'isLowRamDevice': false,
          };
        });
    const dummyBattery = MethodChannel('fluttercommunity.plus/battery');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(dummyBattery, (call) async {
          if (call.method == 'getBatteryLevel') return 88;
          return 'full';
        });
    const dummyPrefs = MethodChannel('plugins.flutter.io/shared_preferences');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(dummyPrefs, (call) async {
          if (call.method == 'getAll') return <String, dynamic>{};
          return null;
        });
    addTearDown(() {});

    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: DashboardPage(
          username: 'Ryuga',
          password: 'dummy',
          role: 'owner',
          expiredDate: '2027-12-31',
          sessionKey: 'test-session',
          listBug: [],
          listDoos: [],
          news: [],
          isVip: true,
        ),
      ),
    );

    // pump durasi tetap (roda punya animasi repeat → pumpAndSettle tak
    // akan pernah settle, sama seperti rAF di HTML)
    await tester.pump(const Duration(seconds: 2));

    // Screenshot 1: tampilan atas
    await expectLater(
      find.byType(DashboardPage),
      matchesGoldenFile('gold/dashboard_top.png'),
    );

    // Scroll ke bawah sampai roda terlihat
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pump(const Duration(seconds: 2));

    // Debug: rect appbar container (punya border bawah ink) via find
    // Debug: posisi widget kunci
    for (final entry in {
      'APPBAR-TITLE': find.text('Indictive Core'),
      'WELCOME': find.text('~ WELCOME BACK ~'),
      'USERNAME': find.text('RYUGA'),
    }.entries) {
      if (entry.value.evaluate().isNotEmpty) {
        final rect = tester.getRect(entry.value.first);
        // ignore: avoid_print
        print(entry.key.toString() + ': ' + rect.toString());
      } else {
        // ignore: avoid_print
        print(entry.key.toString() + ': TIDAK KETEMU');
      }
    }

    await expectLater(
      find.byType(DashboardPage),
      matchesGoldenFile('gold/dashboard_wheel.png'),
    );

    // Hapus file mock http jika test keluh (placeholder)
    if (Directory('gold').existsSync()) {
      final files = Directory('gold').listSync();
      // ignore: avoid_print
      print('GOLDEN FILES: ${files.map((f) => f.path).toList()}');
    }
  });
}
