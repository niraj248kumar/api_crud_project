import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api_config.dart';
import '../core/ui_helpers.dart';
import '../routes/app_navigation.dart';
import '../services/api_service.dart';

class LoginController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();

  final isLoading = false.obs;
  final obscurePassword = true.obs;

  void toggleObscure() => obscurePassword.toggle();

  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;
    isLoading.value = true;
    try {
      await ApiService.to.login(email: emailCtrl.text.trim(), password: passwordCtrl.text);
      AppNav.toUsers();
    } catch (e) {
      showMessage(e.toString(), error: true);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> checkServer() async {
    try {
      final msg = await ApiService.to.status();
      showMessage('$msg (${ApiConfig.baseUrl})');
    } catch (e) {
      showMessage(e.toString(), error: true);
    }
  }

  void openRegister() => AppNav.toRegister();

  @override
  void onClose() {
    emailCtrl.dispose();
    passwordCtrl.dispose();
    super.onClose();
  }
}
