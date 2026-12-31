import 'package:material_ui/material_ui.dart';

import 'game.dart';
import 'legal.dart';
import 'participants_page.dart';
import 'results.dart';
import 'rosters.dart';
import 'ui.dart';

void main() => runApp(const SadariApp());

class SadariApp extends StatelessWidget {
  const SadariApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '사다리 게임',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ko'),
    supportedLocales: const [Locale('ko')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      visualDensity: VisualDensity.standard,
      fontFamily: "NotoSansKR",
      scaffoldBackgroundColor: ivory,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff986c0d),
        surface: ivory,
      ),
    ),
    home: const HomePage(),
    onGenerateRoute: (settings) {
      final parts = Uri.parse(settings.name ?? '').pathSegments;
      if (parts.length != 2 || parts.first != 'game-results') return null;
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => SharedResultPage(id: parts.last),
      );
    },
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    void start([List<String>? names]) =>
        open(context, ParticipantsPage(initialNames: names));
    Future<void> saved() async {
      final names = await open<List<String>>(context, const RostersPage());
      if (names != null && context.mounted) start(names);
    }

    void settings() => showModalBottomSheet<void>(
      context: context,
      backgroundColor: ivory,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('설정', style: type(21, bold: true)),
              gap(12),
              Text(api.isEmpty ? '이 기기에서 팀을 나눕니다.' : '서버에서 팀을 나눕니다.'),
              gap(12),
              const Text('저장한 명단은 기기에 보관돼요. 온라인 게임을 시작하면 참가자와 팀 이름이 서버로 전송돼요.'),
              gap(20),
              action('저장 목록 관리', () {
                Navigator.pop(ctx);
                saved();
              }),
            ],
          ),
        ),
      ),
    );
    Widget link(String name, VoidCallback tap) => TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(32, 40),
        padding: const EdgeInsets.symmetric(horizontal: 5),
      ),
      onPressed: tap,
      child: Text(name, style: type(10, color: muted)),
    );
    return Frame(
      bottom: 12,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          link(
            '홈',
            () => Navigator.popUntil(context, (route) => route.isFirst),
          ),
          const Text('·'),
          link('참가자 목록', saved),
          const Text('·'),
          link('설정', settings),
        ],
      ),
      children: [
        gap(18),
        Text('사다리 게임', style: type(28, bold: true)),
        gap(8),
        Text('간단하게 시작하고, 공정하게 나누고.', style: type(13, color: muted)),
        gap(34),
        Container(
          decoration: box(radius: 24),
          padding: const EdgeInsets.only(top: 46, bottom: 16),
          child: Column(
            children: [
              CustomPaint(size: const Size(124, 138), painter: _Ladder()),
              gap(26),
              Text(
                '친구, 동료들과 함께하는\n가장 간편한 팀 나누기',
                textAlign: TextAlign.center,
                style: type(14).copyWith(height: 1.55),
              ),
            ],
          ),
        ),
        gap(34),
        action('사다리 타기', () => start()),
        gap(20),
        _tile('참가자 목록', '저장한 명단을 불러오거나 관리해요', saved),
        gap(18),
        _tile('빠른 시작', '기본 설정으로 바로 게임을 시작해요', () => start(sampleNames)),
        if (publicSite.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: () =>
                    open(context, const LegalPage('privacy', '개인정보처리방침')),
                child: const Text('개인정보처리방침'),
              ),
              TextButton(
                onPressed: () =>
                    open(context, const LegalPage('terms', '이용약관')),
                child: const Text('이용약관'),
              ),
            ],
          ),
      ],
    );
  }

  Widget _tile(String title, String subtitle, VoidCallback tap) => Material(
    color: white,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: tap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: type(15, bold: true)),
                  gap(8),
                  Text(subtitle, style: type(11, color: muted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: muted, size: 20),
          ],
        ),
      ),
    ),
  );
}

class _Ladder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = const Color(0xffcbc9c0)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final x in [0.0, 62.0, 124.0]) {
      canvas.drawLine(Offset(x, 0), Offset(x, 138), pen);
    }
    canvas.drawLine(const Offset(0, 110), const Offset(62, 110), pen);
    pen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xff976d11);
    canvas.drawPath(
      Path()
        ..lineTo(0, 30)
        ..lineTo(62, 30)
        ..lineTo(62, 73)
        ..lineTo(124, 73),
      pen,
    );
  }

  @override
  bool shouldRepaint(_Ladder oldDelegate) => false;
}
