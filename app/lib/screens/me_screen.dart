import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rallyloop/data/mock_data.dart';
import 'package:rallyloop/screens/main_shell.dart';
import 'package:rallyloop/theme/app_colors.dart';
import 'package:rallyloop/widgets/app_card.dart';
import 'package:rallyloop/widgets/neon_button.dart';
import 'package:rallyloop/widgets/pill_badge.dart';
import 'package:rallyloop/widgets/score_ring.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<MockData>();
    final user = data.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Me')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          AppCard(
            child: Row(
              children: [
                ScoreRing(
                  percent: user.techniqueScore / 100,
                  label: '${user.techniqueScore}',
                  radius: 46,
                  caption: '/100',
                ),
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
                      Text(user.grade, style: const TextStyle(color: AppColors.textMuted)),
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
                const SizedBox(height: 4),
                const Text(
                  'Asking Coach or teammates earns points.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 10),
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
                        Text(
                          '${data.questionLeaderboard[i].points} pts',
                          style: TextStyle(
                            color: data.questionLeaderboard[i].isYou ? AppColors.accent : AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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
                const SizedBox(height: 8),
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
