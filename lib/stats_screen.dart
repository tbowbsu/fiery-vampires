import 'package:flutter/material.dart';

import 'high_score_store.dart';

class StatsScreen extends StatelessWidget {
  StatsScreen({HighScoreStore? store, super.key})
    : store = store ?? HighScoreStore();

  final HighScoreStore store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101A18),
      appBar: AppBar(
        title: const Text('HIGH SCORES & STATS'),
        backgroundColor: const Color(0xFF1A2420),
      ),
      body: FutureBuilder(
        future: store.loadStats(),
        builder: (context, snapshot) {
          final stats = snapshot.data;
          if (stats == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final average = stats.gamesPlayed == 0
              ? 0
              : (stats.totalScore / stats.gamesPlayed).round();
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _StatTile(
                icon: Icons.emoji_events,
                label: 'HIGH SCORE',
                value: '${stats.highScore}',
              ),
              _StatTile(
                icon: Icons.replay,
                label: 'RUNS ENDED',
                value: '${stats.gamesPlayed}',
              ),
              _StatTile(
                icon: Icons.bar_chart,
                label: 'AVERAGE SCORE',
                value: '$average',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xCC1A2420),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFE7B85C)),
        title: Text(label, style: const TextStyle(letterSpacing: 2)),
        trailing: Text(
          value,
          style: const TextStyle(
            color: Color(0xFFF3E7CE),
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
