import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rallyloop/data/mock_data.dart';
import 'package:rallyloop/main.dart';
import 'package:rallyloop/models/user_profile.dart';
import 'package:rallyloop/widgets/pose_frame.dart';
import 'package:rallyloop/widgets/tennis_figure_painter.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('mock seed covers the alpha screens', () {
    final data = MockData();
    expect(data.user.name, 'Maya');
    expect(data.user.age, 16);
    expect(data.user.doublesPosition, DoublesPosition.ad);
    expect(data.user.streakDays, 12);
    expect(data.user.techniqueScore, 78);
    expect(data.totalSwings, 142);
    expect(data.trainingStats.swingsByStroke.length, 4);
    expect(data.strokes.map((stroke) => stroke.id), ['fh', 'bh', 'serve', 'return']);
    expect(data.sessionSwings.length, greaterThanOrEqualTo(4));
    expect(data.recap.swingCount, 24);
    expect(data.posts.first.gradeLabel, contains('G2'));
    expect(data.leaderboard.where((entry) => entry.isYou), hasLength(1));
  });

  test('profile edits update mock user', () {
    final data = MockData();
    data.updateProfile(name: 'Maya Chen', age: 17, doublesPosition: DoublesPosition.deuce, avatarIconId: 'star');
    expect(data.user.name, 'Maya Chen');
    expect(data.user.age, 17);
    expect(data.user.doublesPosition, DoublesPosition.deuce);
    expect(data.user.avatarIconId, 'star');
    expect(data.user.hasCustomPhoto, isFalse);
  });

  test('community filters and challenges toggle', () {
    final data = MockData();
    expect(data.showChallenges, isFalse);
    data.selectCommunityFilter('Following');
    expect(data.filteredPosts, hasLength(1));
    data.openChallenges();
    expect(data.showChallenges, isTrue);
    data.openCommunityFeed();
    expect(data.showChallenges, isFalse);
  });

  test('train wizard and swing lineup selection', () {
    final data = MockData();
    data.beginTrain(strokeId: 'bh');
    data.openRecord();
    data.openReview();
    expect(data.trainStep, 2);
    expect(data.comparisonSwing.strokeId, 'bh');

    data.selectSwingAt(0);
    expect(data.focusedSwingNumber, 1);
    expect(data.comparisonSwing.id, 'sw-1');

    data.openSwingRecap();
    expect(data.trainStep, 3);
    expect(data.recapIsSwingScoped, isTrue);

    data.openSessionRecap();
    expect(data.recapIsSwingScoped, isFalse);
  });

  test('scripted coach replies stay grounded in the session', () {
    final data = MockData();
    final before = data.messages.length;
    data.sendCoachMessage('Give me a drill');
    expect(data.messages.length, before + 2);
    expect(data.messages.last.text, data.recap.drill);
  });

  testWidgets('shell switches across the five tabs', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RallyLoopApp());
    await tester.pump();

    expect(find.text('Hey, Maya'), findsOneWidget);
    expect(find.text('This session'), findsOneWidget);

    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a stroke'), findsOneWidget);

    await tester.tap(find.text('Coach'));
    await tester.pumpAndSettle();
    expect(find.text('Ask about your technique...'), findsOneWidget);

    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    expect(find.text('Jordan L.'), findsOneWidget);

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(find.text('Training stats'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.textContaining('Doubles:'), findsOneWidget);
  });

  testWidgets('community challenges uses back button', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RallyLoopApp());
    await tester.pump();

    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Challenges').first);
    await tester.pumpAndSettle();
    expect(find.text('Serve Consistency 100'), findsOneWidget);
    expect(find.text('Feed'), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Jordan L.'), findsOneWidget);
    expect(find.text('+ Post clip'), findsOneWidget);
  });

  testWidgets('side-by-side lineup opens swing and session recaps', (tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RallyLoopApp());
    await tester.pump();

    await tester.tap(find.text('Start a training session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record my attempt →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review side by side'));
    await tester.pumpAndSettle();

    expect(find.text('Session swings'), findsOneWidget);
    final roles = tester.widgetList<PoseFrame>(find.byType(PoseFrame)).map((frame) => frame.role);
    expect(roles, [FigureRole.coach, FigureRole.player]);
    expect(find.text('Next swing'), findsNothing);
    expect(find.textContaining('/'), findsWidgets);

    await tester.tap(find.text('#1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Swing 1'), findsOneWidget);

    await tester.tap(find.text("This swing's recap"));
    await tester.pumpAndSettle();
    expect(find.text('Swing recap'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Session recap'));
    await tester.pumpAndSettle();
    expect(find.text("Today's recap"), findsOneWidget);
  });

  testWidgets('edit profile is a deep link with back', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RallyLoopApp());
    await tester.pump();

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.text('Premade icons'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Maya Chen');
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Maya Chen'), findsWidgets);
  });
}
