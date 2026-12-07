import 'package:material_ui/material_ui.dart';
import 'package:rallyloop/theme/app_colors.dart';
import 'package:rallyloop/widgets/tennis_figure_painter.dart';

/// Camera-frame placeholder with a mock tennis player and pose overlay.
class PoseFrame extends StatelessWidget {
  const PoseFrame({
    super.key,
    required this.color,
    required this.phase,
    this.role = FigureRole.player,
    this.flipped = false,
    this.timer,
    this.banner,
    this.topLeftLabel,
    this.showPlay = false,
    this.highlightElbow = false,
  });

  final Color color;
  final int phase;
  final FigureRole role;
  final bool flipped;
  final String? timer;
  final String? banner;
  final String? topLeftLabel;
  final bool showPlay;
  final bool highlightElbow;

  @override
  Widget build(BuildContext context) {
    Widget figure = CustomPaint(
      painter: TennisFigurePainter(
        color: color,
        phase: phase,
        role: role,
        highlightElbow: highlightElbow,
      ),
      child: const SizedBox.expand(),
    );
    if (flipped) figure = Transform.flip(flipX: true, child: figure);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft court gradient so the frame feels like a capture surface.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF111827), Color(0xFF0D1117)],
                ),
              ),
            ),
            Padding(
              // Keep the figure clear of the overlaid label, timer and banner.
              padding: EdgeInsets.only(
                top: topLeftLabel != null || timer != null ? 24 : 0,
                bottom: banner != null ? 52 : 0,
              ),
              child: figure,
            ),
            if (topLeftLabel != null)
              Positioned(
                top: 12,
                left: 12,
                child: Text(
                  topLeftLabel!,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            if (timer != null)
              Positioned(
                top: 12,
                right: 12,
                child: PillTimer(label: timer!),
              ),
            if (showPlay)
              const Center(
                child: Icon(Icons.play_circle_fill, color: AppColors.textPrimary, size: 52),
              ),
            if (banner != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.card.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(banner!, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class PillTimer extends StatelessWidget {
  const PillTimer({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.8)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
