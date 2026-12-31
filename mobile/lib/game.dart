import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'app_check.dart';

const sampleNames = ['민수', '지영', '서준', '수진', '현우', '유진', '지훈', '수빈'];
const api = String.fromEnvironment('SADARI_API');
const publicSite = String.fromEnvironment('SADARI_SITE', defaultValue: api);
typedef Teams = Map<String, List<String>>;

class GameResult {
  GameResult(this.teams, {this.id, this.expiresAt});
  final Teams teams;
  final String? id;
  final DateTime? expiresAt;
  int get count => teams.values.fold(0, (sum, list) => sum + list.length);

  factory GameResult.decode(http.Response response) {
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return GameResult(
      {
        for (final row in data['category_results'])
          row['category']['name'] as String: [
            for (final p in row['players']) p['name'] as String,
          ],
      },
      id: data['uuid'],
      expiresAt: DateTime.tryParse(data['expires_at'] ?? '')?.toLocal(),
    );
  }

  static Future<GameResult> create(
    List<String> names,
    List<String> teams,
  ) async {
    if (api.isNotEmpty) {
      final response = await http
          .post(
            Uri.parse('$api/api/v1/games'),
            headers: await gameCreationHeaders(),
            body: jsonEncode({
              'players': [
                for (final name in names) {'name': name},
              ],
              'categories': [
                for (final name in teams) {'name': name},
              ],
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 201) throw Exception('Creation failed');
      return GameResult.decode(response);
    }
    // Standalone preview. Shuffle teams as well so extras do not favor early teams.
    final random = Random.secure();
    final order = [...teams]..shuffle(random);
    final players = [...names]..shuffle(random);
    final result = {for (final team in teams) team: <String>[]};
    for (var i = 0; i < players.length; i++) {
      result[order[i % order.length]]!.add(players[i]);
    }
    return GameResult(result);
  }

  static Future<GameResult> load(String id) async {
    final response = await http
        .get(Uri.parse('$api/api/v1/game-results/${Uri.encodeComponent(id)}'))
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw Exception('Result unavailable');
    return GameResult.decode(response);
  }
}

class Rosters {
  static const _key = 'sadari.rosters.v1';
  static Future<Teams> read() async {
    final prefs = await SharedPreferences.getInstance();
    final data =
        jsonDecode(prefs.getString(_key) ?? '{}') as Map<String, dynamic>;
    return data.map((k, v) => MapEntry(k, List<String>.from(v)));
  }

  static Future<void> write(Teams lists) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, jsonEncode(lists))) {
      throw Exception('Storage failed');
    }
  }
}
