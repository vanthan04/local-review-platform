import 'package:material_ui/material_ui.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    required this.name,
    required this.url,
    this.radius = 40,
    super.key,
  });

  final String name;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    final text = Theme.of(context).textTheme;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        foregroundImage: url == null ? null : NetworkImage(url),
        // The initial stays visible when the image cannot be loaded.
        onForegroundImageError: url == null ? null : (_, _) {},
        child: Text(
          name.characters.first.toUpperCase(),
          style: radius < 30 ? text.titleMedium : text.headlineMedium,
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}
