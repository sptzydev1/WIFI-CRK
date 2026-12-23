import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_crk/main.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';

void main() {
  testWidgets('Dialog izin Wi-Fi -> mode iOS -> buka About', (WidgetTester tester) async {
    await tester.pumpWidget(
      WifiCrkApp(scannerService: IosWifiScannerService()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Izinkan Akses Wi-Fi'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(FilledButton, 'Izinkan'));
    await tester.pumpAndSettle();

    expect(find.text('Mode Khusus iOS'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.text('copyright by ikyy'), findsOneWidget);
  });
}
