/// Қазақша күн мен ай атаулары.
library;

const months = [
  'қаңтар', 'ақпан', 'наурыз', 'сәуір', 'мамыр', 'маусым',
  'шілде', 'тамыз', 'қыркүйек', 'қазан', 'қараша', 'желтоқсан',
];
const monthsLoc = [
  'қаңтарда', 'ақпанда', 'наурызда', 'сәуірде', 'мамырда', 'маусымда',
  'шілдеде', 'тамызда', 'қыркүйекте', 'қазанда', 'қарашада', 'желтоқсанда',
];
const weekdays = ['Дүйсенбі', 'Сейсенбі', 'Сәрсенбі', 'Бейсенбі', 'Жұма', 'Сенбі', 'Жексенбі'];
const weekdaysLoc = ['Дүйсенбіде', 'Сейсенбіде', 'Сәрсенбіде', 'Бейсенбіде', 'Жұмада', 'Сенбіде', 'Жексенбіде'];

/// «Бейсенбі, 3 желтоқсан»
String kzHeaderDate(DateTime d) => '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';

String kzDay(DateTime d) => '${d.day} ${months[d.month - 1]}';

/// «16–18 желтоқсан», «29 желтоқсан – 7 қаңтар», «22 наурыз»
String kzRange(DateTime from, DateTime to) {
  if (from.year == to.year && from.month == to.month) {
    return from.day == to.day ? kzDay(from) : '${from.day}–${to.day} ${months[from.month - 1]}';
  }
  return '${kzDay(from)} – ${kzDay(to)}';
}

String kzDaysLeft(int days) => switch (days) {
      0 => 'бүгін',
      1 => 'ертең',
      _ => '$days күн',
    };
