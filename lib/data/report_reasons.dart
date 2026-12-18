/// Fixed report reason taxonomy for v1 safety.
abstract final class ReportReasons {
  static const harassment = 'Harassment or abuse';
  static const spam = 'Fake or spam profile';
  static const inappropriate = 'Inappropriate content';
  static const underage = 'Suspected underage';
  static const other = 'Other';

  static const all = <String>[
    harassment,
    spam,
    inappropriate,
    underage,
    other,
  ];
}
