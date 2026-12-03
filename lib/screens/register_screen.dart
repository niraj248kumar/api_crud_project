import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/register_controller.dart';
import '../core/ui_helpers.dart';
import '../widgets/image_picker_avatar.dart';

class RegisterScreen extends GetView<RegisterController> {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final addMode = controller.addUserMode;
    return Scaffold(
      appBar: AppBar(title: Text(addMode ? 'Add User' : 'Register')),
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
                  Center(
                    child: Obx(() {
                      final picked = controller.image.value;
                      return ImagePickerAvatar(
                        image: picked == null ? null : MemoryImage(picked.bytes),
                        onTap: controller.chooseImage,
                        enabled: !controller.isLoading.value,
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: controller.nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => requiredValidator(v, 'Name'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: controller.emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: emailValidator,
                    onFieldSubmitted: addMode ? (_) => controller.submit() : null,
                  ),
                  // Only sign-up has a password. "Add User" (POST /api/users) has none:
                  // set one later with Edit if that user should be able to log in.
                  if (!addMode) ...[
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
                          validator: passwordValidator,
                          onFieldSubmitted: (_) => controller.submit(),
                        )),
                  ] else ...[
                    const SizedBox(height: 8),
                    Text(
                      'No password needed. To let this user log in, set a password later with Edit.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 24),
                  Obx(() => FilledButton(
                        onPressed: controller.isLoading.value ? null : controller.submit,
                        child: controller.isLoading.value
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(addMode ? 'Create User' : 'Register'),
                      )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
