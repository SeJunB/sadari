import 'package:material_ui/material_ui.dart';

import 'game.dart';
import 'results.dart';
import 'rosters.dart';
import 'ui.dart';

class ParticipantsPage extends StatelessWidget {
  const ParticipantsPage({super.key, this.initialNames});
  final List<String>? initialNames;
  @override
  Widget build(BuildContext context) =>
      _Editor(initial: initialNames ?? const ['']);
}

// Both steps edit a list of unique names. Only the team step has a roster.
class _Editor extends StatefulWidget {
  const _Editor({required this.initial, this.players});
  final List<String> initial;
  final List<String>? players;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final scroll = ScrollController();
  final fields = <TextEditingController>[];
  bool busy = false;
  bool validate = false;
  bool get teams => widget.players != null;
  int get count => fields.length;
  List<String> get names => fields.map((c) => c.text.trim()).toList();

  @override
  void initState() {
    super.initState();
    for (final name in widget.initial) {
      fields.add(TextEditingController(text: name));
    }
  }

  @override
  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  void remove(int i) {
    FocusScope.of(context).unfocus();
    final field = fields[i];
    setState(() => fields.removeAt(i));
    field.dispose();
  }

  void add() {
    if (api.isNotEmpty && count >= 200) {
      notice(context, '최대 200개까지 추가할 수 있어요.');
      return;
    }
    String name = '';
    if (teams) {
      if (count >= widget.players!.length) {
        notice(context, '참가자 수보다 많은 팀을 만들 수 없어요.');
        return;
      }
      final used = names.toSet();
      var n = 0;
      do {
        name = n < 26 ? '${String.fromCharCode(65 + n)}팀' : '${n + 1}팀';
        n++;
      } while (used.contains(name));
    }
    setState(() => fields.add(TextEditingController(text: name)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> load() async {
    final list = await open<List<String>>(context, const RostersPage());
    if (!mounted || list == null) return;
    if (names.any((s) => s.isNotEmpty) &&
        !await confirm(
          context,
          '목록을 불러올까요?',
          '입력한 참가자를 저장된 명단으로 바꿉니다.',
          '불러오기',
        )) {
      return;
    }
    if (!mounted) return;
    for (final c in fields) {
      c.dispose();
    }
    setState(() {
      validate = false;
      fields
        ..clear()
        ..addAll(list.map((s) => TextEditingController(text: s)));
    });
  }

  Future<void> next() async {
    FocusScope.of(context).unfocus();
    final values = names;
    if (api.isNotEmpty &&
        (values.length > 200 || values.any((v) => v.runes.length > 64))) {
      notice(context, '참가자와 팀은 각각 최대 200개, 이름은 64자까지 가능해요.');
      return;
    }
    if (values.contains('') || values.toSet().length != values.length) {
      setState(() => validate = true);
      notice(context, '비어 있거나 중복된 이름을 확인해 주세요.');
      return;
    }
    if (!teams) {
      await open(
        context,
        _Editor(
          initial: const ['A팀', 'B팀', 'C팀'].take(count).toList(),
          players: values,
        ),
      );
      return;
    }
    final players = widget.players!;
    if (players.length % count != 0 &&
        !await confirm(
          context,
          '팀별 인원이 달라요',
          '참가자 수가 나누어떨어지지 않아 무작위로 선택한 팀에 한 명씩 더 배정돼요.',
          '계속하기',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      final result = await GameResult.create(players, values);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => ResultsPage(result: result, players: players),
        ),
        (route) => route.isFirst,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      notice(context, '팀을 만들지 못했어요. 연결을 확인해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final values = names;
    final seen = <String>{};
    final duplicates = values.where((s) => !seen.add(s)).toSet();
    final total = widget.players?.length ?? 0;
    final size = count == 0 ? 0 : total ~/ count;
    final extra = count == 0 ? 0 : total % count;
    final label = teams ? '팀' : '참가자';
    Widget row(int i) {
      final name = values[i];
      final error = name.isEmpty
          ? (validate ? '이름을 입력해 주세요.' : null)
          : duplicates.contains(name)
          ? '이미 추가한 이름이에요.'
          : null;
      return Padding(
        key: ObjectKey(fields[i]),
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: fields[i],
          autocorrect: false,
          style: type(14),
          onChanged: (_) => setState(() {}),
          decoration: fieldStyle(
            '$label 이름',
            error: error,
            leading: teams
                ? Padding(
                    padding: const EdgeInsets.only(left: 14, right: 14),
                    child: CircleAvatar(
                      radius: 15,
                      backgroundColor: stone,
                      child: Text('${i + 1}', style: type(11, bold: true)),
                    ),
                  )
                : null,
            trailing: IconButton(
              tooltip: '${name.isEmpty ? label : name} 삭제',
              icon: const Icon(Icons.close, size: 15, color: muted),
              onPressed: teams && count == 1 ? null : () => remove(i),
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: !busy,
      child: AbsorbPointer(
        absorbing: busy,
        child: Frame(
          controller: scroll,
          title: teams ? '팀 설정' : '참가자 입력',
          trailing: teams
              ? null
              : TextButton(
                  onPressed: load,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerRight,
                  ),
                  child: Text('저장 목록', style: type(12, color: muted)),
                ),
          footer: action(
            busy
                ? '팀을 나누는 중…'
                : teams
                ? '사다리 만들기'
                : '다음 단계',
            count == 0 || busy ? null : next,
          ),
          children: [
            if (!teams) ...[
              ...heading('참가자를 입력해주세요', '함께 사다리를 탈 사람들의 이름을 적어주세요.'),
              gap(20),
              Align(
                alignment: Alignment.centerLeft,
                child: badge(
                  '참가자 ${values.where((s) => s.isNotEmpty).length}명',
                ),
              ),
              gap(14),
            ] else ...[
              ...heading('팀을 설정해주세요', '팀 수와 팀 이름을 정할 수 있어요.'),
              if (api.isNotEmpty) ...[
                gap(12),
                const Text(
                  '참가자와 팀 이름은 서버에 7일간 저장돼요. 링크가 있는 누구나 결과를 볼 수 있으니 동의를 받고 별명을 사용해 주세요.',
                ),
              ],
              gap(34),
              Text('팀 개수', style: type(13, bold: true)),
              gap(12),
              Container(
                height: 65,
                decoration: box(border: true),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: '팀 줄이기',
                      onPressed: count > 1 ? () => remove(count - 1) : null,
                      icon: const Icon(Icons.remove, color: muted),
                    ),
                    Text('$count팀', style: type(21, bold: true)),
                    IconButton(
                      tooltip: '팀 늘리기',
                      onPressed: count < total ? add : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              gap(24),
              Text('팀 이름', style: type(13, bold: true)),
              gap(12),
            ],
            for (int i = 0; i < count; i++) row(i),
            gap(teams ? 10 : 14),
            action(
              '＋ $label 추가',
              teams && count >= total ? null : add,
              color: stone,
            ),
            if (teams) ...[
              gap(22),
              Container(
                decoration: box(color: mint),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('예상 팀 배정', style: type(13, bold: true)),
                    gap(9),
                    Text(
                      '참가자 $total명 · $count팀',
                      style: type(11, color: muted),
                    ),
                    gap(10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (int i = 0; i < count; i++)
                          Text(
                            '${values[i].isEmpty ? "팀 ${i + 1}" : values[i]} ${size + (i < extra ? 1 : 0)}명',
                            style: type(12, bold: true),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
