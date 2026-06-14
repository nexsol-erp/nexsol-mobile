/// POST /api/login response from Nexsol backend
class LoginResponse {
  const LoginResponse({
    required this.success,
    required this.message,
    required this.tenancyId,
    required this.roles,
    required this.token,
  });

  final bool success;
  final String message;
  final String tenancyId;
  final List<String> roles;
  final String token;

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      tenancyId: json['tenancyId'] as String? ?? '',
      roles: (json['roles'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      token: json['token'] as String? ?? '',
    );
  }
}
