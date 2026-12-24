import 'dart:math';

import 'scene.dart';

enum HarborDetail implements SceneDetail {
  ship('Как назывался катер?', 'Название на борту'),
  pier('Какой номер у причала?', 'Номер причала'),
  bands('Сколько синих полос на башне маяка?', 'Полосы на башне'),
  flag('Какого цвета и формы был флаг?', 'Флаг на мачте'),
  symbol('Какой знак на ящике?', 'Знак на ящике'),
  cargo('Какого цвета ящик и что на нём?', 'Цвет ящика и знак'),
  windows('Сколько круглых иллюминаторов?', 'Иллюминаторы на борту'),
  ring('На каком из четырёх столбиков висел круг?', 'Спасательный круг');

  const HarborDetail(this.prompt, this.caption);
  @override
  final String prompt;
  @override
  final String caption;

  @override
  String get tip => switch (this) {
    HarborDetail.ship =>
      'Прочитай название про себя и представь, как зовёшь катер по рации.',
    HarborDetail.pier =>
      'Произнеси номер причала по одной цифре, глядя на табличку.',
    HarborDetail.bands =>
      'Пройдись взглядом по башне от фонаря вниз, считая только синие полосы.',
    HarborDetail.flag => 'Проследи за краем флага: он заострён или раздваивается? Добавь к форме цвет.',
    HarborDetail.symbol || HarborDetail.cargo =>
      'Представь ящик как посылку. Назови цвет упаковки и знак на ней.',
    HarborDetail.windows =>
      'Сгруппируй круглые окна по два. Осталось ли одно без пары?',
    HarborDetail.ring => 'Запомни соседей круга: сколько пустых столбиков осталось слева и справа?',
  };
}

class HarborScene implements MemoryScene<HarborDetail> {
  HarborScene({required int seed, required this.level}) {
    final random = Random(seed);
    T pick<T>(List<T> values) => values[random.nextInt(values.length)];

    ship = pick(_ships);
    pier = pick(level == 1 ? _singles : _pairs);
    bands = 1 + random.nextInt(4);
    windows = 3 + random.nextInt(4);
    ring = random.nextInt(4);
    flagBlue = random.nextBool();
    forked = random.nextBool();
    crateBlue = random.nextBool();
    symbol = pick(Sticker.values);

    final details = switch (level) {
      1 => ([
        HarborDetail.ship,
        HarborDetail.pier,
        HarborDetail.bands,
        HarborDetail.symbol,
      ]..shuffle(random)).take(3).toList(),
      2 => [
        HarborDetail.ship,
        HarborDetail.pier,
        HarborDetail.flag,
        random.nextBool() ? HarborDetail.bands : HarborDetail.windows,
        random.nextBool() ? HarborDetail.symbol : HarborDetail.ring,
      ],
      3 => [
        HarborDetail.ship,
        HarborDetail.pier,
        HarborDetail.bands,
        HarborDetail.flag,
        HarborDetail.cargo,
        HarborDetail.windows,
        HarborDetail.ring,
      ],
      _ => throw RangeError.range(level, 1, 3, 'level'),
    }..shuffle(random);
    questions = [
      for (final detail in details)
        (detail: detail, options: _choices(detail, random)),
    ];
  }

  static const _ships = ['Риф', 'Бриз', 'Маяк', 'Ветер', 'Норд', 'Шторм'];
  static const _singles = [2, 4, 6, 8];
  static const _pairs = [18, 81, 38, 83];
  static const _posts = ['Первый', 'Второй', 'Третий', 'Четвёртый'];

  final int level;
  late final String ship;
  late final int pier, bands, windows, ring;
  late final bool flagBlue, forked, crateBlue;
  late final Sticker symbol;
  @override
  late final List<Question<HarborDetail>> questions;

  static String _color(bool blue) => blue ? 'Синий' : 'Оранжевый';
  static String _flag(bool blue, bool forked) =>
      '${_color(blue)}, ${forked ? 'с вырезом' : 'треугольный'}';
  static String _cargo(bool blue, Sticker sign) =>
      '${_color(blue)}, ${sign.label.toLowerCase()}';

  @override
  String get description =>
      'Порт. Синих полос на башне маяка: $bands. Катер «$ship». '
      'Круглых иллюминаторов: $windows. Флаг: ${answer(HarborDetail.flag).toLowerCase()}. '
      'Причал номер $pier. Из четырёх столбиков ${answer(HarborDetail.ring).toLowerCase()} — со спасательным кругом. '
      'Ящик: ${answer(HarborDetail.cargo).toLowerCase()}.';

  @override
  String answer(HarborDetail detail) => switch (detail) {
    HarborDetail.ship => ship,
    HarborDetail.pier => '$pier',
    HarborDetail.bands => '$bands',
    HarborDetail.flag => _flag(flagBlue, forked),
    HarborDetail.symbol => symbol.label,
    HarborDetail.cargo => _cargo(crateBlue, symbol),
    HarborDetail.windows => '$windows',
    HarborDetail.ring => '${_posts[ring]} слева',
  };

  List<String> _choices(HarborDetail detail, Random random) {
    final options = switch (detail) {
      HarborDetail.ship => [..._ships],
      HarborDetail.pier => [
        for (final n in level == 1 ? _singles : _pairs) '$n',
      ],
      HarborDetail.bands => ['1', '2', '3', '4'],
      HarborDetail.windows => ['3', '4', '5', '6'],
      HarborDetail.ring => [for (final post in _posts) '$post слева'],
      HarborDetail.symbol => [for (final sign in Sticker.values) sign.label],
      HarborDetail.flag => [
        for (final blue in [true, false])
          for (final fork in [true, false]) _flag(blue, fork),
      ],
      HarborDetail.cargo => _cargoOptions(random),
    };
    final count = level == 1 ? 3 : 4;
    if (options.length == count) return options..shuffle(random);
    final correct = answer(detail);
    options
      ..remove(correct)
      ..shuffle(random);
    return [correct, ...options.take(count - 1)]..shuffle(random);
  }

  List<String> _cargoOptions(Random random) {
    final other = Sticker.values.where((sign) => sign != symbol).toList();
    final alternative = other[random.nextInt(other.length)];
    return [
      for (final blue in [true, false])
        for (final sign in [symbol, alternative]) _cargo(blue, sign),
    ];
  }
}
