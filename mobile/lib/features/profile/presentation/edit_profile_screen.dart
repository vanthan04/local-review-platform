import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/submit_form.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_gate.dart';
import '../../auth/presentation/validators.dart';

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

  @override
  void dispose() {
    _displayName.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final bio = _bio.text.trim();
    await ref
        .read(authControllerProvider.notifier)
        .updateProfile(
          displayName: _displayName.text.trim(),
          bio: bio.isEmpty ? null : bio,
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
