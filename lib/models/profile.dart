import '../data/looking_for.dart';
import 'discover_show_me.dart';

class AthleteProfile {
  const AthleteProfile({
    required this.id,
    required this.displayName,
    required this.birthDate,
    required this.sports,
    this.gender,
    this.bio = '',
    this.city = 'Cebu City',
    this.vo2max,
    this.easyPace,
    this.lookingFor,
    this.raceName,
    this.raceDate,
    this.photoUrls = const [],
    this.showMe = DiscoverShowMe.everyone,
    this.onboardingComplete = false,
  });

  final String id;
  final String displayName;
  final DateTime birthDate;
  final String? gender;
  final String bio;
  final String city;
  final List<String> sports;
  final double? vo2max;
  /// Optional easy pace label, e.g. `5:20 /km`.
  final String? easyPace;
  /// Training Partner | Race Prep | Pace Buddy.
  final String? lookingFor;
  final String? raceName;
  final DateTime? raceDate;
  final List<String> photoUrls;
  /// Discover filter: women | men | everyone (see [DiscoverShowMe]).
  final String showMe;
  final bool onboardingComplete;

  int get age {
    final now = DateTime.now();
    var years = now.year - birthDate.year;
    final hadBirthday = now.month > birthDate.month ||
        (now.month == birthDate.month && now.day >= birthDate.day);
    if (!hadBirthday) years -= 1;
    return years;
  }

  String get primaryPhoto =>
      photoUrls.isNotEmpty ? photoUrls.first : '';

  AthleteProfile copyWith({
    String? id,
    String? displayName,
    DateTime? birthDate,
    String? gender,
    String? bio,
    String? city,
    List<String>? sports,
    double? vo2max,
    bool clearVo2max = false,
    String? easyPace,
    bool clearEasyPace = false,
    String? lookingFor,
    bool clearLookingFor = false,
    String? raceName,
    bool clearRaceName = false,
    DateTime? raceDate,
    bool clearRaceDate = false,
    List<String>? photoUrls,
    String? showMe,
    bool? onboardingComplete,
  }) {
    return AthleteProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      bio: bio ?? this.bio,
      city: city ?? this.city,
      sports: sports ?? this.sports,
      vo2max: clearVo2max ? null : (vo2max ?? this.vo2max),
      easyPace: clearEasyPace ? null : (easyPace ?? this.easyPace),
      lookingFor: clearLookingFor
          ? null
          : LookingFor.normalize(lookingFor ?? this.lookingFor),
      raceName: clearRaceName ? null : (raceName ?? this.raceName),
      raceDate: clearRaceDate ? null : (raceDate ?? this.raceDate),
      photoUrls: photoUrls ?? this.photoUrls,
      showMe: DiscoverShowMe.normalize(showMe ?? this.showMe),
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    );
  }

  Map<String, dynamic> toRow() => {
        'id': id,
        'display_name': displayName,
        'birth_date': birthDate.toIso8601String().split('T').first,
        'gender': gender,
        'bio': bio,
        'city': city,
        'sports': sports,
        'vo2max': vo2max,
        'easy_pace': easyPace,
        'looking_for': LookingFor.normalize(lookingFor),
        'race_name': raceName,
        'race_date': raceDate?.toIso8601String().split('T').first,
        'photo_urls': photoUrls,
        'show_me': DiscoverShowMe.normalize(showMe),
        'onboarding_complete': onboardingComplete,
      };

  factory AthleteProfile.fromRow(Map<String, dynamic> row) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      return DateTime.tryParse(v.toString());
    }

    final sportsRaw = row['sports'];
    final photosRaw = row['photo_urls'];

    return AthleteProfile(
      id: row['id'].toString(),
      displayName: (row['display_name'] ?? '') as String,
      birthDate: parseDate(row['birth_date']) ?? DateTime(2000, 1, 1),
      gender: row['gender'] as String?,
      bio: (row['bio'] ?? '') as String,
      city: (row['city'] ?? 'Cebu City') as String,
      sports: sportsRaw is List
          ? sportsRaw.map((e) => e.toString()).toList()
          : const [],
      vo2max: row['vo2max'] == null
          ? null
          : double.tryParse(row['vo2max'].toString()),
      easyPace: row['easy_pace'] as String?,
      lookingFor: LookingFor.normalize(row['looking_for']?.toString()),
      raceName: row['race_name'] as String?,
      raceDate: parseDate(row['race_date']),
      photoUrls: photosRaw is List
          ? photosRaw.map((e) => e.toString()).toList()
          : const [],
      showMe: DiscoverShowMe.normalize(row['show_me']?.toString()),
      onboardingComplete: (row['onboarding_complete'] as bool?) ?? false,
    );
  }
}
