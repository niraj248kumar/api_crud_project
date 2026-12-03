import 'package:material_ui/material_ui.dart';

import '../models/user.dart';

/// The user's uploaded image, or the first letter of their name if there is
/// no image (or it fails to load).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.radius = 20, this.textStyle});

  final User user;
  final double radius;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final url = user.imageUrl;
    final letter = Text(user.initial, style: textStyle);
    if (url == null) return CircleAvatar(radius: radius, child: letter);

    return CircleAvatar(
      radius: radius,
      child: ClipOval(
        child: Image.network(
          url,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Center(child: letter),
          loadingBuilder: (_, child, progress) => progress == null
              ? child
              : SizedBox(
                  width: radius,
                  height: radius,
                  child: const CircularProgressIndicator(strokeWidth: 2),
                ),
        ),
      ),
    );
  }
}
