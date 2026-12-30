import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:sadari/game.dart';
import 'package:sadari/results.dart';

void main() {
  testWidgets('shared results show the API deadline in local time', (
    tester,
  ) async {
    final result = GameResult.decode(
      http.Response(
        '{"uuid":"abc","expires_at":"2030-01-01T15:00:00Z","category_results":[{"category":{"name":"A"},"players":[{"name":"Kim"}]}]}',
        200,
      ),
    );
    expect(result.expiresAt, DateTime.utc(2030, 1, 1, 15).toLocal());
    await tester.pumpWidget(MaterialApp(home: ResultsPage(result: result)));
    expect(find.textContaining('공유 링크 만료일'), findsOneWidget);
  });
}
