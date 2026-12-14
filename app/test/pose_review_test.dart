import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rallyloop/data/mock_data.dart';
import 'package:rallyloop/models/pose_analysis.dart';
import 'package:rallyloop/screens/pose_review_screen.dart';
import 'package:rallyloop/services/analysis_api.dart';
import 'package:rallyloop/widgets/pose_overlay_painter.dart';

Map<String, dynamic> _frame(int tMs, double x, {double? elbow}) => {
      'tMs': tMs,
      'landmarks': [for (var i = 0; i < 33; i++) [x, 0.5, 0.0, 1.0]],
      'angles': {'right_elbow': elbow, 'left_elbow': null},
    };

Map<String, dynamic> _response() => {
      'stroke': 'fh',
      'video': {'width': 720, 'height': 1280, 'fps': 24.0},
      'frameCount': 3,
      'framesWithPose': 2,
      'frames': [
        _frame(0, 0.2, elbow: 90),
        _frame(100, 0.4, elbow: 120),
        {'tMs': 200, 'landmarks': null, 'angles': null},
      ],
      'matchPercent': null,
    };

XFile get _clip => XFile.fromData(Uint8List.fromList([1, 2, 3]), name: 'swing.mp4');

void main() {
  test('poses follow the video time', () {
    final analysis = PoseAnalysis.fromJson(_response());
    expect(analysis.aspectRatio, 720 / 1280);

    final between = analysis.sampleAt(const Duration(milliseconds: 25))!;
    expect(between.landmarks!.first.x, closeTo(0.25, 1e-9));
    expect(between.angles['right_elbow'], 90);
    expect(between.angles['left_elbow'], isNull);

    expect(analysis.sampleAt(const Duration(milliseconds: 190))!.landmarks, isNull);
    expect(analysis.sampleAt(const Duration(seconds: 5)), isNull);
  });

  test('api sends the clip and stroke to /analyze', () async {
    late http.Request sent;
    final api = AnalysisApi(
      baseUrl: 'http://test',
      client: MockClient((request) async {
        sent = request;
        return http.Response(jsonEncode(_response()), 200);
      }),
    );
    final analysis = await api.analyze(_clip, strokeId: 'fh');
    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'http://test/analyze');
    final body = latin1.decode(sent.bodyBytes);
    expect(body, contains('name="stroke"'));
    expect(body, contains('name="video"; filename='));
    expect(analysis.samples, hasLength(3));
  });

  test('api passes on the server error text', () {
    final api = AnalysisApi(
      client: MockClient((_) async => http.Response('{"error": "Could not open video file"}', 400)),
    );
    expect(
      api.analyze(_clip, strokeId: 'fh'),
      throwsA(isA<AnalysisException>().having((e) => e.message, 'message', 'Could not open video file')),
    );
  });

  testWidgets('shows an error, then the skeleton and angles after a retry', (tester) async {
    var calls = 0;
    final api = AnalysisApi(
      client: MockClient((_) async {
        calls++;
        if (calls == 1) throw http.ClientException('refused');
        return http.Response(jsonEncode(_response()), 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PoseReviewScreen(video: _clip, stroke: MockData().strokes.first, api: api),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    expect(find.textContaining("Can't reach the analysis server"), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    expect(find.text('Pose found in 2 of 3 analyzed frames'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PoseOverlayPainter),
      findsOneWidget,
    );
    expect(find.text('90°'), findsOneWidget);
  });
}
