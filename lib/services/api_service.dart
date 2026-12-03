import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_config.dart';
import '../models/user.dart';

/// An image chosen in the app, ready to upload.
class ImageUpload {
  final Uint8List bytes;
  final String fileName;
  const ImageUpload(this.bytes, this.fileName);

  static const maxBytes = 5 * 1024 * 1024; // backend limit: 5 MB

  /// The backend accepts JPG, PNG, WEBP and GIF (it checks this content type).
  MediaType get contentType {
    final ext = fileName.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      'gif' => MediaType('image', 'gif'),
      _ => MediaType('image', 'jpeg'),
    };
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Wraps every endpoint in lib/asstes/api.json.
/// Registered once in main() as a permanent GetxService: use `ApiService.to`.
class ApiService extends GetxService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  static ApiService get to => Get.find();

  final http.Client _client;

  static const _tokenKey = 'auth_token';
  static const _timeout = Duration(seconds: 15);

  final token = RxnString();
  bool get isLoggedIn => token.value != null;

  Future<ApiService> init() async {
    final prefs = await SharedPreferences.getInstance();
    token.value = prefs.getString(_tokenKey);
    return this;
  }

  @override
  void onClose() {
    _client.close();
    super.onClose();
  }

  Future<void> _saveToken(String value) async {
    token.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, value);
  }

  Future<void> clearToken() async {
    token.value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  // ---------- endpoints ----------

  /// GET /
  Future<String> status() async {
    final res = await _send('GET', ApiConfig.status, auth: false);
    return res['message'] as String? ?? 'OK';
  }

  /// POST /api/users/register — sign-up: name, email, password, optional image.
  /// No token needed; returns the new user + token, and logs them in.
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    ImageUpload? image,
  }) async {
    final res = await _sendWithImage(
      ApiConfig.register,
      fields: {'name': name, 'email': email, 'password': password},
      image: image,
      auth: false,
    );
    final result = AuthResult.fromJson(res['data'] as Map<String, dynamic>);
    await _saveToken(result.token);
    return result;
  }

  /// POST /api/users — "Add User": name, email, optional image (no password).
  /// Needs your token (you are saved as createdBy). Returns the new user, no
  /// token, so you stay logged in. The new user can't log in until a password
  /// is set with [updateUser].
  Future<User> createUser({
    required String name,
    required String email,
    ImageUpload? image,
  }) async {
    final res = await _sendWithImage(
      ApiConfig.users,
      fields: {'name': name, 'email': email},
      image: image,
    );
    return User.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// POST/PUT as JSON, or as multipart/form-data (file in field "image") if [image] is given.
  Future<Map<String, dynamic>> _sendWithImage(
    String path, {
    required Map<String, String> fields,
    ImageUpload? image,
    bool auth = true,
    String method = 'POST',
  }) {
    if (image == null) return _send(method, path, auth: auth, body: fields);
    final request = http.MultipartRequest(method, _uri(path))
      ..headers.addAll(_headers(auth: auth, json: false))
      ..fields.addAll(fields)
      ..files.add(http.MultipartFile.fromBytes(
        'image',
        image.bytes,
        filename: image.fileName,
        contentType: image.contentType,
      ));
    return _execute(request);
  }

  /// POST /api/users/login
  Future<AuthResult> login({required String email, required String password}) async {
    final res = await _send('POST', ApiConfig.login,
        auth: false, body: {'email': email, 'password': password});
    final result = AuthResult.fromJson(res['data'] as Map<String, dynamic>);
    await _saveToken(result.token);
    return result;
  }

  /// GET /api/users/profile
  Future<User> getProfile() async {
    final res = await _send('GET', ApiConfig.profile);
    return User.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// GET /api/users
  Future<List<User>> getUsers() async {
    final res = await _send('GET', ApiConfig.users);
    final list = res['data'] as List<dynamic>? ?? [];
    return list.map((e) => User.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /api/users/:id
  Future<User> getUser(String id) async {
    final res = await _send('GET', ApiConfig.user(id));
    return User.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// PUT /api/users/:id — only the fields given are sent.
  /// With a new [image] the request is multipart/form-data (the server replaces
  /// the old image); [removeImage] deletes the current image. Otherwise JSON.
  Future<User> updateUser(
    String id, {
    String? name,
    String? email,
    String? password,
    ImageUpload? image,
    bool removeImage = false,
  }) async {
    final fields = <String, String>{
      'name': ?name,
      'email': ?email,
      'password': ?password,
      if (removeImage && image == null) 'removeImage': 'true',
    };
    final res = await _sendWithImage(
      ApiConfig.user(id),
      method: 'PUT',
      fields: fields,
      image: image,
    );
    return User.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// DELETE /api/users/:id
  Future<String> deleteUser(String id) async {
    final res = await _send('DELETE', ApiConfig.user(id));
    return res['message'] as String? ?? 'User deleted';
  }

  // ---------- core request ----------

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Map<String, String> _headers({bool auth = true, bool json = true}) => {
        if (json) 'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (auth && token.value != null) 'Authorization': 'Bearer ${token.value}',
      };

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    bool auth = true,
    Map<String, dynamic>? body,
  }) {
    final request = http.Request(method, _uri(path))..headers.addAll(_headers(auth: auth));
    if (body != null) request.body = jsonEncode(body);
    return _execute(request);
  }

  /// Sends any request (JSON or multipart) and unwraps the API envelope.
  Future<Map<String, dynamic>> _execute(http.BaseRequest request) async {
    http.Response response;
    try {
      // Uploads can be slower than JSON calls.
      final timeout = request is http.MultipartRequest ? _timeout * 4 : _timeout;
      final streamed = await _client.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException('Request timed out. Is the server running at ${ApiConfig.baseUrl}?');
    } catch (_) {
      throw ApiException('Cannot reach server at ${ApiConfig.baseUrl}');
    }

    Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Unexpected response (${response.statusCode})', response.statusCode);
    }

    // errorFormat: { "success": false, "message": "..." }
    if (response.statusCode >= 400 || json['success'] == false) {
      throw ApiException(
        json['message'] as String? ?? 'Request failed (${response.statusCode})',
        response.statusCode,
      );
    }
    return json;
  }
}
