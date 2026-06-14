import 'dart:convert';

class JwtDecoder {
  /// Returns the decoded payload map, or null if the token is invalid.
  static Map<String, dynamic>? decode(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Extracts the list of allowed branch codes from the JWT `branches` claim.
  /// Each entry may be a plain string (branch code) or an object with a code field.
  /// Returns an empty list if the claim is absent — callers treat that as "all branches allowed".
  static List<String> allowedBranchCodes(String token) {
    final payload = decode(token);
    if (payload == null) return [];

    final raw = payload['branches'];
    if (raw == null) return [];
    if (raw is! List) return [];

    return raw
        .map((b) {
          if (b is String) return b.trim();
          if (b is Map) {
            final code = b['branchCode'] ?? b['code'] ?? b['branch'] ??
                b['value'] ?? b['id'] ?? '';
            return code.toString().trim();
          }
          return b.toString().trim();
        })
        .where((c) => c.isNotEmpty)
        .toList();
  }
}
