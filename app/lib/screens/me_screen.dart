import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rallyloop/data/mock_data.dart';
import 'package:rallyloop/screens/edit_profile_screen.dart';
import 'package:rallyloop/screens/main_shell.dart';
import 'package:rallyloop/theme/app_colors.dart';
import 'package:rallyloop/widgets/app_card.dart';
import 'package:rallyloop/widgets/neon_button.dart';
import 'package:rallyloop/widgets/pill_badge.dart';
import 'package:rallyloop/widgets/profile_avatar.dart';
import 'package:rallyloop/widgets/progress_bar.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<MockData>();
    final user = data.user;
    final stats = data.trainingStats;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Me'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()),
              );
            },
            child: const Text('Edit'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          AppCard(
            child: Row(
              children: [
                ProfileAvatar(user: user, radius: 40),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Age ${user.age} · ${user.grade}',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Doubles: ${user.doublesPosition.label}',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department, color: AppColors.warning, size: 18),
                          const SizedBox(width: 4),
                          Text('${user.streakDays}-day streak', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      PillBadge(label: '${user.questionPoints} question points', tone: PillTone.accent),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Training stats',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Across all sessions',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _MiniStat(label: 'SESSIONS', value: '${stats.totalSessions}')),
                    const SizedBox(width: 8),
                    Expanded(child: _MiniStat(label: 'SWINGS', value: '${stats.totalSwings}')),
                    const SizedBox(width: 8),
                    Expanded(child: _MiniStat(label: 'AVG ACC', value: '${stats.overallAccuracy}%')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _MiniStat(label: 'BEST', value: '${stats.bestAccuracy}%')),
                    const SizedBox(width: 8),
                    Expanded(child: _MiniStat(label: 'AVG TIME', value: '${stats.avgSessionMinutes}m')),
                    const SizedBox(width: 8),
                    Expanded(child: _MiniStat(label: 'TECH', value: '${user.techniqueScore}')),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Swings by stroke', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                for (final stroke in data.strokes) ...[
                  ProgressBar(
                    value: (stats.swingsByStroke[stroke.id] ?? 0) / stats.totalSwings,
                    label: stroke.name,
                    trailing: '${stats.swingsByStroke[stroke.id] ?? 0}',
                    height: 6,
                  ),
                  const SizedBox(height: 10),
                ],
                const Text('Accuracy by stroke', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                for (final stroke in data.strokes) ...[
                  ProgressBar(
                    value: (stats.accuracyByStroke[stroke.id] ?? 0) / 100,
                    label: stroke.name,
                    trailing: '${stats.accuracyByStroke[stroke.id] ?? 0}%',
                    height: 6,
                    color: (stats.accuracyByStroke[stroke.id] ?? 0) >= 80
                        ? AppColors.accent
                        : (stats.accuracyByStroke[stroke.id] ?? 0) >= 70
                            ? AppColors.warning
                            : AppColors.danger,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Questions leaderboard',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        data.openCommunityFeed();
                        context.read<ShellController>().select(3);
                      },
                      child: const Text('Community'),
                    ),
                  ],
                ),
                for (var i = 0; i < data.questionLeaderboard.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(width: 24, child: Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                          child: Text(
                            data.questionLeaderboard[i].name,
                            style: TextStyle(
                              color: data.questionLeaderboard[i].isYou ? AppColors.accent : AppColors.textPrimary,
                              fontWeight: data.questionLeaderboard[i].isYou ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                        ),
                        Text('${data.questionLeaderboard[i].points} pts'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Milestones',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        data.openChallenges();
                        context.read<ShellController>().select(3);
                      },
                      child: const Text('Challenges'),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final badge in data.badges)
                      PillBadge(
                        label: badge.title,
                        tone: badge.unlocked ? PillTone.accent : PillTone.neutral,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sign-in arrives with Firebase in Beta.')),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Sign out', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 12),
          NeonButton(
            label: 'Start training',
            icon: Icons.sports_tennis,
            onPressed: () {
              data.beginTrain();
              context.read<ShellController>().select(1);
            },
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
      ),
    );
  }
}
