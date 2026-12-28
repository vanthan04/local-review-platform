import 'package:flutter/foundation.dart';

@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.username,
    required this.displayName,
    this.bio,
    this.avatarUrl,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    email: json['email'] as String,
    username: json['username'] as String,
    displayName: json['displayName'] as String,
    bio: json['bio'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
  );

  final String id;
  final String email;
  final String username;
  final String displayName;
  final String? bio;

  /// Works for a limited time.
  final String? avatarUrl;
}
