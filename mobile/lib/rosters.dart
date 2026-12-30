import 'package:material_ui/material_ui.dart';

import 'game.dart';
import 'ui.dart';

class RostersPage extends StatefulWidget {
  const RostersPage({super.key});
  @override
  State<RostersPage> createState() => _RostersPageState();
}

class _RostersPageState extends State<RostersPage> {
  late Future<Teams> lists = Rosters.read();
  Future<void> delete(String key) async {
    if (!await confirm(context, '목록을 삭제할까요?', key, '삭제')) return;
    try {
      final all = await Rosters.read();
      all.remove(key);
      await Rosters.write(all);
      if (mounted) setState(() => lists = Rosters.read());
    } catch (_) {
      if (mounted) notice(context, '목록을 삭제하지 못했어요.');
    }
  }

  @override
  Widget build(BuildContext context) => Frame(
    title: '참가자 목록',
    children: [
      ...heading('저장 목록', '불러올 목록을 선택해 주세요.'),
      gap(24),
      FutureBuilder(
        future: lists,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('목록을 불러오지 못했어요.');
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final items = snapshot.requireData;
          if (items.isEmpty) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: box(),
              child: const Text('저장한 목록이 없어요. 게임 결과에서 명단을 저장해 보세요.'),
            );
          }
          return Column(
            children: [
              for (final entry in items.entries)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: box(),
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      title: Text(entry.key, style: type(15, bold: true)),
                      subtitle: Text(
                        '${entry.value.length}명 · ${entry.value.join(" · ")}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => Navigator.pop(context, entry.value),
                      trailing: IconButton(
                        onPressed: () => delete(entry.key),
                        tooltip: '목록 삭제',
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class SavePage extends StatefulWidget {
  const SavePage(this.players, {super.key});
  final List<String> players;
  @override
  State<SavePage> createState() => _SavePageState();
}

class _SavePageState extends State<SavePage> {
  String name = '';
  bool saving = false;
  String? error;
  Future<void> save() async {
    final key = name.trim();
    if (key.isEmpty) {
      setState(() => error = '목록 이름을 입력해 주세요.');
      return;
    }
    setState(() => saving = true);
    try {
      final lists = await Rosters.read();
      if (!mounted) return;
      if (lists.containsKey(key) &&
          !await confirm(
            context,
            '같은 이름의 목록이 있어요',
            '기존 명단을 새 명단으로 바꿀까요?',
            '바꾸기',
          )) {
        return;
      }
      lists[key] = widget.players;
      await Rosters.write(lists);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) notice(context, '저장하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Frame(
    title: '참가자 목록 저장',
    bottom: 26,
    footer: Column(
      children: [
        action('저장하기', saving ? null : save),
        gap(10),
        action(
          '나중에 하기',
          saving ? null : () => Navigator.pop(context),
          color: white,
        ),
      ],
    ),
    children: [
      ...heading(
        '다음에도 이 명단을 사용할까요?',
        '참가자 이름만 저장하고, 다음 게임은 새롭게 시작해요.',
        size: 20,
      ),
      gap(32),
      Container(
        decoration: box(radius: 20),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            badge('참가자 ${widget.players.length}명'),
            gap(14),
            for (var i = 0; i < widget.players.length; i += 4)
              Text(
                widget.players.skip(i).take(4).join(' · '),
                style: type(12).copyWith(height: 1.8),
              ),
          ],
        ),
      ),
      gap(24),
      Text('목록 이름', style: type(13, bold: true)),
      gap(14),
      TextField(
        style: type(14),
        onChanged: (s) => setState(() {
          name = s;
          error = null;
        }),
        decoration: fieldStyle('예) 개발팀, 러닝 크루, 가족 모임', error: error),
      ),
      gap(24),
      Container(
        decoration: box(color: stone),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('기기에 저장됩니다', style: type(12, bold: true)),
            gap(6),
            Text('다른 기기와 자동으로 동기화되지는 않아요.', style: type(10, color: muted)),
          ],
        ),
      ),
    ],
  );
}
