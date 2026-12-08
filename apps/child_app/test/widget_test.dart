import 'package:flutter_test/flutter_test.dart';
import 'package:child_app/main.dart';

void main() {
  testWidgets('ParentGuard Child app loads successfully', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ParentGuardChildApp());

    expect(find.byType(ParentGuardChildApp), findsOneWidget);
  });
}
