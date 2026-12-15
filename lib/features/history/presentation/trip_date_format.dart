/// How a finished ride's date reads on the history card: "السبت، 23 نوفمبر 2024".
abstract final class TripDateFormat {
  static const _weekdays = <String>[
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const _months = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static String day(DateTime local) =>
      '${_weekdays[local.weekday - 1]}، ${local.day} ${_months[local.month - 1]} ${local.year}';

  /// "05:20 م" / "08:05 ص"
  static String clock(DateTime local) {
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '${hour.toString().padLeft(2, '0')}:$minute ${local.hour < 12 ? 'ص' : 'م'}';
  }
}
