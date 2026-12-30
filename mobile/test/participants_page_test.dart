import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadari/main.dart';
import 'package:sadari/game.dart';
import 'package:sadari/results.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> start(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const SadariApp());
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String text) async {
  final target = find.text(text).first;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Enter, trim and remove participants; reject blank input', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, '사다리 타기');
    await tester.enterText(find.byType(TextField), '  ');
    await tap(tester, '다음 단계');
    expect(find.text('이름을 입력해 주세요.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  지영 ');
    await tester.pumpAndSettle();
    expect(find.text('참가자 1명'), findsOneWidget);
    await tester.tap(find.byTooltip('지영 삭제'));
    await tester.pumpAndSettle();
    expect(find.text('참가자 0명'), findsOneWidget);
  });

  testWidgets('Quick start, confirm uneven teams, save and reload a roster', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, '빠른 시작');
    await tap(tester, '다음 단계');
    await tester.enterText(find.byType(TextField).first, '노랑');
    await tester.pumpAndSettle();
    await tap(tester, '사다리 만들기');
    await tap(tester, '계속하기');
    expect(find.text('노랑'), findsOneWidget);
    await tap(tester, '참가자 목록 저장하기');
    await tester.enterText(find.byType(TextField), '러닝 크루');
    await tap(tester, '저장하기');
    expect((await Rosters.read())['러닝 크루'], sampleNames);
    await tester.tap(find.byTooltip("뒤로"));
    await tester.pumpAndSettle();
    await tap(tester, "참가자 목록");
    await tap(tester, '러닝 크루');
    expect(find.text('참가자 8명'), findsOneWidget);
  });

  testWidgets('Shared 40-person view has four teams and no save button', (
    tester,
  ) async {
    await start(tester);
    final result = GameResult({
      for (final name in ['A팀', 'B팀', 'C팀', 'D팀'])
        name: List.generate(10, (i) => '$name$i'),
    });
    await tester.pumpWidget(MaterialApp(home: ResultsPage(result: result)));
    await tester.pumpAndSettle();
    expect(find.text("A팀"), findsOneWidget);
    await tester.scrollUntilVisible(find.text("D팀"), 200);
    expect(find.text("D팀"), findsOneWidget);
    expect(find.text('결과 공유하기'), findsOneWidget);
    expect(find.text('참가자 목록 저장하기'), findsNothing);
  });

  test('Preview assignment balances all players exactly once', () async {
    final game = await GameResult.create(sampleNames, ['A', 'B', 'C']);
    expect(game.teams.values.expand((l) => l), unorderedEquals(sampleNames));
    expect(game.teams.values.map((l) => l.length), unorderedEquals([3, 3, 2]));
  });
}
