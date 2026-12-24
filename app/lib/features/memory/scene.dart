import 'dart:math';

enum MemoryPlace {
  station('Перрон', 'на перроне'),
  harbor('Порт', 'в порту');

  const MemoryPlace(this.label, this.location);
  final String label;
  final String location;
}

abstract interface class SceneDetail {
  String get prompt;
  String get caption;
  String get tip;
}

typedef Question<D extends SceneDetail> = ({D detail, List<String> options});

abstract interface class MemoryScene<D extends SceneDetail> {
  List<Question<D>> get questions;
  String get description;
  String answer(D detail);
}

enum Detail implements SceneDetail {
  train('Как назывался поезд?', 'На борту'),
  cab('Где была кабина?', 'Кабина поезда'),
  locomotive('Какого цвета поезд и где кабина?', 'Цвет и кабина'),
  sign('Какой номер на табличке?', 'Табличка на столбе'),
  object('Что было у чемодана?', 'Рядом с чемоданом'),
  sticker('Что на наклейке?', 'На чемодане'),
  baggage('Что было у чемодана и на наклейке?', 'Предмет и наклейка'),
  window('В каком окне опущена штора?', 'Окно со шторой'),
  birds('Сколько было птиц?', 'Птицы над поездом'),
  clock('Что показывали часы?', 'Вокзальные часы');

  const Detail(this.prompt, this.caption);
  @override
  final String prompt;
  @override
  final String caption;

  @override
  String get tip => switch (this) {
    Detail.clock => 'Время можно запомнить как два направления: куда смотрит короткая стрелка и куда длинная.',
    Detail.birds => 'Попробуй не только сосчитать птиц, но и представить, как они расположены.',
    Detail.sign =>
      'Свяжи номер с местом: произнеси его про себя, глядя на столб.',
    Detail.train || Detail.cab || Detail.locomotive => 'Собери приметы в одну фразу: цвет поезда, его название и сторона, где находится кабина.',
    Detail.window => 'Считай окна от края кадра, а не от кабины: поезд может смотреть в любую сторону.',
    Detail.object || Detail.sticker || Detail.baggage =>
      'Раздели две приметы багажа: что на чемодане, а что рядом с ним?',
  };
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

class StationScene implements MemoryScene<Detail> {
  StationScene({required int seed, required this.level}) {
    final random = Random(seed);
    T pick<T>(List<T> values) => values[random.nextInt(values.length)];

    train = pick(_trains);
    cabRight = random.nextBool();
    blue = random.nextBool();
    number = pick(level == 1 ? _singles : _pairs);
    luggage = pick(Luggage.values);
    sticker = pick(Sticker.values);
    birds = random.nextInt(4) + 1;
    // Leave a clear angle between the two hands, even on a narrow phone.
    hour = pick(level == 3 ? _quarterHours : _wholeHours);
    minute = level == 3 ? pick(const [15, 45]) : 0;
    curtain = level == 3 ? random.nextInt(4) : null;

    final details = switch (level) {
      1 => ([
        Detail.train,
        Detail.cab,
        Detail.sign,
        Detail.object,
      ]..shuffle(random)).take(3).toList(),
      2 => [
        Detail.locomotive,
        Detail.sign,
        random.nextBool() ? Detail.train : Detail.object,
        ...([
          Detail.sticker,
          Detail.birds,
          Detail.clock,
        ]..shuffle(random)).take(2),
      ],
      3 => [
        Detail.train,
        Detail.locomotive,
        Detail.sign,
        Detail.window,
        Detail.baggage,
        Detail.birds,
        Detail.clock,
      ],
      _ => throw RangeError.range(level, 1, 3, 'level'),
    }..shuffle(random);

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
  // Count windows from the viewer's left, even for the mirrored locomotive.
  late final int? curtain;
  static const _windows = [
    'Первое слева',
    'Второе слева',
    'Третье слева',
    'Четвёртое слева',
  ];
  @override
  late final List<Question<Detail>> questions;

  @override
  String get description =>
      'Перрон в горах. Птиц в небе: $birds. На часах ${answer(Detail.clock)}. '
      '${blue ? 'Синий' : 'Оранжевый'} поезд «$train», кабина ${cabRight ? 'справа' : 'слева'}. '
      '${curtain == null ? '' : 'Штора закрывает ${_windows[curtain!].toLowerCase()} окно вагона. '}'
      'На столбе номер $number. На чемодане наклейка: ${sticker.label.toLowerCase()}. '
      'Рядом с чемоданом ${luggage.label.toLowerCase()}.';

  static String _trainView(bool blue, bool right) =>
      '${blue ? 'Синий' : 'Оранжевый'} · ${right ? 'справа' : 'слева'}';

  static String _bagView(Luggage item, Sticker mark) =>
      '${item.label} и ${mark.label.toLowerCase()}';

  @override
  String answer(Detail detail) => switch (detail) {
    Detail.train => train,
    Detail.cab => cabRight ? 'Справа' : 'Слева',
    Detail.locomotive => _trainView(blue, cabRight),
    Detail.baggage => _bagView(luggage, sticker),
    Detail.window => _windows[curtain!],
    Detail.sign => '$number',
    Detail.object => luggage.label,
    Detail.sticker => sticker.label,
    Detail.birds => '$birds',
    Detail.clock => '$hour:${minute == 0 ? '00' : minute}',
  };

  List<String> _choices(Detail detail, Random random) {
    if (detail == Detail.sign && level >= 2) {
      // Include two reversible pairs: the mirror alone gives no clue.
      final start = _pairs.indexOf(number) ~/ 4 * 4;
      return [for (final n in _pairs.skip(start).take(4)) '$n']
        ..shuffle(random);
    }
    if (detail == Detail.clock && level == 3) {
      // At :45 the short hand nearly touches the next hour on a phone.
      // Skip both neighbours in the circular list, symmetrically for every hour.
      final offset = 2 + random.nextInt(_quarterHours.length - 3);
      final other =
          (_quarterHours.indexOf(hour) + offset) % _quarterHours.length;
      return [
        for (final h in [hour, _quarterHours[other]])
          for (final m in [15, 45]) '$h:$m',
      ]..shuffle(random);
    }
    final pool = switch (detail) {
      Detail.train => [..._trains],
      Detail.sign => [for (final n in _singles) '$n'],
      Detail.object => [for (final obj in Luggage.values) obj.label],
      Detail.sticker => [for (final mark in Sticker.values) mark.label],
      Detail.birds => ['1', '2', '3', '4'],
      Detail.clock => [for (final h in _wholeHours) '$h:00'],
      Detail.cab => const ['Слева', 'Справа'],
      Detail.locomotive => [
        for (final color in [true, false])
          for (final side in [true, false]) _trainView(color, side),
      ],
      Detail.window => [..._windows],
      Detail.baggage => _bagOptions(random),
    };
    if (detail == Detail.cab) return pool;
    if (pool.length == 4 && level > 1) return pool..shuffle(random);
    final correct = answer(detail);
    pool
      ..remove(correct)
      ..shuffle(random);
    return [correct, ...pool.take(level == 1 ? 2 : 3)]..shuffle(random);
  }

  List<String> _bagOptions(Random random) {
    // Every object and sticker occurs twice: both observations matter.
    final items = Luggage.values.where((item) => item != luggage).toList();
    final marks = Sticker.values.where((mark) => mark != sticker).toList();
    final otherMark = marks[random.nextInt(marks.length)];
    return [
      for (final item in [luggage, items[random.nextInt(items.length)]])
        for (final mark in [sticker, otherMark]) _bagView(item, mark),
    ];
  }
}
