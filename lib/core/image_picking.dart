import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api_service.dart';
import 'ui_helpers.dart';

/// What the user chose in the photo bottom sheet.
enum ImageAction { gallery, camera, remove }

/// Bottom sheet: Gallery, Camera and (if [canRemove]) Remove image.
/// Returns null when the sheet is dismissed.
Future<ImageAction?> askImageAction({required bool canRemove}) {
  return showModalBottomSheet<ImageAction>(
    context: Get.context!,
    builder: (ctx) => SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Gallery'),
            onTap: () => Navigator.pop(ctx, ImageAction.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Camera'),
            onTap: () => Navigator.pop(ctx, ImageAction.camera),
          ),
          if (canRemove)
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove image'),
              onTap: () => Navigator.pop(ctx, ImageAction.remove),
            ),
        ],
      ),
    ),
  );
}

/// Opens the gallery or camera and loads the photo, ready to upload.
/// Returns null if cancelled or the photo can't be used (a message is shown).
Future<ImageUpload?> pickImageUpload(ImagePicker picker, ImageAction action) async {
  final source = action == ImageAction.camera ? ImageSource.camera : ImageSource.gallery;
  try {
    // Shrink big photos so the upload stays well under the 5 MB limit.
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (file == null) return null; // cancelled
    final bytes = await file.readAsBytes();
    if (bytes.length > ImageUpload.maxBytes) {
      showMessage('Image must be smaller than 5 MB', error: true);
      return null;
    }
    return ImageUpload(bytes, file.name);
  } catch (e) {
    showMessage('Could not open the image: $e', error: true);
    return null;
  }
}
