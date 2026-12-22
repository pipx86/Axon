import 'dart:math';

typedef Detail = ({String first, String second});

enum Motif {
  lighthouse(
    'Маяк',
    (first: 'Одна полоса на башне', second: 'Две полосы на башне'),
    (first: 'Луч направлен влево', second: 'Луч направлен вправо'),
  ),
  yacht(
    'Парусник',
    (
      first: 'У большого паруса три угла',
      second: 'У большого паруса четыре угла',
    ),
    (first: 'Два иллюминатора', second: 'Четыре иллюминатора'),
  ),
  balloon(
    'Воздушный шар',
    (first: 'Полоса на шаре', second: 'Ромбы на шаре'),
    (first: 'В небе звезда', second: 'В небе месяц'),
  ),
  mill(
    'Мельница',
    (first: 'Лопасти крестом', second: 'Лопасти по диагонали'),
    (first: 'Дверь с аркой', second: 'Прямоугольная дверь'),
  ),
  rocket(
    'Ракета',
    (first: 'Один иллюминатор', second: 'Два иллюминатора'),
    (first: 'Планета без колец', second: 'Планета с кольцами'),
  ),
  train(
    'Паровоз',
    (first: 'Три колеса', second: 'Пять колёс'),
    (first: 'В кабине одно окно', second: 'В кабине два окна'),
  ),
  whale(
    'Кит',
    (first: 'Две струи фонтана', second: 'Четыре струи фонтана'),
    (first: 'Пасть закрыта', second: 'Пасть открыта'),
  ),
  saturn(
    'Сатурн',
    (first: 'Кольца выше слева', second: 'Кольца выше справа'),
    (first: 'Один спутник', second: 'Два спутника'),
  ),
  mountains(
    'Канатная дорога',
    (first: 'Солнце над горами', second: 'Месяц над горами'),
    (first: 'Одна кабина', second: 'Две кабины'),
  );

  const Motif(this.title, this.large, this.small);

  final String title;
  final Detail large;
  final Detail small;
}

typedef Stamp = ({Motif motif, bool large, bool small});

extension StampDetails on Stamp {
  String get largeDetail => large ? motif.large.second : motif.large.first;
  String get smallDetail => small ? motif.small.second : motif.small.first;
  String get description => '${motif.title}. $largeDetail. $smallDetail.';
}

class AlbumRound {
  const AlbumRound._(this.original, this.target, this.replacement);

  final List<Stamp> original;
  final int target;
  final Stamp replacement;

  Stamp copyAt(int index) => index == target ? replacement : original[index];

  String difference(Stamp stamp) => original[target].large != replacement.large
      ? stamp.largeDetail
      : stamp.smallDetail;
}

// Difficulty controls viewing time. Keep the same sheets for every pace
// so changing the selection cannot reroll an unfinished daily exercise.
// Pick changes by their visible footprint, not just the plate's variant name.
List<AlbumRound> generateTimedAlbum(int seed) {
  final random = Random(seed);
  final positions = [0, 1, 2, 3]..shuffle(random);
  const changes = [
    [(Motif.balloon, false), (Motif.saturn, false), (Motif.mill, false)],
    [(Motif.yacht, true), (Motif.rocket, false), (Motif.lighthouse, false)],
    [(Motif.train, true), (Motif.whale, true)],
  ];
  return List.generate(changes.length, (index) {
    final pool = changes[index];
    final (subject, small) = pool[random.nextInt(pool.length)];
    return _printRound(random, positions[index], subject, small: small);
  }, growable: false);
}

AlbumRound _printRound(
  Random random,
  int target,
  Motif subject, {
  required bool small,
}) {
  final others = Motif.values.where((m) => m != subject).toList()
    ..shuffle(random);
  final original = List.generate(
    4,
    (i) => (
      motif: i == target ? subject : others.removeLast(),
      large: random.nextBool(),
      small: random.nextBool(),
    ),
    growable: false,
  );
  final stamp = original[target];
  return AlbumRound._(original, target, (
    motif: subject,
    large: small ? stamp.large : !stamp.large,
    small: small ? !stamp.small : stamp.small,
  ));
}
