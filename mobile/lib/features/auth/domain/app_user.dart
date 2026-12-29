import 'package:flutter/foundation.dart';

@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.username,
    required this.displayName,
    this.isModerator = false,
    this.bio,
    this.avatarUrl,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    email: json['email'] as String,
    username: json['username'] as String,
    displayName: json['displayName'] as String,
    isModerator: json['role'] == 'MODERATOR' || json['role'] == 'ADMIN',
    bio: json['bio'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
  );

  final String id;
  final String email;
  final String username;
  final String displayName;

  /// Only decides what the app shows. The API checks every request.
  final bool isModerator;
  final String? bio;

  /// Works for a limited time.
  final String? avatarUrl;
}
