import 'package:flutter_test/flutter_test.dart';
import 'package:parent_app/main.dart';

void main() {
  testWidgets('ParentGuard app loads successfully', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ParentGuardApp());

    expect(find.byType(ParentGuardApp), findsOneWidget);
  });
}
