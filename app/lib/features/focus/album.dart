import 'dart:math';

typedef Detail = ({String first, String second});

enum Motif {
  lighthouse(
    'Маяк',
    (first: 'Луч направлен влево', second: 'Луч направлен вправо'),
    (first: 'Одна полоса на башне', second: 'Две полосы на башне'),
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
    (first: 'Одна кабина', second: 'Две кабины'),
    (first: 'Солнце над горами', second: 'Месяц над горами'),
  ),
  satellite(
    'Спутник',
    (first: 'На панели два столбца', second: 'На панели три столбца'),
    (first: 'На корпусе одна лампа', second: 'На корпусе две лампы'),
  ),
  volcano(
    'Вулкан',
    (first: 'Над кратером дым', second: 'Над кратером брызги лавы'),
    (first: 'На склоне один поток', second: 'На склоне два потока'),
  ),
  tent(
    'Палатка',
    (first: 'Вход закрыт', second: 'Вход открыт'),
    (first: 'Слева одна звезда', second: 'Слева три звезды'),
  ),
  castle(
    'Замок',
    (first: 'На башнях зубцы', second: 'На башнях острые крыши'),
    (first: 'Над воротами одно окно', second: 'Над воротами два окна'),
  ),
  camera(
    'Фотоаппарат',
    (first: 'Объектив открыт', second: 'Объектив закрыт крышкой'),
    (first: 'Кнопка спуска слева', second: 'Кнопка спуска справа'),
  ),
  owl(
    'Сова',
    (first: 'Крылья сложены', second: 'Крылья расправлены'),
    (first: 'Оба глаза открыты', second: 'Один глаз закрыт'),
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

// The pace must not reroll today's sheets. Deal the artwork independently
// of the target: neither the motif nor previous positions rule out a tile.
List<AlbumRound> generateTimedAlbum(int seed) {
  final random = Random(seed);
  final deck = Motif.values.toList()..shuffle(random);
  const fineChances = [1, 4, 7]; // Eighths; both changes stay possible.
  return List.generate(fineChances.length, (round) {
    final original = List<Stamp>.generate(
      4,
      (i) => (
        motif: deck[4 * round + i],
        large: random.nextBool(),
        small: random.nextBool(),
      ),
      growable: false,
    );
    final target = random.nextInt(original.length);
    final stamp = original[target];
    final fine = random.nextInt(8) < fineChances[round];
    return AlbumRound._(original, target, (
      motif: stamp.motif,
      large: fine ? stamp.large : !stamp.large,
      small: fine ? !stamp.small : stamp.small,
    ));
  }, growable: false);
}
