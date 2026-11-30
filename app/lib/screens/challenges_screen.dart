import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rallyloop/data/mock_data.dart';
import 'package:rallyloop/models/challenge.dart';
import 'package:rallyloop/theme/app_colors.dart';
import 'package:rallyloop/widgets/app_card.dart';
import 'package:rallyloop/widgets/pill_badge.dart';
import 'package:rallyloop/widgets/progress_bar.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<MockData>();
    final challenge = data.challenge;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(
          children: [
            Text(
              'Week 12',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            PillBadge(label: challenge.timeLeftLabel, tone: PillTone.warning),
          ],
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
                      challenge.title,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                  ),
                  if (challenge.topPercent != null)
                    PillBadge(label: 'Top ${challenge.topPercent}%', tone: PillTone.accent),
                ],
              ),
              const SizedBox(height: 8),
              Text(challenge.description, style: const TextStyle(color: AppColors.textMuted, height: 1.35)),
              const SizedBox(height: 14),
              ProgressBar(
                value: challenge.fraction,
                trailing: '${challenge.progress} / ${challenge.goal}',
                height: 10,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Team leaderboard',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Column(
            children: [
              for (var i = 0; i < data.leaderboard.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.border),
                _LeaderboardRow(rank: i + 1, entry: data.leaderboard[i]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Milestones earned',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < data.badges.length; i++) ...[
              Expanded(
                child: _MilestoneCircle(
                  title: data.badges[i].title,
                  unlocked: data.badges[i].unlocked,
                ),
              ),
              if (i < data.badges.length - 1) const SizedBox(width: 10),
            ],
          ],
        ),
      ],
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.rank, required this.entry});

  final int rank;
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final color = entry.isYou ? AppColors.accent : AppColors.textPrimary;
    final initial = entry.name.isNotEmpty ? entry.name[0] : '?';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text('$rank', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          ),
          CircleAvatar(
            radius: 16,
            backgroundColor: entry.isYou ? AppColors.accent.withValues(alpha: 0.2) : AppColors.border,
            child: Text(initial, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.name,
              style: TextStyle(color: color, fontWeight: entry.isYou ? FontWeight.w800 : FontWeight.w600),
            ),
          ),
          Text('${entry.points}', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _MilestoneCircle extends StatelessWidget {
  const _MilestoneCircle({required this.title, required this.unlocked});

  final String title;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: unlocked ? AppColors.accent.withValues(alpha: 0.14) : AppColors.card,
            border: Border.all(
              color: unlocked ? AppColors.accent : AppColors.border,
              width: 2,
            ),
          ),
          child: Icon(
            unlocked ? Icons.emoji_events : Icons.lock_outline,
            color: unlocked ? AppColors.accent : AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: unlocked ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
