import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadari/main.dart';

void main() {
  testWidgets('Surrounding whitespace cannot bypass duplicate validation', (
    tester,
  ) async {
    await tester.pumpWidget(const SadariApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('사다리 타기'));
    await tester.pumpAndSettle();
    final inputs = find.byType(TextField);
    await tester.enterText(inputs.first, '민수');
    await tester.tap(find.text('＋ 참가자 추가'));
    await tester.pumpAndSettle();
    await tester.enterText(inputs.last, ' 민수 ');
    await tester.tap(find.text('다음 단계'));
    await tester.pumpAndSettle();
    expect(find.text('이미 추가한 이름이에요.'), findsNWidgets(2));
    await tester.enterText(inputs.last, '지영');
    await tester.pumpAndSettle();
    expect(find.text('이미 추가한 이름이에요.'), findsNothing);
  });
}
