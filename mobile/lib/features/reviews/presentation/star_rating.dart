import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const maxStars = 5;

class StarRating extends StatelessWidget {
  const StarRating({required this.rating, super.key});

  final int rating;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).stars(rating),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= maxStars; star++)
          Icon(
            star <= rating ? Icons.star : Icons.star_border,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
      ],
    ),
  );
}

/// Chooses 1 to 5 stars. Nothing is chosen for the user.
class StarRatingField extends StatelessWidget {
  const StarRatingField({
    required this.initialValue,
    required this.onChanged,
    super.key,
  });

  final int? initialValue;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FormField<int>(
      initialValue: initialValue,
      validator: (rating) => rating == null ? l10n.ratingRequired : null,
      builder: (field) => Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var star = 1; star <= maxStars; star++)
                IconButton(
                  onPressed: () {
                    field.didChange(star);
                    onChanged(star);
                  },
                  tooltip: l10n.stars(star),
                  isSelected: star == field.value,
                  iconSize: 36,
                  color: theme.colorScheme.primary,
                  selectedIcon: const Icon(Icons.star),
                  icon: Icon(
                    star <= (field.value ?? 0) ? Icons.star : Icons.star_border,
                  ),
                ),
            ],
          ),
          if (field.errorText case final error?)
            Text(error, style: TextStyle(color: theme.colorScheme.error)),
        ],
      ),
    );
  }
}
