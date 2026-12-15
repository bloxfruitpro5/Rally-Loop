import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:rallyloop/models/pose_analysis.dart';

/// Problem with an analysis, worded for the user.
class AnalysisException implements Exception {
  const AnalysisException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Client for the local Flask server in `server/`.
class AnalysisApi {
  AnalysisApi({http.Client? client, this.baseUrl = defaultBaseUrl})
      : _client = client ?? http.Client();

  static const defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5000',
  );

  final String baseUrl;
  final http.Client _client;

  /// [hand] is the player's racket hand, 'right' or 'left'. Left-handed
  /// swings are mirrored on the server before scoring.
  Future<PoseAnalysis> analyze(XFile video, {required String strokeId, String hand = 'right'}) async {
    final http.Response response;
    try {
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/analyze'))
        ..fields['stroke'] = strokeId
        ..fields['hand'] = hand
        ..files.add(
          http.MultipartFile('video', video.openRead(), await video.length(), filename: video.name),
        );
      response = await http.Response.fromStream(await _client.send(request))
          .timeout(const Duration(minutes: 5));
    } on TimeoutException {
      throw const AnalysisException('The analysis took too long. Try a shorter clip.');
    } on http.ClientException {
      throw AnalysisException(
        "Can't reach the analysis server at $baseUrl. Check that it is running, then try again.",
      );
    }

    Object? body;
    try {
      body = jsonDecode(response.body);
    } on FormatException {
      body = null;
    }
    if (response.statusCode != 200 || body is! Map<String, dynamic>) {
      final error = body is Map ? body['error'] : null;
      throw AnalysisException(
        error is String ? error : 'The analysis server returned an error (${response.statusCode}).',
      );
    }
    return PoseAnalysis.fromJson(body);
  }

  void close() => _client.close();
}
