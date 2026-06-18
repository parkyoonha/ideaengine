import 'package:flutter_test/flutter_test.dart';

import 'package:idea_engine/main.dart';

void main() {
  testWidgets('app boots without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const IdeaEngineApp());
    expect(find.text('아이디어 조합 엔진'), findsOneWidget);
  });
}
