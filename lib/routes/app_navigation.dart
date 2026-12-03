import 'package:get/get.dart';

import '../controllers/edit_user_controller.dart';
import '../controllers/login_controller.dart';
import '../controllers/register_controller.dart';
import '../controllers/user_detail_controller.dart';
import '../controllers/users_controller.dart';
import '../models/user.dart';
import '../screens/edit_user_screen.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/user_detail_screen.dart';
import '../screens/home_page.dart';

/// All navigation goes through here. Each route registers its controller in a
/// binding, so GetX deletes the controller automatically when the route closes.
class AppNav {
  static void toLogin() => Get.offAll(
    () => const LoginScreen(),
    binding: BindingsBuilder(() {
      Get.put(LoginController());
    }),
  );

  static void toUsers() => Get.offAll(
    () => const HomeScreen(),
    binding: BindingsBuilder(() {
      Get.put(UsersController());
    }),
  );

  static Future<void> toRegister({bool addUserMode = false}) async {
    await Get.to(
      () => const RegisterScreen(),
      binding: BindingsBuilder(() {
        Get.put(RegisterController(addUserMode: addUserMode));
      }),
    );
  }

  static Future<void> toUserDetail(User user) async {
    await Get.to(
      () => const UserDetailScreen(),
      binding: BindingsBuilder(() {
        Get.put(UserDetailController(user.id));
      }),
    );
  }

  /// Resolves with the updated user, or null if nothing was saved.
  static Future<User?> toEditUser(User user) async {
    return await Get.to<User>(
      () => const EditUserScreen(),
      binding: BindingsBuilder(() {
        Get.put(EditUserController(user));
      }),
    );
  }

  static void back<T>([T? result]) => Get.back<T>(result: result);
}
