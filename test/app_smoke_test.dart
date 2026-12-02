import 'package:flutter_test/flutter_test.dart';
import 'package:mms/main.dart';

void main() {
  testWidgets('MMS Explore opens with its primary music sections', (tester) async {
    await tester.pumpWidget(const MmsApp());
    expect(find.text('MMS'), findsOneWidget);
    expect(find.text('Online Music'), findsOneWidget);
    expect(find.text('Offline Music'), findsOneWidget);
  });
}
