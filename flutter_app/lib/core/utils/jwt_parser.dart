import 'dart:convert';

String? extractRoleFromJwt(String? token) {
  if (token == null || token.isEmpty) return null;
  final parts = token.split('.');
  if (parts.length < 2) return null;
  try {
    final normalized = base64Url.normalize(parts[1]);
    final payload = utf8.decode(base64Url.decode(normalized));
    final jsonMap = json.decode(payload) as Map<String, dynamic>;
    final role = jsonMap['role'];
    if (role is String && role.isNotEmpty) return role;
    return null;
  } catch (_) {
    return null;
  }
}
