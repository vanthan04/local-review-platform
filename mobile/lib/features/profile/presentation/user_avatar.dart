import 'package:material_ui/material_ui.dart';

import '../../auth/domain/app_user.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({required this.user, this.radius = 40, super.key});

  final AppUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = user.avatarUrl;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        foregroundImage: url == null ? null : NetworkImage(url),
        // The initial stays visible when the image cannot be loaded.
        onForegroundImageError: url == null ? null : (_, _) {},
        child: Text(
          user.displayName.characters.first.toUpperCase(),
          style: Theme.of(context).textTheme.headlineMedium,
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}
