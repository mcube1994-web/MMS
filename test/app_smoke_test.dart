import 'package:flutter_test/flutter_test.dart';
import 'package:mms/main.dart';

void main() {
  testWidgets('MMS opens its online music home screen', (tester) async {
    await tester.pumpWidget(const MmsApp());
    expect(find.text('MMS'), findsOneWidget);
    expect(find.text('ONLINE MUSIC'), findsOneWidget);
  });
}
