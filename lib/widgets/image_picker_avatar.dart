import 'package:material_ui/material_ui.dart';

/// Round photo with a camera badge and a text button below; tapping either
/// calls [onTap]. Shows [image] if given, otherwise a person icon.
class ImagePickerAvatar extends StatelessWidget {
  const ImagePickerAvatar({
    super.key,
    required this.image,
    required this.onTap,
    this.enabled = true,
  });

  final ImageProvider? image;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final img = image;
    return Column(
      children: [
        Stack(
          children: [
            InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled ? onTap : null,
              child: CircleAvatar(
                radius: 52,
                backgroundColor: scheme.primaryContainer,
                backgroundImage: img,
                // A photo that fails to load just leaves the coloured circle.
                onBackgroundImageError: img == null ? null : (_, _) {},
                child: img == null
                    ? Icon(Icons.person, size: 56, color: scheme.onPrimaryContainer)
                    : null,
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: CircleAvatar(
                radius: 18,
                backgroundColor: scheme.primary,
                child: Icon(Icons.camera_alt, size: 18, color: scheme.onPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: enabled ? onTap : null,
          child: Text(img == null ? 'Add photo (optional)' : 'Change photo'),
        ),
      ],
    );
  }
}
