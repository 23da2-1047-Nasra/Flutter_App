import 'package:firebase_storage/firebase_storage.dart';

class FirebaseMediaResolver {
  static final Map<String, Future<String>> _cache = {};

  static Future<String> resolve(String raw) {
    final key = raw.trim();
    if (key.isEmpty) return Future.value('');
    return _cache.putIfAbsent(key, () async {
      if (key.startsWith('http://') || key.startsWith('https://')) {
        return key;
      }
      if (key.startsWith('gs://')) {
        return FirebaseStorage.instance.refFromURL(key).getDownloadURL();
      }
      // Treat plain paths as Firebase Storage object paths.
      return FirebaseStorage.instance.ref(key).getDownloadURL();
    });
  }
}

