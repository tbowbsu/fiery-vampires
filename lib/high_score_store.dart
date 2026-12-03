import 'package:shared_preferences/shared_preferences.dart';

class HighScoreStore {
  static const _key = 'nightfall_high_score';

  Future<int> load() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getInt(_key) ?? 0;
  }

  Future<int> record(int score) async {
    final preferences = await SharedPreferences.getInstance();
    final highScore = preferences.getInt(_key) ?? 0;
    if (score > highScore) {
      await preferences.setInt(_key, score);
      return score;
    }
    return highScore;
  }
}
