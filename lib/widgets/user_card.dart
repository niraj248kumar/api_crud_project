import 'package:material_ui/material_ui.dart';

import '../models/user.dart';
import 'user_avatar.dart';

/// Colours of the user card design (light card, mint accents).
class _C {
  static const title = Color(0xFF0F172A);
  static const text = Color(0xFF64748B);
  static const mint = Color(0xFF34C77B);
  static const mintBorder = Color(0xFFCFF1DE);
  static const mintBg = Color(0xFFE6F8EE);
  static const blue = Color(0xFF2563EB);
  static const blueBg = Color(0xFFE8F0FE);
  static const red = Color(0xFFDC2626);
  static const redBg = Color(0xFFFDECEC);
}

/// "Users (3)" heading with the count in a mint pill.
class UsersHeader extends StatelessWidget {
  const UsersHeader({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        children: [
          Text(
            'Users',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800, color: _C.title),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _C.mintBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '($count)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF15803D),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One user in the list: photo, name, email, and Edit / Delete buttons.
class UserCard extends StatelessWidget {
  const UserCard({
    super.key,
    required this.user,
    this.addedByMe = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final User user;
  final bool addedByMe;
  final VoidCallback? onTap;

  /// Null hides the button.
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(20);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: _C.mintBorder, width: 1.2),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Colors.white, _C.mintBg],
          stops: [0, 0.55, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: _C.mint.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Photo with a mint ring
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: _C.mint),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                    child: UserAvatar(
                      user: user,
                      radius: 28,
                      textStyle: theme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user.name,
                              overflow: TextOverflow.ellipsis,
                              style: theme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: _C.title,
                              ),
                            ),
                          ),
                          if (user.isAdmin) ...[
                            const SizedBox(width: 6),
                            const _Tag(label: 'Admin'),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      _InfoLine(icon: Icons.mail_outline, text: user.email),
                      if (addedByMe) ...[
                        const SizedBox(height: 2),
                        const _InfoLine(
                          icon: Icons.person_add_alt_1_outlined,
                          text: 'Added by you',
                          color: Color(0xFF15803D),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onEdit != null) ...[
                  const SizedBox(width: 8),
                  _SquareButton(
                    tooltip: 'Edit',
                    icon: Icons.edit,
                    color: _C.blue,
                    background: _C.blueBg,
                    onPressed: onEdit!,
                  ),
                ],
                if (onDelete != null) ...[
                  const SizedBox(width: 10),
                  _SquareButton(
                    tooltip: 'Delete',
                    icon: Icons.delete,
                    color: _C.red,
                    background: _C.redBg,
                    onPressed: onDelete!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text, this.color = _C.text});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: _C.mintBg, borderRadius: BorderRadius.circular(10)),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: const Color(0xFF15803D),
            ),
      ),
    );
  }
}

/// Rounded square tinted button (blue Edit, red Delete).
class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.background,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final Color background;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: Border.all(color: color.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}
