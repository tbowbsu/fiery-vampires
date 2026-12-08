import 'package:shared_preferences/shared_preferences.dart';

class HighScoreStore {
  static const _key = 'nightfall_high_score';

  Future<int> load() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getInt(_key) ?? 0;
  }

  static const _gamesKey = 'nightfall_games_played';
  static const _totalKey = 'nightfall_total_score';

  Future<({int highScore, int gamesPlayed, int totalScore})> loadStats() async {
    final preferences = await SharedPreferences.getInstance();
    return (
      highScore: preferences.getInt(_key) ?? 0,
      gamesPlayed: preferences.getInt(_gamesKey) ?? 0,
      totalScore: preferences.getInt(_totalKey) ?? 0,
    );
  }

  Future<int> record(int score) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(
      _gamesKey,
      (preferences.getInt(_gamesKey) ?? 0) + 1,
    );
    await preferences.setInt(
      _totalKey,
      (preferences.getInt(_totalKey) ?? 0) + score,
    );
    final highScore = preferences.getInt(_key) ?? 0;
    if (score > highScore) {
      await preferences.setInt(_key, score);
      return score;
    }
    return highScore;
  }
}
