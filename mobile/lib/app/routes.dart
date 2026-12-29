abstract final class AppRoutes {
  static const explore = '/explore';

  /// The place opens inside the tab it was chosen in.
  static String place(String id, {String tab = explore}) => '$tab/place/$id';

  /// [place] is the location of the place's own screen.
  static String review(String place) => '$place/review';
  static String suggestEdit(String place) => '$place/suggest';
  static const saved = '/saved';
  static const contribute = '/contribute';
  static const addPlace = '/contribute/add';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const activity = '/profile/activity';
  static const moderation = '/profile/moderation';
  static const deleteAccount = '/profile/delete';
  static const privacy = '/privacy';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  /// Areas that need a signed-in user. Exploring stays open to everyone.
  static const _protected = [saved, contribute, profile];

  /// Screens that make no sense once signed in.
  static const _signedOutOnly = [login, register, forgotPassword];

  static final _place = RegExp('^$explore/place/[^/]+\$');
  static final _placeForm = RegExp('^$explore/place/[^/]+/(review|suggest)\$');

  static bool isProtected(String path) =>
      _protected.any((root) => path == root || path.startsWith('$root/')) ||
      _placeForm.hasMatch(path);

  /// Signs in, then returns to [path].
  static String loginTo(String path) =>
      Uri(path: login, queryParameters: {'from': path}).toString();

  /// Decides where to go instead of [uri], or null to stay.
  static String? redirect(
    Uri uri, {
    required bool signedIn,
    required bool signedOut,
  }) {
    if (signedOut && isProtected(uri.path)) {
      return loginTo(uri.path);
    }
    if (signedIn && _signedOutOnly.contains(uri.path)) {
      final from = uri.queryParameters['from'];
      return from != null && (isProtected(from) || _place.hasMatch(from))
          ? from
          : explore;
    }
    return null;
  }
}
