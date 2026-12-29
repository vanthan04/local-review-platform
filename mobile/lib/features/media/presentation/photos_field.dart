import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/core/errors/app_exception.dart';
import 'package:local_review/features/media/data/photo_picker.dart';
import 'package:local_review/features/media/presentation/photo_uploads.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/error_message.dart';
import 'package:material_ui/material_ui.dart';

/// Chooses photos and shows their upload progress. The form is valid only
/// when every photo has been uploaded.
class PhotosField extends ConsumerWidget {
  const PhotosField({
    required this.uploads,
    required this.addLabel,
    this.helper,
    super.key,
  });

  final PhotoUploads uploads;
  final String addLabel;
  final String? helper;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final photos = await ref
          .read(photoPickerProvider)
          .pick(limit: uploads.remaining);
      if (context.mounted) uploads.addAll(photos);
    } on AppException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(errorMessage(l10n, error))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final errorStyle = TextStyle(color: theme.colorScheme.error);
    return FormField<void>(
      validator: (_) {
        if (uploads.isUploading) return l10n.photosUploading;
        return uploads.error == null ? null : l10n.photosFailed;
      },
      builder: (field) => ListenableBuilder(
        listenable: uploads,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            if (uploads.photos.isNotEmpty)
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final photo in uploads.photos)
                    _Thumbnail(
                      key: ObjectKey(photo),
                      photo: photo,
                      onRetry: () => uploads.retry(photo),
                      onRemove: () => uploads.remove(photo),
                    ),
                ],
              ),
            if (uploads.remaining > 0)
              OutlinedButton.icon(
                onPressed: () => _pick(context, ref),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(addLabel),
              ),
            if (helper case final helper?)
              Text(helper, style: theme.textTheme.bodySmall),
            if (uploads.error case final error?)
              Semantics(
                liveRegion: true,
                child: Text(errorMessage(l10n, error), style: errorStyle),
              ),
            if (field.errorText case final error?)
              if (uploads.isUploading || uploads.error != null)
                Text(error, style: errorStyle),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.photo,
    required this.onRetry,
    required this.onRemove,
    super.key,
  });

  static const double _size = 112;

  final PhotoUpload photo;
  final VoidCallback onRetry;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: SizedBox.square(
        dimension: _size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(
              image: ResizeImage(photo.image, width: 336),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
            if (photo.mediaId == null) const ColoredBox(color: Colors.black38),
            if (photo.isUploading)
              Center(
                child: CircularProgressIndicator(
                  value: photo.progress > 0 && photo.progress < 1
                      ? photo.progress
                      : null,
                  color: Colors.white,
                  semanticsLabel: l10n.photosUploading,
                ),
              ),
            if (photo.error != null)
              Align(
                alignment: Alignment.bottomLeft,
                child: IconButton.filledTonal(
                  onPressed: onRetry,
                  tooltip: l10n.photoRetry,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            Align(
              alignment: Alignment.topRight,
              child: IconButton.filledTonal(
                onPressed: onRemove,
                tooltip: l10n.photoRemove,
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
