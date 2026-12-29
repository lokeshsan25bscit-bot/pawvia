import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/exceptions.dart';

/// Persistent local image storage backed by SharedPreferences (base64 data).
/// Keeps images across app restarts on Android, iOS, Desktop, and Web.
class StorageService {
  StorageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  static const _prefix = 'pawwia_img_';
  static const _maxBytes = 2 * 1024 * 1024; // 2 MB compressed image cap

  final ImagePicker _picker;
  final Map<String, Uint8List> _memoryCache = {};
  SharedPreferences? _prefs;

  Future<void> initialize(SharedPreferences prefs) async {
    _prefs = prefs;
  }

  /// Picks an image from gallery or camera, validates size, stores it, and
  /// returns its persistent `photoId`. Returns `null` if the user cancelled.
  Future<String?> pickAndSaveImage({
    ImageSource source = ImageSource.gallery,
    String? replacePhotoId,
  }) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 78,
      );
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      if (bytes.length > _maxBytes) {
        throw const StorageException(
          'Image is too large (max 2 MB after compression).',
        );
      }

      final id = await saveBytes(bytes, replacePhotoId: replacePhotoId);
      return id;
    } on StorageException {
      rethrow;
    } catch (error) {
      throw StorageException('Could not load image: $error');
    }
  }

  /// Saves raw image bytes directly (also used by tests and seeding).
  Future<String> saveBytes(Uint8List bytes, {String? replacePhotoId}) async {
    final prefs = _prefs;
    if (prefs == null) {
      throw const StorageException('Storage service is not initialized.');
    }
    if (replacePhotoId != null && replacePhotoId.isNotEmpty) {
      await deleteImage(replacePhotoId);
    }
    final id = 'img_${DateTime.now().microsecondsSinceEpoch}';
    final encoded = base64Encode(bytes);
    await prefs.setString('$_prefix$id', encoded);
    _memoryCache[id] = bytes;
    return id;
  }

  /// Retrieves cached or persisted image bytes for [photoId].
  Uint8List? getImageBytes(String? photoId) {
    if (photoId == null || photoId.isEmpty) return null;
    final cached = _memoryCache[photoId];
    if (cached != null) return cached;

    final raw = _prefs?.getString('$_prefix$photoId');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = base64Decode(raw);
      _memoryCache[photoId] = decoded;
      return decoded;
    } catch (_) {
      return null;
    }
  }

  /// Deletes a stored image from persistent storage and memory cache.
  Future<void> deleteImage(String? photoId) async {
    if (photoId == null || photoId.isEmpty) return;
    _memoryCache.remove(photoId);
    await _prefs?.remove('$_prefix$photoId');
  }
}
