import 'agent_debug_log_stub.dart'
    if (dart.library.html) 'agent_debug_log_web.dart'
    if (dart.library.io) 'agent_debug_log_io.dart';

export 'agent_debug_log_stub.dart' show agentDebugLog;
