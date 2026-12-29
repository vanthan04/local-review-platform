import 'package:local_review/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The category and rating of a place on one line.
class PlaceRating extends StatelessWidget {
  const PlaceRating({
    required this.categoryName,
    required this.average,
    required this.count,
    super.key,
  });

  final String categoryName;
  final double average;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rating = count == 0 ? l10n.noReviews : l10n.rating(average, count);
    return Text(
      '$categoryName · $rating',
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}
