import 'dart:math';

enum Detail {
  train('Как назывался поезд?', 'На борту'),
  cab('С какой стороны была кабина?', 'Кабина поезда'),
  sign('Какой номер был на столбе?', 'Табличка на столбе'),
  object('Что было рядом с чемоданом?', 'Рядом с чемоданом'),
  sticker('Что было на наклейке?', 'На чемодане'),
  birds('Сколько птиц было в небе?', 'Птицы над поездом'),
  clock('Что показывали часы?', 'Вокзальные часы');

  const Detail(this.prompt, this.caption);
  final String prompt;
  final String caption;
}

enum Luggage {
  camera('Фотоаппарат'),
  hat('Шляпа'),
  parcel('Посылка'),
  thermos('Термос');

  const Luggage(this.label);
  final String label;
}

enum Sticker {
  star('Звезда'),
  bolt('Молния'),
  heart('Сердце'),
  anchor('Якорь');

  const Sticker(this.label);
  final String label;
}

typedef Question = ({Detail detail, List<String> options});

class StationScene {
  StationScene({required int seed, required this.level}) {
    final random = Random(seed);
    T pick<T>(List<T> values) => values[random.nextInt(values.length)];

    train = pick(_trains);
    cabRight = random.nextBool();
    blue = random.nextBool();
    number = pick(level == 3 ? _pairs : _singles);
    luggage = pick(Luggage.values);
    sticker = pick(Sticker.values);
    birds = random.nextInt(4) + 1;
    // Leave a clear angle between the two hands, even on a narrow phone.
    hour = pick(level == 3 ? _quarterHours : _wholeHours);
    minute = level == 3 ? pick(const [15, 45]) : 0;

    final foreground = [Detail.train, Detail.cab, Detail.sign, Detail.object]
      ..shuffle(random);
    final fine = [Detail.sticker, Detail.birds, Detail.clock]..shuffle(random);
    final details = [
      ...foreground.take(level == 3 ? 4 : 3),
      ...fine.take(switch (level) {
        1 => 0,
        2 => 2,
        _ => 3,
      }),
    ]..shuffle(random);

    questions = [
      for (final detail in details)
        (detail: detail, options: _choices(detail, random)),
    ];
  }

  static const _trains = [
    'Стрела',
    'Искра',
    'Метеор',
    'Орбита',
    'Волна',
    'Комета',
  ];
  static const _singles = [2, 3, 4, 5, 6, 7, 8, 9];
  static const _pairs = [14, 41, 17, 71, 24, 42, 27, 72];
  static const _quarterHours = [11, 12, 1, 5, 6, 7];
  static const _wholeHours = [2, 4, 6, 8, 10];

  final int level;
  late final String train;
  late final bool cabRight;
  late final bool blue;
  late final int number;
  late final Luggage luggage;
  late final Sticker sticker;
  late final int birds;
  late final int hour;
  late final int minute;
  late final List<Question> questions;

  String get description =>
      'Перрон в горах. Птиц в небе: $birds. На часах ${answer(Detail.clock)}. '
      '${blue ? 'Синий' : 'Оранжевый'} поезд «$train», кабина ${cabRight ? 'справа' : 'слева'}. '
      'На столбе номер $number. На чемодане наклейка: ${sticker.label.toLowerCase()}. '
      'Рядом с чемоданом ${luggage.label.toLowerCase()}.';

  String answer(Detail detail) => switch (detail) {
    Detail.train => train,
    Detail.cab => cabRight ? 'Справа' : 'Слева',
    Detail.sign => '$number',
    Detail.object => luggage.label,
    Detail.sticker => sticker.label,
    Detail.birds => '$birds',
    Detail.clock => '$hour:${minute == 0 ? '00' : minute}',
  };

  List<String> _choices(Detail detail, Random random) {
    if (level == 3) {
      switch (detail) {
        case Detail.sign:
          // Both pairs have their mirror: a reversed number gives no clue.
          final start = _pairs.indexOf(number) ~/ 4 * 4;
          return [for (final n in _pairs.skip(start).take(4)) '$n']
            ..shuffle(random);
        case Detail.clock:
          // The two groups straddle twelve and six respectively.
          final start = _quarterHours.indexOf(hour) ~/ 3 * 3;
          final nearby = _quarterHours.sublist(start, start + 3)..remove(hour);
          return [
            for (final h in [hour, nearby[random.nextInt(nearby.length)]])
              for (final m in [15, 45]) '$h:$m',
          ]..shuffle(random);
        default:
          break;
      }
    }
    final pool = switch (detail) {
      Detail.train => [..._trains],
      Detail.sign => [for (final n in _singles) '$n'],
      Detail.object => [for (final obj in Luggage.values) obj.label],
      Detail.sticker => [for (final mark in Sticker.values) mark.label],
      Detail.birds => ['1', '2', '3', '4'],
      Detail.clock => [for (final h in _wholeHours) '$h:00'],
      Detail.cab => const ['Слева', 'Справа'],
    };
    if (detail == Detail.cab) return pool;
    final correct = answer(detail);
    pool
      ..remove(correct)
      ..shuffle(random);
    return [correct, ...pool.take(level == 3 ? 3 : 2)]..shuffle(random);
  }
}
