import 'dart:convert';
import 'dart:io';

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
  File('debug-b049d5.log').writeAsStringSync(
    '${jsonEncode(payload)}\n',
    mode: FileMode.append,
  );
}
// #endregion

