import 'dart:convert';

import 'package:api_crud/controllers/edit_user_controller.dart';
import 'package:api_crud/controllers/login_controller.dart';
import 'package:api_crud/controllers/register_controller.dart';
import 'package:api_crud/controllers/users_controller.dart';
import 'package:api_crud/main.dart';
import 'package:api_crud/services/api_service.dart';
import 'package:api_crud/widgets/user_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which endpoint the app called (reset in startApp).
var registerCalls = 0;
var createCalls = 0;
var lastCreateHadPassword = false;
Map<String, dynamic> lastPutBody = {};

/// In-memory fake of the backend described in assets/apis.json.
/// Niraj and Asha are normal users, Meera is an admin. The token is `tok-<id>`.
MockClient fakeServer() {
  registerCalls = 0;
  createCalls = 0;
  lastCreateHadPassword = false;
  lastPutBody = {};
  final users = <Map<String, dynamic>>[
    {'id': 'u1', 'name': 'Niraj', 'email': 'niraj@example.com', 'role': 'user', 'createdAt': '2026-11-23T05:30:00.000Z'},
    {'id': 'u2', 'name': 'Asha', 'email': 'asha@example.com', 'role': 'user', 'createdAt': '2026-11-24T05:30:00.000Z'},
    {'id': 'u3', 'name': 'Meera', 'email': 'meera@example.com', 'role': 'admin', 'createdAt': '2026-11-25T05:30:00.000Z'},
  ];
  final passwords = <String, String>{'u1': 'secret123', 'u2': 'secret123', 'u3': 'secret123'};
  var nextId = 4;
  http.Response ok(String msg, Object? data) =>
      http.Response(jsonEncode({'success': true, 'message': msg, 'data': data}), 200);
  http.Response fail(int code, String msg) =>
      http.Response(jsonEncode({'success': false, 'message': msg}), code);

  return MockClient((req) async {
    final path = req.url.path;
    // JSON, or multipart/form-data with an optional "image" file (like multer).
    var body = <String, dynamic>{};
    String? image;
    if ((req.headers['content-type'] ?? '').startsWith('multipart/form-data')) {
      final text = latin1.decode(req.bodyBytes);
      for (final m in RegExp(r'name="(\w+)"\r\n\r\n([^\r]*)\r\n').allMatches(text)) {
        body[m[1]!] = m[2];
      }
      // The file part's headers: "content-type: ..." and "content-disposition: ...; filename=..."
      final file = RegExp(r'content-type: ([^\r]+)\r\ncontent-disposition: form-data; name="image"; filename="([^"]+)"',
              caseSensitive: false)
          .firstMatch(text);
      if (file != null) {
        if (!const ['image/jpeg', 'image/png', 'image/webp', 'image/gif'].contains(file[1])) {
          return fail(400, 'Only JPG, PNG, WEBP or GIF images are allowed');
        }
        // Like the backend (Cloudinary): a full https URL
        image = 'https://res.cloudinary.com/demo/image/upload/test-${file[2]}';
      }
    } else if (req.body.isNotEmpty) {
      body = jsonDecode(req.body) as Map<String, dynamic>;
    }
    if (path == '/api/users/login') {
      final u = users.where((u) => u['email'] == body['email']).firstOrNull;
      if (u == null || body['password'] != passwords[u['id']]) {
        return fail(401, 'Invalid email or password');
      }
      return ok('Login successful', {'user': u, 'token': 'tok-${u['id']}'});
    }
    Map<String, dynamic> newUser(Object? createdBy) => {
          'id': 'u${nextId++}', 'name': body['name'], 'email': body['email'], 'role': 'user',
          'image': image, 'createdBy': createdBy, 'createdAt': '2026-12-03T00:00:00.000Z',
        };
    bool emailTaken() => users.any((u) => u['email'] == body['email']);

    if (path == '/api/users/register') {
      // Sign-up: name, email, password (+ image). Returns user + token.
      registerCalls++;
      if (body['name'] == null || body['email'] == null || body['password'] == null) {
        return fail(400, 'Name, email and password are required');
      }
      if (emailTaken()) return fail(409, 'Email is already registered');
      final u = newUser(null);
      users.add(u);
      passwords[u['id'] as String] = body['password'] as String;
      return ok('User registered successfully', {'user': u, 'token': 'tok-${u['id']}'});
    }
    // The logged-in user, looked up in the current list (so role changes apply at once).
    final me = users.where((u) => req.headers['Authorization'] == 'Bearer tok-${u['id']}').firstOrNull;
    if (me == null) return fail(401, 'Not authorized, token missing');
    if (path == '/api/users/profile') return ok('Profile fetched', me);
    if (path == '/api/users' && req.method == 'POST') {
      // Create User: name, email (+ image), no password, no token in the response.
      createCalls++;
      lastCreateHadPassword = body.containsKey('password');
      if (body['name'] == null || body['email'] == null) {
        return fail(400, 'Name and email are required');
      }
      if (emailTaken()) return fail(409, 'Email is already registered');
      final u = newUser(me['id']);
      users.add(u);
      return http.Response(
          jsonEncode({'success': true, 'message': 'User created successfully', 'data': u}), 201);
    }
    if (path == '/api/users') return ok('Users fetched', users);
    final id = path.split('/').last;
    // Like the backend: any logged-in user may edit/delete any user.
    final i = users.indexWhere((u) => u['id'] == id);
    if (i == -1) return fail(404, 'User not found');
    switch (req.method) {
      case 'GET':
        return ok('User fetched', users[i]);
      case 'PUT':
        if (body.containsKey('email') &&
            users.any((u) => u['email'] == body['email'] && u['id'] != id)) {
          return fail(409, 'Duplicate value already exists');
        }
        if (body.containsKey('password')) passwords[id] = body['password'] as String;
        lastPutBody = body;
        users[i] = {
          ...users[i],
          for (final k in const ['name', 'email'])
            if (body.containsKey(k)) k: body[k],
          // Like the backend: a new image replaces the old one; removeImage clears it.
          'image': ?image,
          if (image == null && body['removeImage'] == 'true') 'image': null,
        };
        return ok('User updated', users[i]);
      case 'DELETE':
        users.removeAt(i);
        return ok('User deleted', null);
    }
    return fail(404, 'Not found');
  });
}

/// The card in the users list that shows [name].
Finder userRow(String name) => find.widgetWithText(UserCard, name);

Finder inRow(String name, Finder matching) =>
    find.descendant(of: userRow(name), matching: matching);

Future<void> startApp(WidgetTester tester) async {
  // Phone-sized screen (like the 23128PC33I), so all user cards fit.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  Get.reset();
  final api = await ApiService(client: fakeServer()).init();
  Get.put(api, permanent: true);
  await tester.pumpWidget(const MyApp());
  await tester.pumpAndSettle();
}

Future<void> login(
  WidgetTester tester, {
  String email = 'niraj@example.com',
  String password = 'secret123',
}) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Email'), email);
  await tester.enterText(find.widgetWithText(TextFormField, 'Password'), password);
  await tester.tap(find.widgetWithText(FilledButton, 'Login'));
  await tester.pumpAndSettle();
}

/// The profile card at the top of the Users screen.
Finder get profileCard => find.ancestor(of: find.text('My Profile'), matching: find.byType(Card));

Finder inProfile(Finder matching) => find.descendant(of: profileCard, matching: matching);

void main() {
  testWidgets('Login form validates and opens register', (tester) async {
    await startApp(tester);

    expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
    expect(Get.isRegistered<LoginController>(), isTrue);

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pump();
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Register'), findsOneWidget);
    expect(Get.isRegistered<RegisterController>(), isTrue);

    // Closing the route deletes its controller (GetX binding).
    Get.back();
    await tester.pumpAndSettle();
    expect(Get.isRegistered<RegisterController>(), isFalse);
  });

  testWidgets('Wrong password shows the API error message', (tester) async {
    await startApp(tester);
    await login(tester, password: 'wrongpass');
    expect(find.text('Invalid email or password'), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
  });

  testWidgets('Profile is at the top, not in the list', (tester) async {
    await startApp(tester);
    await login(tester);

    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
    expect(Get.isRegistered<LoginController>(), isFalse);

    // Profile card with your details and role
    expect(profileCard, findsOneWidget);
    expect(inProfile(find.text('Niraj')), findsOneWidget);
    expect(inProfile(find.text('niraj@example.com')), findsOneWidget);
    expect(inProfile(find.text('Edit Profile')), findsOneWidget);
    expect(inProfile(find.text('Delete Account')), findsOneWidget);

    // The list has everyone except you
    expect(find.widgetWithText(UsersHeader, '(2)'), findsOneWidget);
    expect(userRow('Asha'), findsOneWidget);
    expect(userRow('Meera'), findsOneWidget);
    expect(userRow('Niraj'), findsNothing);
  });

  testWidgets('Normal user: add user, edit and delete own profile', (tester) async {
    await startApp(tester);
    await login(tester);

    // Create
    await tester.tap(find.text('Add User'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ravi');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ravi@example.com');
    await tester.tap(find.widgetWithText(FilledButton, 'Create User'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
    expect(userRow('Ravi'), findsOneWidget);
    expect(find.widgetWithText(UsersHeader, '(3)'), findsOneWidget);
    expect(ApiService.to.token.value, 'tok-u1'); // still logged in as Niraj

    // Every user in the list has Edit/Delete; the one you added is labelled
    expect(inRow('Ravi', find.text('Added by you')), findsOneWidget);
    expect(inRow('Asha', find.text('Added by you')), findsNothing);
    for (final name in ['Ravi', 'Asha', 'Meera']) {
      expect(inRow(name, find.byTooltip('Edit')), findsOneWidget);
      expect(inRow(name, find.byTooltip('Delete')), findsOneWidget);
    }

    // Detail screen of any user has Edit/Delete too
    await tester.tap(find.text('Asha'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'User Details'), findsOneWidget);
    expect(find.byTooltip('Edit'), findsOneWidget);
    expect(find.byTooltip('Delete'), findsOneWidget);
    Get.back();
    await tester.pumpAndSettle();

    // Edit the user you added (name + password)
    await tester.tap(inRow('Ravi', find.byTooltip('Edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ravi Shah');
    await tester.enterText(find.widgetWithText(TextFormField, 'New password'), 'ravipass1');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(userRow('Ravi Shah'), findsOneWidget);

    // Their detail screen also has Edit/Delete; delete from there
    await tester.tap(find.text('Ravi Shah'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
    expect(userRow('Ravi Shah'), findsNothing);
    expect(find.widgetWithText(UsersHeader, '(2)'), findsOneWidget);
    expect(ApiService.to.token.value, 'tok-u1'); // still logged in

    // Edit own profile from the top card
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Niraj Kumar');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(inProfile(find.text('Niraj Kumar')), findsOneWidget);
    expect(userRow('Niraj Kumar'), findsNothing);

    // Delete own account: confirm, then logged out
    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
    expect(Get.isRegistered<UsersController>(), isFalse);
    expect(ApiService.to.isLoggedIn, isFalse);
  });

  testWidgets('Normal user can edit and delete a user they did not add', (tester) async {
    await startApp(tester);
    await login(tester);

    // Edit Asha (signed up herself, not added by Niraj)
    await tester.tap(inRow('Asha', find.byTooltip('Edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Asha Rao');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(userRow('Asha Rao'), findsOneWidget);

    // Reload from the server: the change was saved
    UsersController.to.fetchUsers();
    await tester.pumpAndSettle();
    expect(userRow('Asha Rao'), findsOneWidget);

    // Delete her: removed, still logged in
    await tester.tap(inRow('Asha Rao', find.byTooltip('Delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(userRow('Asha Rao'), findsNothing);
    expect(ApiService.to.token.value, 'tok-u1');
  });

  testWidgets('Admin: add, edit and delete users in the list', (tester) async {
    await startApp(tester);
    await login(tester, email: 'meera@example.com');

    expect(UsersController.to.amAdmin, isTrue);

    // Add a user: it gets Edit/Delete like every other row
    await tester.tap(find.text('Add User'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ravi');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ravi@example.com');
    await tester.tap(find.widgetWithText(FilledButton, 'Create User'));
    await tester.pumpAndSettle();
    for (final name in ['Niraj', 'Asha', 'Ravi']) {
      expect(inRow(name, find.byTooltip('Edit')), findsOneWidget);
      expect(inRow(name, find.byTooltip('Delete')), findsOneWidget);
    }

    // Edit the added user
    await tester.tap(inRow('Ravi', find.byTooltip('Edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ravi Shah');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(userRow('Ravi Shah'), findsOneWidget);

    // Delete the added user from the list: admin stays logged in
    await tester.tap(inRow('Ravi Shah', find.byTooltip('Delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(userRow('Ravi Shah'), findsNothing);
    expect(ApiService.to.token.value, 'tok-u3');

    // Delete another user from their detail screen: back to the list
    await tester.tap(find.text('Asha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
    expect(userRow('Asha'), findsNothing);
    expect(UsersController.to.others.map((u) => u.name), ['Niraj']);
    expect(ApiService.to.isLoggedIn, isTrue);
  });

  testWidgets('Edit profile: change password, duplicate email shows 409', (tester) async {
    await startApp(tester);
    await login(tester);

    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();

    // Too-short new password is rejected by the form.
    await tester.enterText(find.widgetWithText(TextFormField, 'New password'), '123');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('At least 6 characters'), findsOneWidget);

    // Email already used by Asha -> server 409 message, stays on the edit screen.
    await tester.enterText(find.widgetWithText(TextFormField, 'New password'), '');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'asha@example.com');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Duplicate value already exists'), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Edit User'), findsOneWidget);

    // Change only the password.
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'niraj@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'New password'), 'newpass123');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
    expect(find.text('User and password updated'), findsOneWidget);

    // Old password no longer works, the new one does.
    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();
    await login(tester);
    expect(find.text('Invalid email or password'), findsOneWidget);
    await login(tester, password: 'newpass123');
    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
  });

  testWidgets('Add User calls POST /api/users: name, email, image, no password', (tester) async {
    await startApp(tester);
    await login(tester);

    await tester.tap(find.text('Add User'));
    await tester.pumpAndSettle();
    expect(find.text('Add photo (optional)'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Password'), findsNothing);

    // Stand-in for picking a photo from the gallery (a real 1x1 PNG).
    Get.find<RegisterController>().image.value = ImageUpload(
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII='),
      'photo.png',
    );
    await tester.pumpAndSettle();
    expect(find.text('Change photo'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ravi');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ravi@example.com');
    await tester.tap(find.widgetWithText(FilledButton, 'Create User'));
    await tester.pumpAndSettle();

    // The Create User API was used (not Register), without a password
    expect(createCalls, 1);
    expect(registerCalls, 0);
    expect(lastCreateHadPassword, isFalse);
    expect(ApiService.to.token.value, 'tok-u1'); // still logged in as Niraj

    // Created with the image; the list shows the Cloudinary URL as-is.
    expect(find.text('User "Ravi" created'), findsOneWidget);
    final ravi = UsersController.to.users.firstWhere((u) => u.name == 'Ravi');
    expect(ravi.createdBy, 'u1');
    expect(ravi.imageUrl, 'https://res.cloudinary.com/demo/image/upload/test-photo.png');
    final img = tester.widget<Image>(inRow('Ravi', find.byType(Image)));
    expect((img.image as NetworkImage).url, ravi.imageUrl);

    // Users without an image still show their first letter.
    expect(inRow('Asha', find.text('A')), findsOneWidget);
  });

  testWidgets('Add User without image still works (JSON)', (tester) async {
    await startApp(tester);
    await login(tester);
    await tester.tap(find.text('Add User'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ravi');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ravi@example.com');
    await tester.tap(find.widgetWithText(FilledButton, 'Create User'));
    await tester.pumpAndSettle();
    final ravi = UsersController.to.users.firstWhere((u) => u.name == 'Ravi');
    expect(ravi.image, isNull);
    expect(inRow('Ravi', find.text('R')), findsOneWidget);
  });

  testWidgets('Register calls POST /api/users/register with password and logs in', (tester) async {
    await startApp(tester);

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
    Get.find<RegisterController>().image.value = ImageUpload(
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII='),
      'me.png',
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Kiran');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'kiran@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'kiran123');
    await tester.tap(find.widgetWithText(FilledButton, 'Register'));
    await tester.pumpAndSettle();

    expect(registerCalls, 1);
    expect(createCalls, 0);
    // Logged in as the new user, with their photo in the profile card
    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
    expect(inProfile(find.text('Kiran')), findsOneWidget);
    expect(UsersController.to.me.value!.imageUrl,
        'https://res.cloudinary.com/demo/image/upload/test-me.png');

    // The password works for login
    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();
    await login(tester, email: 'kiran@example.com', password: 'kiran123');
    expect(inProfile(find.text('Kiran')), findsOneWidget);
  });

  testWidgets('Edit user: change photo, then remove it', (tester) async {
    await startApp(tester);
    await login(tester);

    // No photo yet
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Add photo (optional)'), findsOneWidget);

    // Stand-in for picking a photo from the gallery (a real 1x1 PNG).
    Get.find<EditUserController>().newImage.value = ImageUpload(
      base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII='),
      'new.png',
    );
    await tester.pumpAndSettle();
    expect(find.text('Change photo'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Only the photo was sent (name/email unchanged), and the profile shows it.
    expect(lastPutBody.keys, isEmpty);
    expect(find.widgetWithText(AppBar, 'Users'), findsOneWidget);
    expect(find.text('User updated'), findsOneWidget);
    expect(UsersController.to.me.value!.imageUrl,
        'https://res.cloudinary.com/demo/image/upload/test-new.png');

    // Edit again: the current photo is shown; remove it via the bottom sheet.
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Change photo'), findsOneWidget);
    await tester.tap(find.text('Change photo'));
    await tester.pumpAndSettle();
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    await tester.tap(find.text('Remove image'));
    await tester.pumpAndSettle();
    expect(find.text('Add photo (optional)'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(lastPutBody, {'removeImage': 'true'});
    expect(UsersController.to.me.value!.imageUrl, isNull);
    expect(inProfile(find.text('N')), findsOneWidget); // back to the first letter
  });

  testWidgets('Logout returns to login', (tester) async {
    await startApp(tester);
    await login(tester);
    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
    expect(ApiService.to.isLoggedIn, isFalse);
  });
}
