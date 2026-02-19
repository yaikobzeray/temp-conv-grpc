import 'package:flutter_test/flutter_test.dart';
import 'package:tempconv_flutter/main.dart';

void main() {
  testWidgets('ConversionScreen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const TempConvApp());
    expect(find.text('🌡️ TempConv'), findsOneWidget);
  });
}
