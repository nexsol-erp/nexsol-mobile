import 'dart:convert';

class UserProfile {
  const UserProfile({
    required this.username,
    required this.tenancyId,
    required this.roles,
  });

  final String username;
  final String tenancyId;
  final List<String> roles;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      username: json['username'] as String? ?? '',
      tenancyId: json['tenancyId'] as String? ?? '',
      roles: (json['roles'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'username': username,
        'tenancyId': tenancyId,
        'roles': roles,
      };

  String toJsonString() => jsonEncode(toJson());
}
