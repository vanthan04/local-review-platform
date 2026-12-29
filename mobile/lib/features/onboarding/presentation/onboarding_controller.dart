import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_review/core/storage/token_store.dart';

/// Whether the introduction still has to be shown.
class OnboardingController extends AsyncNotifier<bool> {
  static const _key = 'onboarding';

  SecureStorage get _storage => ref.read(secureStorageProvider);

  @override
  Future<bool> build() async {
    try {
      return await _storage.read(_key) == null;
    } on Object {
      // Unreadable: do not show it on every start.
      return false;
    }
  }

  Future<void> finish() async {
    state = const AsyncData(false);
    try {
      await _storage.write(_key, 'done');
    } on Object {
      // It appears once more, which does no harm.
    }
  }
}

final onboardingProvider = AsyncNotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
  retry: (_, _) => null,
);
