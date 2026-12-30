import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'game.dart';
import 'rosters.dart';
import 'ui.dart';

class SharedResultPage extends StatefulWidget {
  const SharedResultPage({super.key, required this.id});
  final String id;
  @override
  State<SharedResultPage> createState() => _SharedResultPageState();
}

class _SharedResultPageState extends State<SharedResultPage> {
  late Future<GameResult> result = GameResult.load(widget.id);
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: result,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Frame(
          title: '게임 결과',
          children: [
            ...heading('결과를 불러올 수 없어요', '링크가 만료되었거나 연결에 문제가 있어요.'),
            gap(24),
            action(
              '다시 시도',
              () => setState(() => result = GameResult.load(widget.id)),
            ),
          ],
        );
      }
      if (!snapshot.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return ResultsPage(result: snapshot.requireData);
    },
  );
}

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key, required this.result, this.players});
  final GameResult result;
  final List<String>? players;
  bool get shared => players == null;

  Future<void> share(BuildContext context) async {
    final bounds = context.findRenderObject() as RenderBox;
    final text = publicSite.isNotEmpty && result.id != null
        ? '$publicSite/game-results/${result.id}'
        : [
            '사다리 게임 · 팀 배정 결과',
            for (final e in result.teams.entries)
              '${e.key} (${e.value.length}명): ${e.value.join(" · ")}',
          ].join('\n');
    try {
      final status = await SharePlus.instance.share(
        ShareParams(
          text: text,
          sharePositionOrigin: bounds.localToGlobal(Offset.zero) & bounds.size,
        ),
      );
      if (status.status != ShareResultStatus.unavailable) return;
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) notice(context, '공유할 내용을 복사했어요.');
    } catch (_) {
      if (context.mounted) notice(context, '공유할 수 없어요. 다시 시도해 주세요.');
    }
  }

  Widget stat(String value, String label) => Expanded(
    child: Container(
      decoration: box(color: stone, radius: 14),
      padding: EdgeInsets.symmetric(vertical: shared ? 7 : 11),
      child: Column(
        children: [
          Text(value, style: type(shared ? 24 : 21, bold: true)),
          gap(4),
          Text(label, style: type(shared ? 12 : 10, color: muted)),
        ],
      ),
    ),
  );

  Widget card(String name, List<String> names) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: EdgeInsets.fromLTRB(shared ? 16 : 20, 11, 16, 15),
    decoration: box(border: true),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(name, style: type(shared ? 18 : 15, bold: true)),
            ),
            badge('${names.length}명', color: stone),
          ],
        ),
        gap(2),
        for (int i = 0; i < names.length; i += 5)
          Text(
            names.skip(i).take(5).join(' · '),
            style: type(
              shared ? 14 : 10,
              color: shared ? ink : muted,
            ).copyWith(height: shared ? 1.5 : 2),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final n = result.count;
    final t = result.teams.length;
    final perTeam = n % t == 0 ? '${n ~/ t}' : '${n ~/ t}–${n ~/ t + 1}';
    return Frame(
      shared: shared,
      title: shared ? null : '게임 결과',
      bottom: shared ? 4 : 8,
      trailing: Text('$n명 · $t팀', style: type(12, color: muted)),
      footer: Column(
        children: [
          if (shared) const Divider(height: 30, color: line),
          Builder(
            builder: (ctx) => action(
              '결과 공유하기',
              () => share(ctx),
              icon: shared ? Icons.ios_share : null,
            ),
          ),
          if (!shared) ...[
            gap(6),
            action('참가자 목록 저장하기', () async {
              final saved = await open<bool>(context, SavePage(players!));
              if (saved == true && context.mounted) {
                notice(context, '참가자 목록을 저장했어요.');
              }
            }, color: white),
          ] else
            TextButton(
              onPressed: () =>
                  Navigator.popUntil(context, (route) => route.isFirst),
              child: Text('사다리 게임', style: type(11, color: muted)),
            ),
        ],
      ),
      children: [
        if (shared) ...[
          Text('사다리 게임', style: type(18, bold: true)),
          const Divider(height: 20, color: line),
          gap(6),
          Text('게임 결과', style: type(12, color: muted)),
        ],
        ...heading(
          '팀 배정이 완료됐어요!',
          '${shared ? "참가자 " : ""}$n명이 $t개 팀으로 나뉘었습니다.',
          size: shared ? 24 : 22,
        ),
        if (result.expiresAt case final expiry?) ...[
          gap(6),
          Text(
            '공유 링크 만료일 · ${MaterialLocalizations.of(context).formatMediumDate(expiry)} ${TimeOfDay.fromDateTime(expiry).format(context)}',
            style: type(12, color: muted),
          ),
        ],
        gap(shared ? 12 : 18),
        Row(
          children: [
            stat('$n', '참가자'),
            const SizedBox(width: 10),
            stat('$t', '팀'),
            const SizedBox(width: 10),
            stat(perTeam, '팀당 인원'),
          ],
        ),
        gap(shared ? 18 : 22),
        for (final team in result.teams.entries) card(team.key, team.value),
      ],
    );
  }
}
