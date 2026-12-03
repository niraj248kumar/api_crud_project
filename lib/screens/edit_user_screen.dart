import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/edit_user_controller.dart';
import '../core/ui_helpers.dart';
import '../widgets/image_picker_avatar.dart';

class EditUserScreen extends GetView<EditUserController> {
  const EditUserScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit User')),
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
                    child: Obx(() => ImagePickerAvatar(
                          image: controller.preview,
                          onTap: controller.chooseImage,
                          enabled: !controller.isSaving.value,
                        )),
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
                  ),
                  const SizedBox(height: 16),
                  Obx(() => TextFormField(
                        controller: controller.passwordCtrl,
                        obscureText: controller.obscurePassword.value,
                        decoration: InputDecoration(
                          labelText: 'New password',
                          helperText: 'Leave empty to keep the current password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(controller.obscurePassword.value
                                ? Icons.visibility
                                : Icons.visibility_off),
                            onPressed: controller.obscurePassword.toggle,
                          ),
                        ),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? null : passwordValidator(v),
                      )),
                  const SizedBox(height: 24),
                  Obx(() => FilledButton.icon(
                        onPressed: controller.isSaving.value ? null : controller.save,
                        icon: controller.isSaving.value
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.save),
                        label: const Text('Save'),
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
