import 'dart:convert';
import 'dart:html' as html;

// #region agent log
void agentDebugLog({
  required String location,
  required String message,
  Map<String, Object?> data = const {},
  String hypothesisId = 'unknown',
  String runId = 'pre-fix',
}) {
  final payload = <String, Object?>{
    'sessionId': 'b049d5',
    'timestamp': DateTime.now().millisecondsSinceEpoch,
    'location': location,
    'message': message,
    'data': data,
    'runId': runId,
    'hypothesisId': hypothesisId,
  };

  html.HttpRequest.request(
    'http://127.0.0.1:7553/ingest/062a6319-d85c-4f55-993f-4c5187c09f7c',
    method: 'POST',
    requestHeaders: const {
      'Content-Type': 'application/json',
      'X-Debug-Session-Id': 'b049d5',
    },
    sendData: jsonEncode(payload),
  ).catchError((_) {});
}
// #endregion

