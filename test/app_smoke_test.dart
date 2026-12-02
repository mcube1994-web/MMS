import 'package:flutter_test/flutter_test.dart';
import 'package:mms/main.dart';

void main() {
  testWidgets('MMS Explore shows all seven main sections', (tester) async {
    await tester.pumpWidget(const MmsApp());
    expect(find.text('MMS'), findsOneWidget);
    expect(find.text('Online Music'), findsOneWidget);
    expect(find.text('Offline Music'), findsOneWidget);
    expect(find.text('E-books'), findsOneWidget);
    expect(find.text('Visualization'), findsOneWidget);
    expect(find.text('EQ'), findsOneWidget);
    expect(find.text('Offline Movies'), findsOneWidget);
    expect(find.text('Online Movies'), findsOneWidget);
  });
}
