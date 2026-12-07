import 'package:material_ui/material_ui.dart';
import 'package:rallyloop/models/user_profile.dart';
import 'package:rallyloop/theme/app_colors.dart';

IconData avatarIconFor(String id) {
  return switch (id) {
    'bolt' => Icons.bolt,
    'flame' => Icons.local_fire_department,
    'star' => Icons.star,
    'trophy' => Icons.emoji_events,
    'face' => Icons.person,
    _ => Icons.sports_tennis,
  };
}

const premadeAvatarIds = <(String id, String label)>[
  ('tennis', 'Tennis'),
  ('bolt', 'Bolt'),
  ('flame', 'Flame'),
  ('star', 'Star'),
  ('trophy', 'Trophy'),
  ('face', 'Player'),
];

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.user,
    this.radius = 28,
  });

  final UserProfile user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    if (user.hasCustomPhoto) {
      return ClipOval(
        child: Image.memory(
          user.photoBytes!,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.accent.withValues(alpha: 0.18),
      child: Icon(
        avatarIconFor(user.avatarIconId),
        color: AppColors.accent,
        size: radius,
      ),
    );
  }
}
