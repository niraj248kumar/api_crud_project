import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/image_picking.dart';
import '../core/ui_helpers.dart';
import '../routes/app_navigation.dart';
import '../services/api_service.dart';
import 'users_controller.dart';

/// Two different APIs:
/// - Sign-up ([addUserMode] = false): POST /api/users/register with name,
///   email, password, optional image. Logs the new user in.
/// - Add User ([addUserMode] = true): POST /api/users with name, email,
///   optional image (no password). You stay logged in.
class RegisterController extends GetxController {
  RegisterController({this.addUserMode = false, ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final bool addUserMode;
  final ImagePicker _picker;

  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();

  final isLoading = false.obs;
  final obscurePassword = true.obs;

  /// The chosen image (null = no image).
  final image = Rxn<ImageUpload>();

  void toggleObscure() => obscurePassword.toggle();

  /// Asks Gallery, Camera or Remove, then loads the picked image.
  Future<void> chooseImage() async {
    final action = await askImageAction(canRemove: image.value != null);
    if (action == null) return;
    if (action == ImageAction.remove) {
      image.value = null;
      return;
    }
    final picked = await pickImageUpload(_picker, action);
    if (picked != null) image.value = picked;
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    isLoading.value = true;
    try {
      if (addUserMode) {
        // POST /api/users (with your token): name, email, image — no password
        final user = await ApiService.to.createUser(
          name: nameCtrl.text.trim(),
          email: emailCtrl.text.trim(),
          image: image.value,
        );
        showMessage('User "${user.name}" created');
        if (Get.isRegistered<UsersController>()) UsersController.to.fetchUsers();
        AppNav.back();
      } else {
        // POST /api/users/register: name, email, password, image — logs you in
        await ApiService.to.register(
          name: nameCtrl.text.trim(),
          email: emailCtrl.text.trim(),
          password: passwordCtrl.text,
          image: image.value,
        );
        AppNav.toUsers();
      }
    } catch (e) {
      await handleError(e);
    } finally {
      isLoading.value = false;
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
