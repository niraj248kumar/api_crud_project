// ignore: file_names
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import '../controllers/users_controller.dart';
import '../models/user.dart';
import '../widgets/user_avatar.dart';
import '../widgets/user_card.dart';

class HomeScreen extends GetView<UsersController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Users'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: controller.logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: controller.openAddUser,
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final me = controller.me.value;
        final error = controller.error.value;
        if (me == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 56),
                  const SizedBox(height: 12),
                  Text(
                    error ?? 'Could not load your profile',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: controller.fetchUsers,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final others = controller.others;
        return RefreshIndicator(
          onRefresh: controller.fetchUsers,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              // Your profile: always at the top, never in the list below.
              _ProfileCard(user: me),
              UsersHeader(count: others.length),
              if (others.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text('No other users yet. Tap "Add User".'),
                  ),
                ),
              for (final u in others)
                UserCard(
                  user: u,
                  addedByMe: controller.addedByMe(u),
                  onTap: () => controller.openDetail(u),
                  onEdit: controller.canModify(u) ? () => controller.editUser(u) : null,
                  onDelete: controller.canModify(u) ? () => controller.deleteUser(u) : null,
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _ProfileCard extends GetView<UsersController> {
  const _ProfileCard({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(
                  user: user,
                  radius: 28,
                  textStyle: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Profile',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      Text(
                        user.name,
                        style: Theme.of(context).textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(user.email, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => controller.editUser(user),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Profile'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                    ),
                    onPressed: () => controller.deleteUser(user),
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete Account'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
