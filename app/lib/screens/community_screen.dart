import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rallyloop/data/mock_data.dart';
import 'package:rallyloop/models/community_post.dart';
import 'package:rallyloop/screens/challenges_screen.dart';
import 'package:rallyloop/theme/app_colors.dart';
import 'package:rallyloop/widgets/app_card.dart';
import 'package:rallyloop/widgets/pill_badge.dart';
import 'package:rallyloop/widgets/pose_frame.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<MockData>();
    return Scaffold(
      appBar: AppBar(
        leading: data.showChallenges
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: data.openCommunityFeed,
              )
            : null,
        title: Text(data.showChallenges ? 'Challenges' : 'Community'),
        actions: [
          if (!data.showChallenges) ...[
            TextButton(
              onPressed: data.openChallenges,
              child: const Text('Challenges'),
            ),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Posting clips lands in Golden.')),
                );
              },
              child: const Text('+ Post clip'),
            ),
          ],
        ],
      ),
      body: data.showChallenges ? const ChallengesScreen() : const _CommunityFeed(),
    );
  }
}

class _CommunityFeed extends StatelessWidget {
  const _CommunityFeed();

  @override
  Widget build(BuildContext context) {
    final data = context.watch<MockData>();
    final posts = data.filteredPosts;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filter in data.communityFilters) ...[
                FilterChip(
                  label: Text(filter),
                  selected: data.communityFilter == filter,
                  onSelected: (_) => data.selectCommunityFilter(filter),
                  selectedColor: AppColors.accent.withValues(alpha: 0.2),
                  checkmarkColor: AppColors.accent,
                  labelStyle: TextStyle(
                    color: data.communityFilter == filter ? AppColors.accent : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: data.communityFilter == filter ? AppColors.accent : AppColors.border,
                  ),
                  backgroundColor: AppColors.card,
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (posts.isEmpty)
          const AppCard(
            child: Text(
              'No clips in this filter yet.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          for (final post in posts) ...[
            _PostCard(post: post),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.post});

  final CommunityPost post;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.border,
                child: Text(
                  post.author[0],
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.author, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(post.gradeLabel, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              ),
              if (post.isPersonalBest) const PillBadge(label: 'NEW PB', tone: PillTone.accent),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 16 / 9,
            child: PoseFrame(
              color: AppColors.accent,
              phase: post.strokeId == 'serve' ? 1 : 2,
              showPlay: true,
              topLeftLabel: post.strokeId.toUpperCase(),
            ),
          ),
          const SizedBox(height: 12),
          Text(post.caption, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.aiSummaryBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.aiSummaryBorder.withValues(alpha: 0.7)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI SUMMARY · ${post.feedbackCount} REPLIES',
                    style: const TextStyle(
                      color: AppColors.aiSummaryBorder,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(post.aiSummary, style: const TextStyle(height: 1.35)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.favorite_border, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text('${post.likeCount}', style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(width: 14),
              const Icon(Icons.chat_bubble_outline, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text('${post.feedbackCount}', style: const TextStyle(color: AppColors.textMuted)),
              const Spacer(),
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Feedback for ${post.author} lands in Golden.')),
                  );
                },
                child: const Text('Give feedback'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
