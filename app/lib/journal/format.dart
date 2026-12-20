const _months = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];
const weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

String calendarDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';

String pluralDays(int count) {
  final ending = count % 100;
  if (ending >= 11 && ending <= 14) return '$count дней';
  return switch (count % 10) {
    1 => '$count день',
    2 || 3 || 4 => '$count дня',
    _ => '$count дней',
  };
}

String clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
