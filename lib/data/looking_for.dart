import 'sports.dart';

/// Normalizes looking-for intent strings.
abstract final class LookingFor {
  static String? normalize(String? raw) {
    if (raw == null) return null;
    final t = raw.trim();
    if (t.isEmpty) return null;
    for (final o in kLookingForOptions) {
      if (o.toLowerCase() == t.toLowerCase()) return o;
    }
    return t;
  }
}
