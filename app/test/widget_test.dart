import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rallyloop/data/mock_data.dart';
import 'package:rallyloop/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('mock seed covers the alpha screens', () {
    final data = MockData();
    expect(data.user.name, 'Maya');
    expect(data.user.streakDays, 12);
    expect(data.user.techniqueScore, 78);
    expect(data.totalSwings, 142);
    expect(data.strokes.map((stroke) => stroke.id), ['fh', 'bh', 'serve', 'return']);
    expect(data.strokes.every((stroke) => stroke.subtype.isNotEmpty), isTrue);
    expect(data.strokeScores.map((score) => score.score), [82, 71, 64, 77]);
    expect(data.pickUp.title, contains('Backhand'));
    expect(data.swings, isNotEmpty);
    expect(data.recentSwings, hasLength(3));
    expect(data.recap.swingCount, 24);
    expect(data.recap.durationLabel, '34 MIN');
    expect(data.recap.matchScores, isNotEmpty);
    expect(data.messages.where((message) => message.fromCoach), isNotEmpty);
    expect(data.posts.first.gradeLabel, contains('G2'));
    expect(data.filteredPosts, isNotEmpty);
    expect(data.leaderboard.where((entry) => entry.isYou), hasLength(1));
    expect(data.questionLeaderboard.where((entry) => entry.isYou), hasLength(1));
    expect(data.badges, isNotEmpty);
    expect(data.challenge.timeLeftLabel, isNotEmpty);
    expect(data.challenge.goal, greaterThan(data.challenge.progress));
  });

  test('community filters and challenges toggle', () {
    final data = MockData();
    expect(data.showChallenges, isFalse);
    expect(data.filteredPosts.every((post) => post.filterTag == 'My team'), isTrue);

    data.selectCommunityFilter('Following');
    expect(data.filteredPosts, hasLength(1));
    expect(data.filteredPosts.first.author, 'Luis M.');

    data.selectCommunityFilter('All strokes');
    expect(data.filteredPosts, hasLength(data.posts.length));

    data.openChallenges();
    expect(data.showChallenges, isTrue);
    data.openCommunityFeed();
    expect(data.showChallenges, isFalse);
  });

  test('train wizard walks choose, record, side-by-side, and recap', () {
    final data = MockData();
    data.beginTrain(strokeId: 'bh');
    expect(data.selectedStroke.name, 'Backhand');
    expect(data.trainStep, 0);

    data.openRecord();
    data.toggleRecord();
    data.cycleSpeed();
    data.toggleFlip();
    expect(data.trainStep, 1);
    expect(data.recordArmed, isTrue);
    expect(data.previewSpeedLabel, '0.5x');
    expect(data.previewFlipped, isTrue);

    data.openReview();
    expect(data.trainStep, 2);
    expect(data.comparisonSwing.strokeId, 'bh');
    expect(data.phaseIndex, 2);

    data.nextSwing();
    expect(data.comparisonSwing.strokeId, 'serve');
    data.selectPhase(0);
    expect(data.selectedStroke.phases[data.phaseIndex].label, 'Ready');

    data.openRecap();
    expect(data.trainStep, 3);
    data.backTrainStep();
    expect(data.trainStep, 2);
  });

  test('scripted coach replies stay grounded in the session', () {
    final data = MockData();
    final before = data.messages.length;
    data.sendCoachMessage('Give me a drill');
    expect(data.messages.length, before + 2);
    expect(data.messages.last.text, data.recap.drill);
  });

  testWidgets('shell switches across the five tabs', (tester) async {
    await tester.pumpWidget(const RallyLoopApp());
    await tester.pump();

    expect(find.text('Hey, Maya'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Pick up where you left off'), findsOneWidget);
    expect(find.text('Technique Score'), findsOneWidget);
    expect(find.text('78/100'), findsOneWidget);

    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a stroke'), findsOneWidget);
    expect(find.text('Forehand'), findsWidgets);
    expect(find.text('SELECTED'), findsOneWidget);

    await tester.tap(find.text('Coach'));
    await tester.pumpAndSettle();
    expect(find.textContaining('elbow keep collapsing'), findsOneWidget);
    expect(find.text('Ask about your technique...'), findsOneWidget);

    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    expect(find.text('Jordan L.'), findsOneWidget);
    expect(find.textContaining('AI SUMMARY'), findsWidgets);
    expect(find.text('Give feedback'), findsWidgets);

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(find.text('42 question points'), findsOneWidget);
    expect(find.text('Questions leaderboard'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('500 SWINGS'), 300);
    expect(find.text('500 SWINGS'), findsOneWidget);
  });

  testWidgets('community opens challenges and returns to feed', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RallyLoopApp());
    await tester.pump();

    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    expect(find.text('Jordan L.'), findsOneWidget);
    expect(find.text('NEW PB'), findsOneWidget);

    await tester.tap(find.text('Challenges').first);
    await tester.pumpAndSettle();
    expect(find.text('Serve Consistency 100'), findsOneWidget);
    expect(find.text('Team leaderboard'), findsOneWidget);
    expect(find.text('Alex P.'), findsOneWidget);
    expect(find.text('Milestones earned'), findsOneWidget);
    expect(find.text('TOP 10% HITTER'), findsOneWidget);

    await tester.tap(find.text('Feed'));
    await tester.pumpAndSettle();
    expect(find.text('Jordan L.'), findsOneWidget);
    expect(find.text('+ Post clip'), findsOneWidget);
  });

  testWidgets('home opens train wizard through recap and coach', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RallyLoopApp());
    await tester.pump();

    await tester.tap(find.text('Start a training session'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a stroke'), findsOneWidget);

    await tester.tap(find.text('Record my attempt →'));
    await tester.pumpAndSettle();
    expect(find.text('Record attempt'), findsOneWidget);

    await tester.tap(find.text('Record'));
    await tester.pump();
    expect(find.text('Full body in frame — 33/33 keypoints'), findsOneWidget);

    await tester.tap(find.text('Review side by side'));
    await tester.pumpAndSettle();
    expect(find.text('Side-by-side'), findsOneWidget);

    await tester.tap(find.textContaining('Finish session'));
    await tester.pumpAndSettle();
    expect(find.text("Today's recap"), findsOneWidget);
    expect(find.text('SESSION COMPLETE'), findsOneWidget);
    expect(find.text('PRIORITY 1'), findsOneWidget);
    expect(find.text('Meet the ball further in front.'), findsOneWidget);
    expect(find.text('Share clip'), findsOneWidget);

    await tester.tap(find.text('Ask Coach'));
    await tester.pumpAndSettle();
    expect(find.text('Grounded in your last 3 sessions.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Why is my contact late?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Why is my contact late?'), findsOneWidget);
    expect(
      find.textContaining('Contact is behind the front hip'),
      findsOneWidget,
    );
  });
}
