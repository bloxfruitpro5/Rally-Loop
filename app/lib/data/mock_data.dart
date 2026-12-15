import 'package:flutter/foundation.dart';
import 'package:rallyloop/models/challenge.dart';
import 'package:rallyloop/models/coach_message.dart';
import 'package:rallyloop/models/community_post.dart';
import 'package:rallyloop/models/pick_up_session.dart';
import 'package:rallyloop/models/pose_analysis.dart';
import 'package:rallyloop/models/session_recap.dart';
import 'package:rallyloop/models/stroke.dart';
import 'package:rallyloop/models/swing.dart';
import 'package:rallyloop/models/user_profile.dart';

const _phases = [
  StrokePhase(id: 'ready', label: 'Ready'),
  StrokePhase(id: 'backswing', label: 'Backswing'),
  StrokePhase(id: 'contact', label: 'Contact'),
  StrokePhase(id: 'follow', label: 'Follow-through'),
];

/// Alpha seed. Screens read this until Firebase lands in Beta.
class MockData extends ChangeNotifier {
  UserProfile user = UserProfile(
    name: 'Maya',
    age: 16,
    grade: 'Varsity',
    doublesPosition: DoublesPosition.ad,
    streakDays: 12,
    questionPoints: 42,
    techniqueScore: 78,
    avatarIconId: 'tennis',
  );

  final TrainingStats trainingStats = const TrainingStats(
    totalSessions: 18,
    totalSwings: 142,
    overallAccuracy: 78,
    bestAccuracy: 94,
    avgSessionMinutes: 34,
    swingsByStroke: {
      'fh': 52,
      'bh': 38,
      'serve': 29,
      'return': 23,
    },
    accuracyByStroke: {
      'fh': 82,
      'bh': 71,
      'serve': 64,
      'return': 77,
    },
  );

  final List<Stroke> strokes = const [
    Stroke(
      id: 'fh',
      name: 'Forehand',
      shortLabel: 'Forehand',
      subtype: 'Topspin - open stance',
      phases: _phases,
    ),
    Stroke(
      id: 'bh',
      name: 'Backhand',
      shortLabel: 'Backhand',
      subtype: 'Two-handed',
      phases: _phases,
    ),
    Stroke(
      id: 'serve',
      name: 'Serve',
      shortLabel: 'Serve',
      subtype: 'Flat - trophy pose',
      phases: _phases,
    ),
    Stroke(
      id: 'return',
      name: 'Return',
      shortLabel: 'Return',
      subtype: 'Block - compact',
      phases: _phases,
    ),
  ];

  /// Per-stroke match scores on Home. Seed values until a stroke is scored.
  List<StrokeScore> strokeScores = const [
    StrokeScore(strokeId: 'fh', shortLabel: 'Forehand', score: 82),
    StrokeScore(strokeId: 'bh', shortLabel: 'Backhand', score: 71),
    StrokeScore(strokeId: 'serve', shortLabel: 'Serve', score: 64),
    StrokeScore(strokeId: 'return', shortLabel: 'Return', score: 77),
  ];

  final PickUpSession pickUp = const PickUpSession(
    strokeId: 'bh',
    title: 'Backhand - Two-handed',
    lastFix: 'Last fix: rotate shoulders earlier.',
  );

  /// Current training session swings (shown on Home + side-by-side lineup).
  final List<Swing> swings = [
    Swing(
      id: 'sw-1',
      strokeId: 'fh',
      matchPercent: 91,
      recordedAt: DateTime(2026, 11, 30, 15, 10),
      largestDeviation: 'Late contact',
      largestDeviationDetail: 'elbow collapse',
      metrics: const [
        JointMetric(joint: 'Elbow extension', deltaDegrees: -24),
        JointMetric(joint: 'Hip-shoulder separation', deltaDegrees: 3),
        JointMetric(joint: 'Knee flexion at contact', deltaDegrees: 11),
        JointMetric(joint: 'Contact point (vs hip)', deltaDegrees: -2, unit: 'in'),
      ],
    ),
    Swing(
      id: 'sw-2',
      strokeId: 'fh',
      matchPercent: 84,
      recordedAt: DateTime(2026, 11, 30, 15, 12),
      largestDeviation: 'Open racquet face',
      largestDeviationDetail: 'face opens 9° through contact',
      metrics: const [
        JointMetric(joint: 'Wrist', deltaDegrees: 9),
        JointMetric(joint: 'Elbow', deltaDegrees: -8),
      ],
    ),
    Swing(
      id: 'sw-3',
      strokeId: 'bh',
      matchPercent: 78,
      recordedAt: DateTime(2026, 11, 30, 15, 15),
      largestDeviation: 'Short backswing',
      largestDeviationDetail: 'The backhand takeback stops short of the reference.',
      metrics: const [
        JointMetric(joint: 'Elbow', deltaDegrees: -14),
        JointMetric(joint: 'Wrist', deltaDegrees: 5),
        JointMetric(joint: 'Shoulder', deltaDegrees: -9),
      ],
    ),
    Swing(
      id: 'sw-4',
      strokeId: 'bh',
      matchPercent: 81,
      recordedAt: DateTime(2026, 11, 30, 15, 17),
      largestDeviation: 'Early hip open',
      largestDeviationDetail: 'hips open before the shoulders finish turning',
      metrics: const [
        JointMetric(joint: 'Hip', deltaDegrees: 12),
        JointMetric(joint: 'Shoulder', deltaDegrees: -6),
      ],
    ),
    Swing(
      id: 'sw-5',
      strokeId: 'serve',
      matchPercent: 72,
      recordedAt: DateTime(2026, 11, 30, 15, 20),
      largestDeviation: 'Toss too far forward',
      largestDeviationDetail: 'Trophy pose is closed and the toss lands in front of the front foot.',
      metrics: const [
        JointMetric(joint: 'Shoulder', deltaDegrees: -21),
        JointMetric(joint: 'Elbow', deltaDegrees: 11),
        JointMetric(joint: 'Knee', deltaDegrees: 8),
      ],
    ),
    Swing(
      id: 'sw-6',
      strokeId: 'return',
      matchPercent: 82,
      recordedAt: DateTime(2026, 11, 30, 15, 23),
      largestDeviation: 'Split step late',
      largestDeviationDetail: 'The split step lands after the opponent’s contact.',
      metrics: const [
        JointMetric(joint: 'Knee', deltaDegrees: 9),
        JointMetric(joint: 'Hip', deltaDegrees: 7),
      ],
    ),
  ];

  final SessionRecap recap = const SessionRecap(
    swingCount: 24,
    avgMatch: 76,
    bestMatch: 91,
    durationLabel: '34 MIN',
    priorityFix: 'Meet the ball further in front.',
    priorityDetail:
        'Your contact point sits about 6 in behind the front hip. The reference meets the ball about 8 in ahead.',
    drill: 'Shadow 10 forehands and freeze at contact with a cone in front of your front hip, then hit 20 live feeds.',
    improvementLabel: '+15% BY SWING 24',
    matchScores: [62, 65, 68, 71, 70, 74, 76, 79, 81, 78, 83, 85, 84, 88, 86, 89, 87, 90, 88, 91, 89, 90, 91, 91],
  );

  final List<CoachMessage> messages = [
    const CoachMessage(
      id: 'c-1',
      fromCoach: false,
      text: 'Why does my elbow keep collapsing on my forehand?',
    ),
    const CoachMessage(
      id: 'c-2',
      fromCoach: true,
      strokeId: 'fh',
      text:
          'It’s a timing issue. On 19 of 24 swings today you made contact behind your front hip. Elbow fold hit 92° vs the 112° reference on swings 8, 14, and 17.',
    ),
    const CoachMessage(
      id: 'c-3',
      fromCoach: false,
      text: 'What should it feel like when it’s right?',
    ),
    const CoachMessage(
      id: 'c-4',
      fromCoach: true,
      strokeId: 'fh',
      text:
          'Two cues, in order:\n1) Turn as the ball leaves the strings.\n2) Feel contact ahead of the front hip.',
    ),
  ];

  final List<String> suggestionChips = const [
    'Compare to last week',
    'Show me swing 14',
    'Give me a drill',
  ];

  final List<String> communityFilters = const ['My team', 'Following', 'All strokes'];

  final List<CommunityPost> posts = const [
    CommunityPost(
      id: 'p-1',
      author: 'Jordan L.',
      gradeLabel: 'G2 - 71',
      strokeId: 'serve',
      caption: 'Second serve toss still drifting.',
      aiSummary:
          'Teammates agree on two things: the toss drifts behind your head, and your legs are already straight before contact.',
      feedbackCount: 7,
      likeCount: 12,
      filterTag: 'My team',
    ),
    CommunityPost(
      id: 'p-2',
      author: 'Sam R.',
      gradeLabel: 'G1 - 88',
      strokeId: 'fh',
      caption: 'Open-stance forehand from the alley.',
      aiSummary: 'Peers praise the unit turn; a few still want the finish higher over the shoulder.',
      feedbackCount: 3,
      likeCount: 18,
      filterTag: 'My team',
      isPersonalBest: true,
    ),
    CommunityPost(
      id: 'p-3',
      author: 'Priya S.',
      gradeLabel: 'G1 - 84',
      strokeId: 'fh',
      caption: 'Forehand still flying long. Where am I late?',
      aiSummary: 'Replies agree the contact is late and the follow-through wraps too early.',
      feedbackCount: 4,
      likeCount: 9,
      filterTag: 'All strokes',
    ),
    CommunityPost(
      id: 'p-4',
      author: 'Luis M.',
      gradeLabel: 'G3 - 66',
      strokeId: 'bh',
      caption: 'Two-handed backhand, looking for spacing cues.',
      aiSummary: 'Feedback says the non-dominant hand is pulling off the racquet early.',
      feedbackCount: 6,
      likeCount: 5,
      filterTag: 'Following',
    ),
  ];

  final Challenge challenge = const Challenge(
    id: 'weekly-serve',
    title: 'Serve Consistency 100',
    description: 'Land 100 serves with a toss deviation under 8 in.',
    progress: 68,
    goal: 100,
    unit: 'serves',
    timeLeftLabel: '3d 04h left',
    topPercent: 18,
  );

  final List<LeaderboardEntry> leaderboard = const [
    LeaderboardEntry(name: 'Alex P.', points: 100, isYou: false),
    LeaderboardEntry(name: 'Sam R.', points: 94, isYou: false),
    LeaderboardEntry(name: 'You', points: 68, isYou: true),
    LeaderboardEntry(name: 'Jordan L.', points: 63, isYou: false),
  ];

  /// Question-ask leaderboard for Me / Community social proof.
  final List<LeaderboardEntry> questionLeaderboard = const [
    LeaderboardEntry(name: 'Priya S.', points: 61, isYou: false),
    LeaderboardEntry(name: 'Maya', points: 42, isYou: true),
    LeaderboardEntry(name: 'Jordan L.', points: 37, isYou: false),
    LeaderboardEntry(name: 'Luis M.', points: 29, isYou: false),
  ];

  final List<MilestoneBadge> badges = const [
    MilestoneBadge(title: '500 SWINGS', unlocked: true),
    MilestoneBadge(title: '10-DAY STREAK', unlocked: true),
    MilestoneBadge(title: 'TOP 10% HITTER', unlocked: false),
  ];

  String communityFilter = 'My team';
  bool showChallenges = false;

  /// Train wizard selection. Steps: 0 choose, 1 record, 2 side-by-side, 3 recap.
  String selectedStrokeId = 'fh';
  int trainStep = 0;
  int phaseIndex = 0;
  int? focusSwingIndex;
  bool recordArmed = false;
  double previewSpeed = 1;
  bool previewFlipped = false;

  /// When true, recap shows one swing; otherwise the full session.
  bool recapIsSwingScoped = false;

  static const previewSpeeds = [1.0, 0.5, 0.25];

  int _localId = 0;

  /// True once a swing scored by the analysis server is in the session.
  bool _hasScoredSwings = false;

  Stroke get selectedStroke => strokeById(selectedStrokeId);

  int get totalSwings => trainingStats.totalSwings;

  /// All swings from the current training session.
  List<Swing> get sessionSwings => List.unmodifiable(swings);

  int get focusedSwingNumber {
    final index = focusSwingIndex ?? 0;
    return index.clamp(0, swings.isEmpty ? 0 : swings.length - 1) + 1;
  }

  List<CommunityPost> get filteredPosts {
    if (communityFilter == 'All strokes') return posts;
    return posts.where((post) => post.filterTag == communityFilter).toList();
  }

  Swing get comparisonSwing {
    final index = focusSwingIndex;
    if (index != null && index >= 0 && index < swings.length) return swings[index];
    return swings.firstWhere(
      (swing) => swing.strokeId == selectedStrokeId,
      orElse: () => swings.first,
    );
  }

  String get previewSpeedLabel {
    if (previewSpeed == 0.5) return '0.5x';
    if (previewSpeed == 0.25) return '0.25x';
    return '1x';
  }

  Stroke strokeById(String id) {
    return strokes.firstWhere((stroke) => stroke.id == id);
  }

  void selectStroke(String id) {
    if (selectedStrokeId == id) return;
    selectedStrokeId = id;
    phaseIndex = 0;
    notifyListeners();
  }

  void beginTrain({String? strokeId}) {
    if (strokeId != null) selectedStrokeId = strokeId;
    trainStep = 0;
    phaseIndex = 0;
    focusSwingIndex = null;
    recordArmed = false;
    previewSpeed = 1;
    previewFlipped = false;
    notifyListeners();
  }

  void openRecord() {
    trainStep = 1;
    phaseIndex = 0;
    recordArmed = false;
    notifyListeners();
  }

  void toggleRecord() {
    recordArmed = !recordArmed;
    notifyListeners();
  }

  void cycleSpeed() {
    final current = previewSpeeds.indexOf(previewSpeed);
    previewSpeed = previewSpeeds[(current + 1) % previewSpeeds.length];
    notifyListeners();
  }

  void toggleFlip() {
    previewFlipped = !previewFlipped;
    notifyListeners();
  }

  void openReview() {
    trainStep = 2;
    phaseIndex = 2;
    final index = swings.indexWhere((swing) => swing.strokeId == selectedStrokeId);
    focusSwingIndex = index < 0 ? 0 : index;
    notifyListeners();
  }

  void openComparison(String swingId) {
    final index = swings.indexWhere((swing) => swing.id == swingId);
    if (index < 0) return;
    focusSwingIndex = index;
    selectedStrokeId = swings[index].strokeId;
    trainStep = 2;
    phaseIndex = 2;
    notifyListeners();
  }

  void backTrainStep() {
    if (trainStep == 0) return;
    trainStep -= 1;
    notifyListeners();
  }

  void selectPhase(int index) {
    phaseIndex = index.clamp(0, selectedStroke.phases.length - 1);
    notifyListeners();
  }

  void selectSwingAt(int index) {
    if (swings.isEmpty) return;
    final clamped = index.clamp(0, swings.length - 1);
    focusSwingIndex = clamped;
    selectedStrokeId = swings[clamped].strokeId;
    phaseIndex = 2;
    notifyListeners();
  }

  void openSessionRecap() {
    recapIsSwingScoped = false;
    trainStep = 3;
    notifyListeners();
  }

  void openSwingRecap({String? swingId}) {
    if (swingId != null) {
      final index = swings.indexWhere((swing) => swing.id == swingId);
      if (index >= 0) {
        focusSwingIndex = index;
        selectedStrokeId = swings[index].strokeId;
      }
    }
    recapIsSwingScoped = true;
    trainStep = 3;
    notifyListeners();
  }

  /// Kept for older call sites; opens the full session recap.
  void openRecap() => openSessionRecap();

  void updateProfile({
    String? name,
    int? age,
    DoublesPosition? doublesPosition,
    String? avatarIconId,
    Uint8List? photoBytes,
    bool clearPhoto = false,
  }) {
    if (name != null) user.name = name.trim().isEmpty ? user.name : name.trim();
    if (age != null) user.age = age.clamp(8, 99);
    if (doublesPosition != null) user.doublesPosition = doublesPosition;
    if (avatarIconId != null) {
      user.avatarIconId = avatarIconId;
      user.photoBytes = null;
    }
    if (clearPhoto) user.photoBytes = null;
    if (photoBytes != null) {
      user.photoBytes = photoBytes;
    }
    notifyListeners();
  }

  /// Adds the swings the server scored to this session and refreshes the Home
  /// scores. The first scored swing replaces the sample session swings.
  void addScoredSwings(String strokeId, ClipScoring scoring) {
    if (scoring.swings.isEmpty) return;
    if (!_hasScoredSwings) {
      swings.clear();
      focusSwingIndex = null;
      _hasScoredSwings = true;
    }
    final now = DateTime.now();
    for (final scored in scoring.swings) {
      swings.add(
        Swing(
          id: 'scored-${_localId++}',
          strokeId: strokeId,
          matchPercent: scored.matchPercent,
          recordedAt: now,
          largestDeviation: scored.deviationTitle ?? 'Close to the pros',
          largestDeviationDetail: scored.deviationDetail ?? 'No big gaps from the pro reference on this swing.',
          metrics: [
            for (final m in scored.metrics)
              JointMetric(joint: m.label, deltaDegrees: m.delta.round(), unit: m.unit),
          ],
        ),
      );
    }

    final forStroke = [for (final s in swings) if (s.strokeId == strokeId) s.matchPercent];
    final average = (forStroke.reduce((a, b) => a + b) / forStroke.length).round();
    strokeScores = [
      for (final score in strokeScores)
        score.strokeId == strokeId
            ? StrokeScore(strokeId: score.strokeId, shortLabel: score.shortLabel, score: average)
            : score,
    ];
    user.techniqueScore =
        (strokeScores.map((s) => s.score).reduce((a, b) => a + b) / strokeScores.length).round();
    notifyListeners();
  }

  void selectCommunityFilter(String filter) {
    if (communityFilter == filter) return;
    communityFilter = filter;
    notifyListeners();
  }

  void openCommunityFeed() {
    if (!showChallenges) return;
    showChallenges = false;
    notifyListeners();
  }

  void openChallenges() {
    if (showChallenges) return;
    showChallenges = true;
    notifyListeners();
  }

  /// Scripted coach reply used until the OpenAI endpoint exists.
  void sendCoachMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _localId += 1;
    messages.add(CoachMessage(id: 'local-u-$_localId', fromCoach: false, text: trimmed));
    messages.add(
      CoachMessage(
        id: 'local-c-$_localId',
        fromCoach: true,
        strokeId: selectedStrokeId,
        text: _cannedReply(trimmed),
      ),
    );
    notifyListeners();
  }

  String _cannedReply(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('drill')) {
      return recap.drill;
    }
    if (lower.contains('week') || lower.contains('compare')) {
      return 'Versus last week your average is up 6 points. Forehand contact is still the priority.';
    }
    if (lower.contains('14') || lower.contains('swing')) {
      return 'Swing 14: contact was 2.4 in behind the front hip and elbow extension was -24°.';
    }
    if (lower.contains('contact') || lower.contains('late') || lower.contains('elbow')) {
      return 'Contact is behind the front hip on most forehands. Meet the ball further in front and keep the elbow firm.';
    }
    return 'Start with this: ${recap.priorityFix}';
  }
}
