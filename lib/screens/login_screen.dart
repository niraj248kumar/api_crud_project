import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/login_controller.dart';
import '../core/ui_helpers.dart';

class LoginScreen extends GetView<LoginController> {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Login'),
        actions: [
          IconButton(
            tooltip: 'Check API status',
            icon: const Icon(Icons.wifi_tethering),
            onPressed: controller.checkServer,
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: controller.formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.lock_person, size: 72, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: controller.emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: emailValidator,
                  ),
                  const SizedBox(height: 16),
                  Obx(() => TextFormField(
                        controller: controller.passwordCtrl,
                        obscureText: controller.obscurePassword.value,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(controller.obscurePassword.value
                                ? Icons.visibility
                                : Icons.visibility_off),
                            onPressed: controller.toggleObscure,
                          ),
                        ),
                        validator: (v) => requiredValidator(v, 'Password'),
                        onFieldSubmitted: (_) => controller.login(),
                      )),
                  const SizedBox(height: 24),
                  Obx(() => FilledButton(
                        onPressed: controller.isLoading.value ? null : controller.login,
                        child: controller.isLoading.value
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Login'),
                      )),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: controller.openRegister,
                    child: const Text("Don't have an account? Register"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
