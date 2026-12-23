import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_crk/main.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';

void main() {
  testWidgets('Pop-up izin akses -> SSID terhubung & uji alamat -> buka About',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      WifiCrkApp(scannerService: IosWifiScannerService()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Izinkan Akses Aplikasi'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Izinkan'));
    await tester.pumpAndSettle();

    expect(find.text('SSID Wi-Fi Terhubung'), findsOneWidget);
    expect(find.text('Proses Uji Alamat Wi-Fi'), findsOneWidget);
    expect(find.text('Hubungkan ke Wi-Fi (iOS)'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.text('copyright by ikyy'), findsOneWidget);
  });
}
