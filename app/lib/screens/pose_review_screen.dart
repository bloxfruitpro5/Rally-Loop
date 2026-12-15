import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rallyloop/models/pose_analysis.dart';
import 'package:rallyloop/models/stroke.dart';
import 'package:rallyloop/services/analysis_api.dart';
import 'package:rallyloop/theme/app_colors.dart';
import 'package:rallyloop/widgets/neon_button.dart';
import 'package:rallyloop/widgets/pose_overlay_painter.dart';
import 'package:video_player/video_player.dart';

/// Sends a clip to the analysis server, then plays it with the real skeleton.
class PoseReviewScreen extends StatefulWidget {
  const PoseReviewScreen({super.key, required this.video, required this.stroke, this.api, this.onScored});

  final XFile video;
  final Stroke stroke;

  /// Called once with the server's scores, so the session and Home can update.
  final ValueChanged<ClipScoring>? onScored;

  /// Only passed in by tests.
  final AnalysisApi? api;

  @override
  State<PoseReviewScreen> createState() => _PoseReviewScreenState();
}

class _PoseReviewScreenState extends State<PoseReviewScreen> with SingleTickerProviderStateMixin {
  late final AnalysisApi _api = widget.api ?? AnalysisApi();
  late final Ticker _ticker;
  final _position = ValueNotifier(Duration.zero);

  PoseAnalysis? _analysis;
  String? _error;

  /// Stays null when the device can't play the clip; the skeleton still works.
  VideoPlayerController? _player;
  bool _readingPosition = false;

  @override
  void initState() {
    super.initState();
    // The player only reports its position a few times a second, which is too
    // coarse for a skeleton, so ask for it on every frame while playing.
    _ticker = createTicker((_) => _readPosition());
    _analyze();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _player?.dispose();
    _position.dispose();
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _analyze() async {
    setState(() => _error = null);
    try {
      final analysis = await _api.analyze(widget.video, strokeId: widget.stroke.id);
      if (!mounted) return;
      if (analysis.framesWithPose == 0) {
        setState(() => _error = 'No player found in this clip. Use one with the full body in frame.');
        return;
      }
      final player = await _openPlayer();
      if (!mounted) {
        player?.dispose();
        return;
      }
      setState(() {
        _analysis = analysis;
        _player = player;
      });
      if (analysis.scoring.swings.isNotEmpty) widget.onScored?.call(analysis.scoring);
    } on AnalysisException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      debugPrint('Analysis failed: $e');
      if (mounted) setState(() => _error = 'Something went wrong while analyzing this clip.');
    }
  }

  Future<VideoPlayerController?> _openPlayer() async {
    final path = widget.video.path;
    final player = kIsWeb
        ? VideoPlayerController.networkUrl(Uri.parse(path))
        : VideoPlayerController.file(File(path));
    try {
      await player.initialize();
      player.addListener(_onPlayerChanged);
      return player;
    } catch (e) {
      debugPrint('Video playback unavailable: $e');
      player.dispose();
      return null;
    }
  }

  void _onPlayerChanged() {
    if (!mounted) return;
    final playing = _player?.value.isPlaying ?? false;
    if (playing == _ticker.isActive) return;
    playing ? _ticker.start() : _ticker.stop();
    setState(() {});
  }

  Future<void> _readPosition() async {
    if (_readingPosition) return;
    _readingPosition = true;
    final position = await _player?.position;
    _readingPosition = false;
    if (mounted && position != null && _ticker.isActive) _position.value = position;
  }

  Duration get _duration {
    final video = _player?.value.duration ?? Duration.zero;
    return video > Duration.zero ? video : _analysis!.lastSampleTime;
  }

  Future<void> _togglePlay() async {
    final player = _player!;
    if (player.value.isPlaying) {
      await player.pause();
      return;
    }
    if (_position.value >= _duration - const Duration(milliseconds: 50)) _seek(Duration.zero);
    await player.play();
  }

  void _startScrub(double _) => _player?.pause();

  void _seek(Duration position) {
    _position.value = position;
    _player?.seekTo(position);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Your ${widget.stroke.name.toLowerCase()}'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: _error != null
              ? _buildError(_error!)
              : _analysis == null
                  ? _buildLoading()
                  : _buildResult(_analysis!),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.accent),
          SizedBox(height: 20),
          Text('Analyzing your swing...', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          SizedBox(height: 6),
          Text('This can take a minute for longer clips.', style: TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.danger, size: 40),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            NeonButton(label: 'Try again', onPressed: _analyze),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(PoseAnalysis analysis) {
    final player = _player;
    return Column(
      children: [
        Text(
          'Pose found in ${analysis.framesWithPose} of ${analysis.samples.length} analyzed frames',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        if (player == null)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              "This video can't be played here, so only the skeleton is shown.",
              style: TextStyle(color: AppColors.warning, fontSize: 12),
            ),
          ),
        const SizedBox(height: 10),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: analysis.aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColoredBox(
                  color: AppColors.card,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (player != null) VideoPlayer(player),
                      CustomPaint(
                        painter: PoseOverlayPainter(analysis: analysis, position: _position),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<Duration>(
          valueListenable: _position,
          builder: (context, position, _) => Column(
            children: [
              _buildScrubber(position),
              const SizedBox(height: 8),
              _AngleGrid(angles: analysis.sampleAt(position)?.angles ?? const {}),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: SingleChildScrollView(child: _ScoreCard(scoring: analysis.scoring, onJump: _seek)),
        ),
      ],
    );
  }

  Widget _buildScrubber(Duration position) {
    final player = _player;
    final playing = player?.value.isPlaying ?? false;
    final totalMs = _duration.inMilliseconds;
    return Row(
      children: [
        IconButton(
          tooltip: playing ? 'Pause' : 'Play',
          iconSize: 36,
          color: AppColors.accent,
          icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill),
          onPressed: player == null ? null : _togglePlay,
        ),
        Expanded(
          child: Slider(
            activeColor: AppColors.accent,
            inactiveColor: AppColors.border,
            max: totalMs > 0 ? totalMs.toDouble() : 1,
            value: position.inMilliseconds.clamp(0, totalMs).toDouble(),
            onChangeStart: _startScrub,
            onChanged: (ms) => _seek(Duration(milliseconds: ms.round())),
          ),
        ),
        Text(
          '${_seconds(position)} / ${_seconds(_duration)}',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
      ],
    );
  }

  static String _seconds(Duration value) => '${(value.inMilliseconds / 1000).toStringAsFixed(1)}s';
}

/// Left and right joint angles for the moment on screen.
class _AngleGrid extends StatelessWidget {
  const _AngleGrid({required this.angles});

  final Map<String, double?> angles;

  static const _joints = ['shoulder', 'elbow', 'hip', 'knee'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _row('', [for (final joint in _joints) joint[0].toUpperCase() + joint.substring(1)], header: true),
          for (final side in const ['left', 'right'])
            _row(
              side == 'left' ? 'Left' : 'Right',
              [
                for (final joint in _joints)
                  switch (angles['${side}_$joint']) {
                    final angle? => '${angle.round()}°',
                    null => '–',
                  },
              ],
            ),
        ],
      ),
    );
  }

  Widget _row(String label, List<String> cells, {bool header = false}) {
    const muted = TextStyle(color: AppColors.textMuted, fontSize: 12);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 44, child: Text(label, style: muted)),
          for (final cell in cells)
            Expanded(
              child: Text(
                cell,
                textAlign: TextAlign.center,
                style: header ? muted : const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }
}

/// Match with the pros: score, biggest gap, and the key positions.
class _ScoreCard extends StatefulWidget {
  const _ScoreCard({required this.scoring, required this.onJump});

  final ClipScoring scoring;

  /// Jumps the video to a swing's contact.
  final ValueChanged<Duration> onJump;

  @override
  State<_ScoreCard> createState() => _ScoreCardState();
}

class _ScoreCardState extends State<_ScoreCard> {
  late int _index = widget.scoring.bestSwing ?? 0;
  bool _expanded = false;

  static const _phaseLabels = {'preparation': 'Prep', 'forward': 'Swing', 'follow': 'Finish'};

  @override
  Widget build(BuildContext context) {
    final scoring = widget.scoring;
    final decoration = BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    );
    if (scoring.swings.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: decoration,
        child: Text(
          scoring.reason ?? 'No score for this clip.',
          style: const TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    final swing = scoring.swings[_index.clamp(0, scoring.swings.length - 1)];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${swing.matchPercent}%',
                style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800, fontSize: 28),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('match with the pros', style: TextStyle(color: AppColors.textMuted)),
              ),
              if (scoring.swings.length > 1)
                for (var i = 0; i < scoring.swings.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: ChoiceChip(
                      label: Text('#${i + 1}'),
                      selected: i == _index,
                      onSelected: (_) {
                        setState(() => _index = i);
                        widget.onJump(Duration(milliseconds: scoring.swings[i].contactMs));
                      },
                    ),
                  ),
            ],
          ),
          Row(
            children: [
              for (final entry in swing.phaseScores.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    '${_phaseLabels[entry.key] ?? entry.key} ${entry.value}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
              const Spacer(),
              TextButton(
                onPressed: () => widget.onJump(Duration(milliseconds: swing.contactMs)),
                child: const Text('Show contact'),
              ),
            ],
          ),
          if (swing.deviationTitle != null) ...[
            Text(swing.deviationTitle!, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(swing.deviationDetail ?? '', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ],
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? 'Hide key positions' : 'Show key positions'),
          ),
          if (_expanded)
            for (final m in swing.metrics)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(child: Text(m.label, style: const TextStyle(fontSize: 13))),
                    Text(
                      'You ${_fmt(m.value, m.unit)} · Pro ${_fmt(m.reference, m.unit)}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 30,
                      child: Text(
                        '${m.score}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: m.score >= 80
                              ? AppColors.accent
                              : m.score >= 60
                                  ? AppColors.warning
                                  : AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  static String _fmt(double value, String unit) => '${value.round()}${unit == 'in' ? ' in' : unit}';
}
