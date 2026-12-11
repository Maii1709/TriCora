
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DriverAvatarService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ImagePicker _picker = ImagePicker();

  static const String bucketName = 'driver-avatars';

  /// Select an image from the device gallery.
  Future<XFile?> pickAvatar() async {
    return await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1200,
      maxHeight: 1200,
    );
  }

  /// Upload the selected image to the driver's own folder.
  Future<String> uploadAvatar(XFile image) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in before uploading a photo.');
    }

    // Refresh Firebase ID token before uploading.
    await user.getIdToken(true);

    final uid = user.uid;
    final extension = _getExtension(image.name);
    final contentType = _getContentType(extension);

    // Each upload receives a unique filename.
    // This avoids requiring overwrite permissions.
    final fileName =
        'avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';

    final storagePath = '$uid/$fileName';

    try {
      final imageBytes = await image.readAsBytes();

      if (imageBytes.isEmpty) {
        throw Exception('The selected image is empty.');
      }

      if (imageBytes.length > 5 * 1024 * 1024) {
        throw Exception('Please select an image smaller than 5 MB.');
      }

      await _supabase.storage
          .from(bucketName)
          .uploadBinary(
            storagePath,
            imageBytes,
            fileOptions: FileOptions(
              contentType: contentType,
              upsert: false,
            ),
          );

      return storagePath;
    } catch (error) {
      throw Exception('Avatar upload failed: $error');
    }
  }

  /// Generate a temporary URL for a private avatar.
  Future<String> getAvatarUrl(String storagePath) async {
    if (storagePath.isEmpty) {
      throw Exception('Avatar path is empty.');
    }

    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in to view your avatar.');
    }

    await user.getIdToken(true);

    return await _supabase.storage
        .from(bucketName)
        .createSignedUrl(
          storagePath,
          60 * 60,
        );
  }

  /// Delete an existing avatar.
  Future<void> deleteAvatar(String storagePath) async {
    if (storagePath.isEmpty) return;

    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in before deleting your photo.');
    }

    await user.getIdToken(true);

    await _supabase.storage
        .from(bucketName)
        .remove([storagePath]);
  }

  String _getExtension(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();

    const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

    if (!allowedExtensions.contains(extension)) {
      throw Exception(
        'Unsupported image format. Use JPG, PNG, or WEBP.',
      );
    }

    return extension == 'jpeg' ? 'jpg' : extension;
  }

  String _getContentType(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
