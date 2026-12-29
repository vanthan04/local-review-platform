import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_review/app/routes.dart';
import 'package:local_review/app/theme/app_spacing.dart';
import 'package:local_review/features/auth/data/auth_repository.dart';
import 'package:local_review/features/auth/domain/app_user.dart';
import 'package:local_review/features/auth/presentation/auth_controller.dart';
import 'package:local_review/features/auth/presentation/auth_gate.dart';
import 'package:local_review/features/auth/presentation/validators.dart';
import 'package:local_review/features/media/data/media_repository.dart';
import 'package:local_review/features/media/presentation/photo_uploads.dart';
import 'package:local_review/features/media/presentation/photos_field.dart';
import 'package:local_review/features/profile/presentation/user_avatar.dart';
import 'package:local_review/l10n/app_localizations.dart';
import 'package:local_review/shared/widgets/submit_form.dart';
import 'package:material_ui/material_ui.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      AuthGate(builder: (context, user) => _EditProfileForm(user: user));
}

class _EditProfileForm extends ConsumerStatefulWidget {
  const _EditProfileForm({required this.user});

  final AppUser user;

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<_EditProfileForm> {
  late final _displayName = TextEditingController(
    text: widget.user.displayName,
  );
  late final _bio = TextEditingController(text: widget.user.bio);
  late final _avatar = PhotoUploads(
    ref.read(mediaRepositoryProvider),
    purpose: MediaPurpose.avatar,
    limit: 1,
  );
  bool _removeAvatar = false;

  @override
  void dispose() {
    _displayName.dispose();
    _bio.dispose();
    _avatar.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final bio = _bio.text.trim();
    final AvatarChange? avatar = switch (_avatar.mediaIds) {
      [final mediaId] => (mediaId: mediaId),
      _ => _removeAvatar ? (mediaId: null) : null,
    };
    await ref
        .read(authControllerProvider.notifier)
        .updateProfile(
          displayName: _displayName.text.trim(),
          bio: bio.isEmpty ? null : bio,
          avatar: avatar,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).profileSaved)),
    );
    context.go(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SubmitForm(
      title: l10n.editProfile,
      submitLabel: l10n.save,
      onSubmit: _save,
      fields: [
        if (widget.user.avatarUrl != null && !_removeAvatar)
          Row(
            spacing: AppSpacing.md,
            children: [
              UserAvatar(
                name: widget.user.displayName,
                url: widget.user.avatarUrl,
              ),
              Flexible(
                child: TextButton(
                  onPressed: () => setState(() => _removeAvatar = true),
                  child: Text(l10n.removeAvatar),
                ),
              ),
            ],
          ),
        PhotosField(uploads: _avatar, addLabel: l10n.chooseAvatar),
        TextFormField(
          controller: _displayName,
          validator: Validators(l10n).required,
          maxLength: 50,
          decoration: InputDecoration(labelText: l10n.displayName),
        ),
        TextFormField(
          controller: _bio,
          maxLength: 300,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(labelText: l10n.bio),
        ),
      ],
    );
  }
}
