import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_crk/main.dart';

void main() {
  testWidgets('com.ikyyproject.wifi_crk smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const WifiCrkApp());
    expect(find.text('WIFI CRK'), findsOneWidget);
    expect(find.text('Crack'), findsOneWidget);
    expect(find.text('Scan'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
  });
}
