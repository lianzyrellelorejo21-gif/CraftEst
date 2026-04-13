String? emailValidator(String? v) {
  if (v == null || v.isEmpty) return 'Required';
  if (!v.contains('@')) return 'Invalid email';
  return null;
}

String? passwordValidator(String? v) {
  if (v == null || v.isEmpty) return 'Required';
  if (v.length < 8) return 'At least 8 characters';
  return null;
}
