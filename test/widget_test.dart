import 'package:flutter_test/flutter_test.dart';
import 'package:rims_project/main.dart';

void main() {
  testWidgets('RIMS app loads Login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RimsApp());
    expect(find.text('RIMS'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
  });
}
