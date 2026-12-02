import 'package:flutter_test/flutter_test.dart';
import 'package:mms/main.dart';

void main() {
  testWidgets('MMS Explore shows all seven main sections', (tester) async {
    await tester.view.setPhysicalSize(const Size(432, 900));
    await tester.view.setDevicePixelRatio(1);
    await tester.pumpWidget(const MmsApp());

    expect(find.text('MMS'), findsOneWidget);
    final sections = [
      'Online Music',
      'Offline Music',
      'E-books',
      'Visualization',
      'EQ',
      'Offline Movies',
      'Online Movies',
    ];
    for (final title in sections) {
      await tester.scrollUntilVisible(find.text(title), 260,
          scrollable: find.byType(Scrollable).first);
      expect(find.text(title), findsOneWidget);
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
