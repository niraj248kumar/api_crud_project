import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../models/user.dart';
import '../routes/app_navigation.dart';
import '../services/api_service.dart';

/// Holds the logged-in user (shown at the top) and the user list
/// (the single source of truth other screens update).
class UsersController extends GetxController {
  static UsersController get to => Get.find();

  final _api = ApiService.to;

  final me = Rxn<User>();
  final users = <User>[].obs;
  final isLoading = true.obs;
  final error = RxnString();

  bool isMe(User u) => u.id == me.value?.id;
  bool get amAdmin => me.value?.isAdmin ?? false;

  /// Everyone except you: you are shown in the profile card at the top.
  List<User> get others => users.where((u) => !isMe(u)).toList();

  /// True if you added [u] with "Add User".
  bool addedByMe(User u) => u.createdBy != null && u.createdBy == me.value?.id;

  /// Same rule as the backend: any logged-in user can edit/delete any user.
  bool canModify(User u) => true;

  @override
  void onInit() {
    super.onInit();
    fetchUsers();
  }

  /// GET /api/users + GET /api/users/profile (who "you" are and your role).
  Future<void> fetchUsers() async {
    error.value = null;
    if (me.value == null) isLoading.value = true;
    try {
      final results = await Future.wait([_api.getUsers(), _api.getProfile()]);
      me.value = results[1] as User;
      users.assignAll(results[0] as List<User>);
    } catch (e) {
      error.value = e.toString();
      await handleError(e);
    } finally {
      isLoading.value = false;
    }
  }

  void replaceUser(User updated) {
    if (isMe(updated)) me.value = updated;
    final i = users.indexWhere((u) => u.id == updated.id);
    if (i != -1) users[i] = updated;
  }

  void openAddUser() => AppNav.toRegister(addUserMode: true);
  void openDetail(User u) => AppNav.toUserDetail(u);

  /// PUT /api/users/:id via the edit screen. Returns the updated user.
  Future<User?> editUser(User u) async {
    final updated = await AppNav.toEditUser(u);
    if (updated != null) replaceUser(updated);
    return updated;
  }

  /// DELETE /api/users/:id. Returns true if the user was deleted.
  /// Deleting your own account logs you out.
  Future<bool> deleteUser(User u) async {
    final self = isMe(u);
    final ok = self
        ? await confirmDelete(u.name,
            title: 'Delete your account?',
            message: 'Your account will be permanently deleted and you will be logged out.')
        : await confirmDelete(u.name);
    if (!ok) return false;
    try {
      final msg = await _api.deleteUser(u.id);
      showMessage(msg);
      if (self) {
        await logout();
      } else {
        users.removeWhere((x) => x.id == u.id);
      }
      return true;
    } catch (e) {
      await handleError(e);
      return false;
    }
  }

  Future<void> logout() async {
    await _api.clearToken();
    AppNav.toLogin();
  }
}
