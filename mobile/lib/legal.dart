import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'game.dart';
import 'ui.dart';

class LegalPage extends StatefulWidget {
  const LegalPage(this.path, this.title, {super.key});
  final String path;
  final String title;

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late Future<String> document = load();

  Future<String> load() async {
    final response = await http
        .get(Uri.parse('$publicSite/${widget.path}?plain=true'))
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200 ||
        response.headers['content-type']?.split(';').first != 'text/plain') {
      throw const FormatException();
    }
    return utf8.decode(response.bodyBytes);
  }

  @override
  Widget build(BuildContext context) => Frame(
    title: widget.title,
    children: [
      FutureBuilder<String>(
        future: document,
        builder: (context, snapshot) {
          if (snapshot.hasData) return SelectableText(snapshot.requireData);
          if (snapshot.hasError) {
            return TextButton(
              onPressed: () => setState(() => document = load()),
              child: const Text('문서를 불러오지 못했어요. 다시 시도하기'),
            );
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    ],
  );
}
