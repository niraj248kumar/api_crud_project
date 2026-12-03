import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/image_picking.dart';
import '../core/ui_helpers.dart';
import '../models/user.dart';
import '../routes/app_navigation.dart';
import '../services/api_service.dart';

/// PUT /api/users/:id — closes the screen with the updated [User] on success.
class EditUserController extends GetxController {
  EditUserController(this.user, {ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final User user;
  final ImagePicker _picker;

  final formKey = GlobalKey<FormState>();
  late final nameCtrl = TextEditingController(text: user.name);
  late final emailCtrl = TextEditingController(text: user.email);
  final passwordCtrl = TextEditingController(); // empty = keep current password

  final isSaving = false.obs;
  final obscurePassword = true.obs;

  /// A newly picked photo (null = keep the current one).
  final newImage = Rxn<ImageUpload>();

  /// True when the user chose "Remove image" for their current photo.
  final removeImage = false.obs;

  /// What the avatar shows: the new photo, else the current one (unless removed).
  ImageProvider? get preview {
    final picked = newImage.value;
    if (picked != null) return MemoryImage(picked.bytes);
    final url = user.imageUrl;
    if (url != null && !removeImage.value) return NetworkImage(url);
    return null;
  }

  /// Gallery / Camera picks a new photo; Remove clears it.
  Future<void> chooseImage() async {
    final action = await askImageAction(canRemove: preview != null);
    if (action == null) return;
    if (action == ImageAction.remove) {
      newImage.value = null;
      removeImage.value = user.image != null; // only tell the server if there was one
      return;
    }
    final picked = await pickImageUpload(_picker, action);
    if (picked != null) {
      newImage.value = picked;
      removeImage.value = false;
    }
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final password = passwordCtrl.text;
    final nameChanged = name != user.name;
    final emailChanged = email != user.email;
    final passwordChanged = password.isNotEmpty;
    final image = newImage.value;
    final imageChanged = image != null || removeImage.value;
    if (!nameChanged && !emailChanged && !passwordChanged && !imageChanged) {
      AppNav.back();
      return;
    }

    isSaving.value = true;
    try {
      // Only send fields that changed (multipart when there is a new photo).
      final updated = await ApiService.to.updateUser(
        user.id,
        name: nameChanged ? name : null,
        email: emailChanged ? email : null,
        password: passwordChanged ? password : null,
        image: image,
        removeImage: removeImage.value,
      );
      showMessage(passwordChanged ? 'User and password updated' : 'User updated');
      AppNav.back<User>(updated);
    } catch (e) {
      await handleError(e);
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();
    super.onClose();
  }
}
