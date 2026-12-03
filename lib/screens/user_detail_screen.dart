import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/user_detail_controller.dart';
import '../core/ui_helpers.dart';
import '../models/user.dart';
import '../widgets/user_avatar.dart';

class UserDetailScreen extends GetView<UserDetailController> {
  const UserDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Details'),
        actions: [
          // Edit/Delete for your own account, or any account if you are an admin.
          Obx(() => !controller.canModify
              ? const SizedBox.shrink()
              : Row(children: [
                  IconButton(
                      tooltip: 'Edit', icon: const Icon(Icons.edit), onPressed: controller.edit),
                  IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete),
                      onPressed: controller.delete),
                ])),
        ],
      ),
      body: Obx(() {
        final user = controller.user.value;
        if (user != null) return UserInfoCard(user: user);
        final error = controller.error.value;
        if (error != null) return ErrorRetry(message: error, onRetry: controller.load);
        return const Center(child: CircularProgressIndicator());
      }),
    );
  }
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class UserInfoCard extends StatelessWidget {
  const UserInfoCard({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: UserAvatar(
            user: user,
            radius: 56,
            textStyle: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: 16),
        Text(user.name,
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 24),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('ID'),
                subtitle: SelectableText(user.id),
              ),
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('Email'),
                subtitle: Text(user.email),
              ),
              ListTile(
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Created'),
                subtitle: Text(formatDate(user.createdAt)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
