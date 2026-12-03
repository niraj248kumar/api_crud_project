import '../core/api_config.dart';

class User {
  final String id;
  final String name;
  final String email;

  /// "user" or "admin". Older servers don't send it, so it defaults to "user".
  final String role;

  /// Image path from the server, e.g. "/uploads/1733212345-ab12.jpg" (null if none).
  final String? image;

  /// Id of the user who added this one with "Add User" (null for a normal sign-up).
  final String? createdBy;
  final DateTime? createdAt;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'user',
    this.image,
    this.createdBy,
    this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  /// Full URL of the image (server address + path), or null.
  String? get imageUrl {
    final path = image;
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    return '${ApiConfig.baseUrl}${path.startsWith('/') ? '' : '/'}$path';
  }

  String get initial => name.isNotEmpty ? name[0].toUpperCase() : '?';

  factory User.fromJson(Map<String, dynamic> json) => User(
        // Accept both "id" (as in api.json) and Mongo's "_id".
        id: (json['id'] ?? json['_id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        role: (json['role'] ?? 'user').toString(),
        image: json['image']?.toString(),
        createdBy: json['createdBy']?.toString(),
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
      );
}

class AuthResult {
  final User user;
  final String token;

  const AuthResult({required this.user, required this.token});

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
        user: User.fromJson(json['user'] as Map<String, dynamic>),
        token: json['token'] as String,
      );
}
