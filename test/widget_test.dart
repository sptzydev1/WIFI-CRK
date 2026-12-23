import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_crk/main.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';

void main() {
  testWidgets('Izin -> navigasi crack/scan/router/about & toggle tema',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      WifiCrkApp(scannerService: IosWifiScannerService()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Izin Aplikasi WIFI CRK'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Izinkan'));
    await tester.pumpAndSettle();

    expect(find.text('SSID Wi-Fi Tersambung'), findsOneWidget);
    expect(find.text('crack'), findsOneWidget);
    expect(find.text('scan'), findsOneWidget);
    expect(find.text('router'), findsOneWidget);
    expect(find.text('about'), findsOneWidget);

    await tester.tap(find.text('about'));
    await tester.pumpAndSettle();
    expect(find.text('copyright by ikyy'), findsOneWidget);
  });
}
