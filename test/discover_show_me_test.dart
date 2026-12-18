import 'package:flutter_test/flutter_test.dart';
import 'package:vo2match/models/discover_show_me.dart';

void main() {
  group('DiscoverShowMe', () {
    test('normalizes unknown to everyone', () {
      expect(DiscoverShowMe.normalize(null), DiscoverShowMe.everyone);
      expect(DiscoverShowMe.normalize(''), DiscoverShowMe.everyone);
      expect(DiscoverShowMe.normalize('Women'), DiscoverShowMe.women);
    });

    test('matches gender filters', () {
      expect(DiscoverShowMe.matches(DiscoverShowMe.women, 'female'), isTrue);
      expect(DiscoverShowMe.matches(DiscoverShowMe.women, 'male'), isFalse);
      expect(DiscoverShowMe.matches(DiscoverShowMe.men, 'male'), isTrue);
      expect(DiscoverShowMe.matches(DiscoverShowMe.men, 'female'), isFalse);
      expect(
        DiscoverShowMe.matches(DiscoverShowMe.everyone, 'nonbinary'),
        isTrue,
      );
      expect(DiscoverShowMe.matches(DiscoverShowMe.everyone, null), isTrue);
    });
  });
}
