import 'package:flutter_test/flutter_test.dart';
import 'package:vo2match/services/profile_service.dart';

void main() {
  group('ProfileService.resolveContentType', () {
    test('normalizes jpeg aliases and falls back from filename', () {
      expect(
        ProfileService.resolveContentType(mimeType: 'image/jpg'),
        'image/jpeg',
      );
      expect(
        ProfileService.resolveContentType(
          mimeType: 'application/octet-stream',
          fileName: 'shot.PNG',
        ),
        'image/png',
      );
      expect(
        ProfileService.resolveContentType(mimeType: null, fileName: 'a.webp'),
        'image/webp',
      );
      expect(
        ProfileService.resolveContentType(mimeType: '', fileName: 'x.heic'),
        'image/heic',
      );
      expect(
        ProfileService.resolveContentType(mimeType: null, fileName: null),
        'image/jpeg',
      );
    });
  });
}
