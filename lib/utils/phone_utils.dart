import 'phone.dart' as kazakhstan_phone;

/// Compatibility facade for older screens; keep all phone rules in one place.
String normalizePhone(String value) => kazakhstan_phone.normalizePhone(value);

bool isValidPhone(String value) => kazakhstan_phone.isValidPhone(value);
