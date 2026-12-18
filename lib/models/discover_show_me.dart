/// Who the signed-in athlete wants to see on Discover (show-me only).
abstract final class DiscoverShowMe {
  static const everyone = 'everyone';
  static const women = 'women';
  static const men = 'men';

  static const values = <String>[women, men, everyone];

  static String normalize(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    if (values.contains(v)) return v;
    return everyone;
  }

  static String label(String value) {
    switch (normalize(value)) {
      case women:
        return 'Women';
      case men:
        return 'Men';
      default:
        return 'Everyone';
    }
  }

  /// Maps preference → profile `gender` values that should appear in the deck.
  static bool matches(String showMe, String? gender) {
    switch (normalize(showMe)) {
      case women:
        return gender == 'female';
      case men:
        return gender == 'male';
      default:
        return true;
    }
  }
}
