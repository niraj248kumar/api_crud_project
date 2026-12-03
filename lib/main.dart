import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'core/ui_helpers.dart';
import 'routes/app_navigation.dart';
import 'services/api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Permanent service: loads the saved token before the app starts.
  await Get.putAsync(() => ApiService().init(), permanent: true);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // GetMaterialApp is built on the SDK's deprecated material library, which is
    // a different copy from package:material_ui. So we use material_ui's
    // MaterialApp and hand GetX its navigator key and route observer; Get.to /
    // Get.offAll / Get.back and binding-based controller cleanup all work.
    return MaterialApp(
      title: 'API CRUD',
      debugShowCheckedModeBanner: false,
      navigatorKey: Get.key,
      navigatorObservers: [GetObserver()],
      scaffoldMessengerKey: scaffoldMessengerKey,
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: const StartupScreen(),
    );
  }
}

/// Sends the user to Users (saved token) or Login through GetX routes,
/// so the first screen's controller gets a binding like every other screen.
class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ApiService.to.isLoggedIn ? AppNav.toUsers() : AppNav.toLogin();
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
