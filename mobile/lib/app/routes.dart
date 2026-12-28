abstract final class AppRoutes {
  static const explore = '/explore';
  static String place(String id) => '$explore/place/$id';
  static const saved = '/saved';
  static const contribute = '/contribute';
  static const addPlace = '/contribute/add';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  /// Areas that need a signed-in user. Exploring stays open to everyone.
  static const _protected = [saved, contribute, profile];

  /// Screens that make no sense once signed in.
  static const _signedOutOnly = [login, register, forgotPassword];

  static bool isProtected(String path) =>
      _protected.any((root) => path == root || path.startsWith('$root/'));

  /// Decides where to go instead of [uri], or null to stay.
  static String? redirect(
    Uri uri, {
    required bool signedIn,
    required bool signedOut,
  }) {
    if (signedOut && isProtected(uri.path)) {
      return Uri(path: login, queryParameters: {'from': uri.path}).toString();
    }
    if (signedIn && _signedOutOnly.contains(uri.path)) {
      final from = uri.queryParameters['from'];
      return from != null && isProtected(from) ? from : explore;
    }
    return null;
  }
}
