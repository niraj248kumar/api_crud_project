import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../routes/app_navigation.dart';
import '../services/api_service.dart';

/// Attached to MaterialApp so controllers can show SnackBars without a context.
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void showMessage(String message, {bool error = false}) {
  final messenger = scaffoldMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? Theme.of(messenger.context).colorScheme.error : null,
    ));
}

/// Shows the error; on 401 (expired/invalid token) logs out and returns to login.
Future<void> handleError(Object error) async {
  if (error is ApiException && error.isUnauthorized) {
    await ApiService.to.clearToken();
    AppNav.toLogin();
    showMessage('Session expired. Please log in again.', error: true);
    return;
  }
  showMessage(error.toString(), error: true);
}

Future<bool> confirmDelete(String name, {String? title, String? message}) async {
  final ok = await showDialog<bool>(
    context: Get.context!,
    builder: (ctx) => AlertDialog(
      title: Text(title ?? 'Delete user?'),
      content: Text(message ?? '"$name" will be permanently deleted.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ),
  );
  return ok ?? false;
}

String formatDate(DateTime? d) {
  if (d == null) return '-';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

String? requiredValidator(String? v, String field) =>
    (v == null || v.trim().isEmpty) ? '$field is required' : null;

String? emailValidator(String? v) {
  if (v == null || v.trim().isEmpty) return 'Email is required';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) return 'Enter a valid email';
  return null;
}

String? passwordValidator(String? v) {
  if (v == null || v.isEmpty) return 'Password is required';
  if (v.length < 6) return 'At least 6 characters';
  return null;
}
