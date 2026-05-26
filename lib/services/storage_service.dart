import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import 'firebase_service.dart';

class StorageService {
  final FirebaseService _firebaseService = FirebaseService();
  final ImagePicker _imagePicker = ImagePicker();

  static String? _contentTypeForName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  /// Uploads using bytes so the same code works on mobile, desktop, and web.
  Future<String?> uploadProductImage(XFile imageFile, String productId) async {
    try {
      final ref = _firebaseService.storage
          .ref()
          .child('products')
          .child('$productId.jpg');

      final bytes = await imageFile.readAsBytes();
      final meta = SettableMetadata(
        contentType: _contentTypeForName(imageFile.name),
      );
      final snapshot = await ref.putData(bytes, meta);
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      // ignore: avoid_print
      print('Error uploading image: $e');
      return null;
    }
  }

  /// Single stable path per user so uploads overwrite. Prefer [uploadUserAvatarBytes]
  /// after one [XFile.readAsBytes] — reading the same [XFile] twice breaks on web.
  Future<String?> uploadUserAvatar(XFile imageFile, String userId) async {
    try {
      final bytes = await imageFile.readAsBytes();
      return uploadUserAvatarBytes(bytes, userId, filenameHint: imageFile.name);
    } catch (e) {
      // ignore: avoid_print
      print('Error uploading avatar: $e');
      return null;
    }
  }

  /// Upload avatar from bytes (call after a single read — required for Flutter web).
  Future<String?> uploadUserAvatarBytes(
    Uint8List bytes,
    String userId, {
    String filenameHint = 'avatar.jpg',
  }) async {
    try {
      final ref = _firebaseService.storage
          .ref()
          .child('users')
          .child(userId)
          .child('avatar.jpg');

      final meta = SettableMetadata(
        contentType: _contentTypeForName(filenameHint),
        cacheControl: 'public, max-age=300',
      );
      final snapshot = await ref.putData(bytes, meta);
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      // ignore: avoid_print
      print('Error uploading avatar: $e');
      return null;
    }
  }

  /// Smaller dimensions for faster avatar upload while staying sharp in the UI.
  Future<XFile?> pickAvatarImage({required ImageSource source}) async {
    try {
      return await _imagePicker.pickImage(
        source: source,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 82,
      );
    } catch (e) {
      // ignore: avoid_print
      print('Error picking avatar: $e');
      return null;
    }
  }

  Future<XFile?> pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      return await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
    } catch (e) {
      // ignore: avoid_print
      print('Error picking image: $e');
      return null;
    }
  }

  Future<XFile?> pickImageFromGallery() => pickImage(source: ImageSource.gallery);

  Future<XFile?> pickImageFromCamera() => pickImage(source: ImageSource.camera);

  Future<void> deleteProductImage(String imageUrl) async {
    try {
      final ref = _firebaseService.storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      // ignore: avoid_print
      print('Error deleting image: $e');
    }
  }

  Future<void> deleteUserAvatar(String userId) async {
    try {
      final ref = _firebaseService.storage
          .ref()
          .child('users')
          .child(userId)
          .child('avatar.jpg');
      await ref.delete();
    } catch (e) {
      // ignore: avoid_print
      print('Error deleting avatar: $e');
    }
  }

  /// Removes all objects under `users/{userId}/` (avatars and any legacy stamped files).
  Future<void> deleteAllUserFiles(String userId) async {
    try {
      final ref = _firebaseService.storage.ref().child('users').child(userId);
      await _deleteRefTree(ref);
    } catch (e) {
      // ignore: avoid_print
      print('Error deleting user storage: $e');
    }
  }

  Future<void> _deleteRefTree(Reference ref) async {
    final list = await ref.listAll();
    for (final item in list.items) {
      try {
        await item.delete();
      } catch (_) {}
    }
    for (final prefix in list.prefixes) {
      await _deleteRefTree(prefix);
    }
  }
}
