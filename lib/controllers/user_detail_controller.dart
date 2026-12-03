import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../models/user.dart';
import '../routes/app_navigation.dart';
import '../services/api_service.dart';
import 'users_controller.dart';

/// GET /api/users/:id
class UserDetailController extends GetxController {
  UserDetailController(this.userId);

  final String userId;

  final user = Rxn<User>();
  final error = RxnString();

  /// Your own account, or anyone if you are an admin (else the API returns 403).
  bool get canModify {
    final u = user.value;
    return u != null && UsersController.to.canModify(u);
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    error.value = null;
    try {
      user.value = await ApiService.to.getUser(userId);
    } catch (e) {
      error.value = e.toString();
      await handleError(e);
    }
  }

  Future<void> edit() async {
    final updated = await UsersController.to.editUser(user.value!);
    if (updated != null) user.value = updated;
  }

  Future<void> delete() async {
    final u = user.value!;
    final wasMe = UsersController.to.isMe(u);
    final deleted = await UsersController.to.deleteUser(u);
    // Deleting yourself already logs out and navigates to login.
    if (deleted && !wasMe) AppNav.back();
  }
}
