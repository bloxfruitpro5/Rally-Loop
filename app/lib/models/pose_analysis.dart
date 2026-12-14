/// One body point. [x] and [y] run 0 to 1 across the video frame.
class PoseLandmark {
  const PoseLandmark(this.x, this.y, this.visibility);

  final double x;
  final double y;
  final double visibility;
}

/// Pose found at one moment of the clip. Null when nobody was detected.
class PoseSample {
  const PoseSample({required this.timeMs, this.landmarks, this.angles = const {}});

  final int timeMs;
  final List<PoseLandmark>? landmarks;

  /// Joint angles in degrees. A joint is null when it was hidden.
  final Map<String, double?> angles;

  factory PoseSample.fromJson(Map<String, dynamic> json) {
    final points = json['landmarks'] as List?;
    final angles = json['angles'] as Map<String, dynamic>?;
    return PoseSample(
      timeMs: (json['tMs'] as num).toInt(),
      landmarks: points == null
          ? null
          : [
              for (final point in points.cast<List>())
                PoseLandmark(
                  (point[0] as num).toDouble(),
                  (point[1] as num).toDouble(),
                  (point[3] as num).toDouble(),
                ),
            ],
      angles: {
        for (final entry in (angles ?? const <String, dynamic>{}).entries)
          entry.key: (entry.value as num?)?.toDouble(),
      },
    );
  }
}

/// Result of the local server's `POST /analyze`.
class PoseAnalysis {
  const PoseAnalysis({
    required this.videoWidth,
    required this.videoHeight,
    required this.framesWithPose,
    required this.samples,
  });

  final int videoWidth;
  final int videoHeight;
  final int framesWithPose;

  /// In time order.
  final List<PoseSample> samples;

  factory PoseAnalysis.fromJson(Map<String, dynamic> json) {
    final video = json['video'] as Map<String, dynamic>;
    return PoseAnalysis(
      videoWidth: (video['width'] as num).toInt(),
      videoHeight: (video['height'] as num).toInt(),
      framesWithPose: (json['framesWithPose'] as num).toInt(),
      samples: [
        for (final frame in json['frames'] as List)
          PoseSample.fromJson(frame as Map<String, dynamic>),
      ],
    );
  }

  double get aspectRatio =>
      videoWidth > 0 && videoHeight > 0 ? videoWidth / videoHeight : 9 / 16;

  Duration get lastSampleTime =>
      Duration(milliseconds: samples.isEmpty ? 0 : samples.last.timeMs);

  /// The pose at [position]. Points glide between samples so the skeleton keeps
  /// up with the video; angles come from the nearest sample. Null once the
  /// video has run past the analyzed part.
  PoseSample? sampleAt(Duration position) {
    if (samples.isEmpty) return null;
    final ms = position.inMilliseconds;
    if (ms <= samples.first.timeMs) return samples.first;
    if (ms >= samples.last.timeMs) {
      return ms - samples.last.timeMs <= 250 ? samples.last : null;
    }

    var low = 0;
    var high = samples.length - 1;
    while (high - low > 1) {
      final mid = (low + high) ~/ 2;
      if (samples[mid].timeMs <= ms) {
        low = mid;
      } else {
        high = mid;
      }
    }
    final before = samples[low];
    final after = samples[high];
    final t = (ms - before.timeMs) / (after.timeMs - before.timeMs);
    final nearest = t < 0.5 ? before : after;
    final a = before.landmarks;
    final b = after.landmarks;
    if (a == null || b == null) return nearest;
    return PoseSample(
      timeMs: ms,
      angles: nearest.angles,
      landmarks: [
        for (var i = 0; i < a.length; i++)
          PoseLandmark(
            a[i].x + (b[i].x - a[i].x) * t,
            a[i].y + (b[i].y - a[i].y) * t,
            a[i].visibility + (b[i].visibility - a[i].visibility) * t,
          ),
      ],
    );
  }
}
