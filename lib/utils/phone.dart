/// Приводит номер к виду +77011234567.
String normalizePhone(String raw) {
  final s = raw.replaceAll(RegExp(r'[^0-9+]'), '');
  if (s.startsWith('+')) return s;
  if (s.length == 11 && (s.startsWith('8') || s.startsWith('7'))) {
    return '+7${s.substring(1)}';
  }
  if (s.length == 10) return '+7$s';
  return s;
}

/// Kazakhstan shares the +7 country code with Russia. This app accepts only
/// the 10-digit national number format after the +7 prefix.
bool isValidPhone(String raw) =>
    RegExp(r'^\+7\d{10}$').hasMatch(normalizePhone(raw));
