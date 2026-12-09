import 'package:draftly_app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows Draftly modes', (WidgetTester tester) async {
    await tester.pumpWidget(const DraftlyApp());

    expect(find.text('Draftly'), findsOneWidget);
    expect(find.text('Ввести игроков'), findsOneWidget);
    expect(find.text('Тир-лист'), findsOneWidget);
  });
}
