import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../design/sound.dart';
import '../features/focus/album.dart';
import '../features/focus/stamp_art.dart';
import '../training/journal_log.dart';
import '../training/pilot.dart';
import 'components.dart';
import 'cover_art.dart';
import 'format.dart';

const _capacity = 9;
String _number(int n) => n.toString().padLeft(2, '0');
String _date(int day) {
  final date = dateOf(day);
  return '${calendarDate(date)} ${date.year}';
}

typedef Keepsake = ({Edition issue, Stamp stamp, int slot});

// History is newest first. Bind from the oldest edge so later completions
// never move a stamp. Each issue has 12 distinct originals; a leaf has 9 slots.
List<Keepsake> collectSheet(List<Edition> history, int sheet) {
  final start = history.length - 1 - sheet * _capacity;
  final used = <Motif>{};
  return List.generate(math.min(_capacity, start + 1), (slot) {
    final issue = history[start - slot];
    final stamp = generateTimedAlbum(issue.day)
        .expand((round) => round.original)
        .firstWhere((s) => used.add(s.motif));
    return (issue: issue, stamp: stamp, slot: slot);
  }, growable: false);
}

Keepsake latestKeepsake(List<Edition> history) =>
    collectSheet(history, (history.length - 1) ~/ _capacity).last;

class AlbumLink extends StatelessWidget {
  const AlbumLink({
    super.key,
    required this.history,
    this.highlight,
    this.justCompleted = false,
    this.onOpen,
  });

  final VoidCallback? onOpen;
  final bool justCompleted;

  final List<Edition> history;
  final int? highlight;

  @override
  Widget build(BuildContext context) {
    final index = highlight ?? history.length - 1;
    final mark = history.isEmpty
        ? null
        : collectSheet(history, index ~/ _capacity)[index % _capacity];
    void open() {
      if (onOpen case final select?) {
        select();
        return;
      }
      Pilot.feature('album');
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => Paper(
            background: InkColors.cream,
            child: StampAlbum(history: history, highlight: highlight),
          ),
        ),
      );
    }

    if (highlight != null) {
      return _IssueNote(
        mark: mark!,
        number: index + 1,
        justCompleted: justCompleted,
        open: open,
      );
    }
    return Material(
      color: context.inks.cover,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          child: Row(
            children: [
              if (mark == null)
                const _Letter(width: 76)
              else
                _Print(mark, side: 76, angle: -.12),
              const SizedBox(width: 12),
              Expanded(
                child: DefaultTextStyle(
                  style: const TextStyle(
                    fontFamily: 'Onest',
                    color: InkColors.cream,
                    height: 1.18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Caption('Собрано: ${history.length}'),
                      const SizedBox(height: 4),
                      const Text(
                        'Альбом марок',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          letterSpacing: -.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.arrow_forward, color: InkColors.cream),
            ],
          ),
        ),
      ),
    );
  }
}

class _IssueNote extends StatelessWidget {
  const _IssueNote({
    required this.mark,
    required this.number,
    required this.justCompleted,
    required this.open,
  });

  final Keepsake mark;
  final int number;
  final bool justCompleted;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(16) > 19;
    final compact = MediaQuery.sizeOf(context).width < 360;
    final insight = Text(
      mark.issue.attempts.last.score.insight,
      style: TextStyle(
        fontFamily: 'Onest',
        color: context.inks.link,
        fontSize: compact ? 17 : 20,
        height: 1.16,
        letterSpacing: -.55,
        fontWeight: FontWeight.w700,
      ),
    );
    final stamp = _Postmarked(mark, animate: justCompleted);
    final link = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            'Открыть альбом',
            style: TextStyle(color: context.inks.link),
          ),
        ),
        const SizedBox(width: 4),
        Icon(Icons.arrow_forward, color: context.inks.link, size: 19),
      ],
    );
    final rule = Divider(
      height: compact ? 14 : 22,
      color: context.inks.text,
      thickness: 1,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Perforation(),
        Material(
          color: context.inks.paper,
          child: InkWell(
            onTap: open,
            child: Padding(
              padding: compact
                  ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
                  : const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: DefaultTextStyle(
                style: TextStyle(
                  color: context.inks.text,
                  fontFamily: 'Onest',
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 14 : 15,
                  height: 1.2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Caption('На заметку  /  № ${_number(number)}'),
                    rule,
                    if (large)
                      insight
                    else
                      Row(
                        children: [
                          Expanded(child: insight),
                          const SizedBox(width: 10),
                          if (compact)
                            SizedBox(width: 76, child: FittedBox(child: stamp))
                          else
                            stamp,
                        ],
                      ),
                    rule,
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Caption(
                                justCompleted ? 'Новая марка' : 'Марка выпуска',
                              ),
                              const SizedBox(height: 3),
                              Text(mark.stamp.motif.title),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (large) stamp else link,
                      ],
                    ),
                    if (large) link,
                  ],
                ),
              ),
            ),
          ),
        ),
        const RotatedBox(quarterTurns: 2, child: Perforation()),
      ],
    );
  }
}

class WeeklyPrint extends StatelessWidget {
  const WeeklyPrint({super.key, required this.history});
  final List<Edition> history;

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const _Letter(width: 94);
    final mark = latestKeepsake(history);
    return Semantics(
      image: true,
      label: 'Последняя марка недели: ${mark.stamp.motif.title}',
      child: _Print(mark, side: 98, angle: .14),
    );
  }
}

class _Postmarked extends StatelessWidget {
  const _Postmarked(this.mark, {required this.animate});
  final Keepsake mark;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final still = !animate || MediaQuery.disableAnimationsOf(context);
    final seal = DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: InkColors.ink,
      ),
      child: Dateline(date: dateOf(mark.issue.day), width: 52),
    );
    return SizedBox(
      width: 102,
      height: 92,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _Print(mark, side: 85, angle: -.12),
          Positioned(
            right: 0,
            bottom: 0,
            child: still
                ? seal
                : TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 720),
                    tween: Tween(begin: 0, end: 1),
                    child: RepaintBoundary(child: seal),
                    builder: (context, t, child) {
                      if (t < .45) return const SizedBox.shrink();
                      final impact = const Interval(
                        .45,
                        .86,
                        curve: Curves.easeIn,
                      ).transform(t);
                      final settle = const Interval(
                        .86,
                        1,
                        curve: Curves.easeOut,
                      ).transform(t);
                      return Transform.translate(
                        offset: Offset(0, -22 * (1 - impact)),
                        child: Transform.scale(
                          scale: 1.48 - .56 * impact + .08 * settle,
                          child: Opacity(
                            opacity: ((t - .45) * 5).clamp(0, 1),
                            child: child,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class StampAlbum extends StatefulWidget {
  const StampAlbum({super.key, required this.history, this.highlight});

  final List<Edition> history;
  final int? highlight;

  @override
  State<StampAlbum> createState() => _StampAlbumState();
}

class _StampAlbumState extends State<StampAlbum> {
  late final _last = math.max(0, widget.history.length - 1) ~/ _capacity;
  late int _page = widget.highlight == null
      ? _last
      : widget.highlight! ~/ _capacity;
  late List<Keepsake> _marks = collectSheet(widget.history, _page);
  bool _reading = false;

  void _turn(int page) {
    JournalSound.turnPage();
    setState(() {
      _page = page;
      _marks = collectSheet(widget.history, page);
    });
  }

  void _inspect(Keepsake mark) {
    Pilot.feature('stamp');
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => _Postcard(mark)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    return CustomScrollView(
      primary: true,
      slivers: [
        SliverToBoxAdapter(
          child: ColoredBox(
            color: context.inks.cover,
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: InkColors.cream),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 7, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PageLine(
                          'Коллекция',
                          section: widget.highlight == null,
                          trailing: Caption('Всего: ${widget.history.length}'),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Headline(
                                _reading ? 'Альбом\nзнаний' : 'Альбом\nмарок',
                                large ? 36 : 46,
                              ),
                            ),
                            if (!large)
                              _Letter(
                                width: MediaQuery.sizeOf(context).width < 360
                                    ? 104
                                    : 126,
                              ),
                          ],
                        ),
                        const SizedBox(height: 13),
                        Text(
                          widget.history.isEmpty
                              ? 'Заверши три задания дня и получи первую марку. Ошибаться можно.'
                              : _reading
                              ? 'Выводы из расследований, от новых к старым. Нажми на мысль, чтобы открыть марку.'
                              : 'Нажми на марку или открой все мысли дня списком.',
                        ),
                      ],
                    ),
                  ),
                  const Perforation(),
                ],
              ),
            ),
          ),
        ),
        if (widget.history.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: JournalChoices(
                labels: const ['Марки', 'Мысли дня'],
                selected: _reading ? 1 : 0,
                onSelect: (index) => setState(() => _reading = index == 1),
              ),
            ),
          ),
        if (_reading)
          SliverList.builder(
            itemCount: widget.history.length,
            itemBuilder: (_, index) {
              return _Thought(
                issue: widget.history[index],
                onTap: () {
                  // Generate only the requested leaf, never the entire album.
                  final position = widget.history.length - index - 1;
                  final page = position ~/ _capacity;
                  final sheet = page == _page
                      ? _marks
                      : collectSheet(widget.history, page);
                  _inspect(sheet[position % _capacity]);
                },
              );
            },
          )
        else
          SliverToBoxAdapter(child: _sheet(context)),
      ],
    );
  }

  Widget _sheet(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 5, 16, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (_last > 0)
              IconButton(
                tooltip: 'Предыдущий лист',
                color: context.inks.link,
                icon: const Icon(Icons.arrow_back),
                onPressed: _page == 0 ? null : () => _turn(_page - 1),
              ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 14,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Caption('Лист ${_number(_page + 1)}'),
                      Caption('${_marks.length} из $_capacity'),
                    ],
                  ),
                ),
              ),
            ),
            if (_last > 0)
              IconButton(
                tooltip: 'Следующий лист',
                color: context.inks.link,
                icon: const Icon(Icons.arrow_forward),
                onPressed: _page == _last ? null : () => _turn(_page + 1),
              ),
          ],
        ),
        Divider(height: 2, thickness: 1.5, color: context.inks.text),
        const SizedBox(height: 13),
        GridView.builder(
          padding: EdgeInsets.zero,
          primary: false,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 13,
          ),
          itemCount: _capacity,
          itemBuilder: (_, i) => i < _marks.length
              ? _MountedStamp(
                  _marks[i],
                  onTap: _inspect,
                  highlight: _page * _capacity + i == widget.highlight,
                )
              : _Vacancy(i + 1),
        ),
        const SizedBox(height: 16),
        Divider(height: 2, thickness: 1, color: context.inks.text),
        const SizedBox(height: 12),
        Text(
          _page < _last
              ? 'Лист собран. Остальные марки — на следующих листах.'
              : _marks.length == _capacity
              ? 'Лист собран. Следующий выпуск начнёт новый лист.'
              : 'Один выпуск — одна марка. Пропуски не отнимают собранное. Свободный режим не пополняет альбом.',
          style: const TextStyle(fontSize: 14),
        ),
      ],
    ),
  );
}

class _Thought extends StatelessWidget {
  const _Thought({required this.issue, required this.onTap});

  final Edition issue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final inks = context.inks;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17),
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: inks.line)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DefaultTextStyle.merge(
                        style: TextStyle(color: inks.link),
                        child: Caption(_date(issue.day)),
                      ),
                    ),
                    Icon(Icons.arrow_forward, color: inks.link, size: 22),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  issue.attempts.last.score.insight,
                  style: const TextStyle(
                    fontSize: 19,
                    height: 1.24,
                    letterSpacing: -.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MountedStamp extends StatelessWidget {
  const _MountedStamp(
    this.mark, {
    required this.onTap,
    required this.highlight,
  });
  final Keepsake mark;
  final ValueChanged<Keepsake> onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    void open() => onTap(mark);
    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: open,
      label:
          'Марка ${mark.slot + 1}. ${mark.stamp.motif.title}. ${_date(mark.issue.day)}',
      child: TextButton(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: const RoundedRectangleBorder(),
          backgroundColor: highlight ? InkColors.orange : null,
        ),
        onPressed: open,
        child: FractionallySizedBox(
          widthFactor: .96,
          heightFactor: .96,
          child: _Print(
            mark,
            side: double.infinity,
            angle: mark.slot.isEven ? -.04 : .035,
          ),
        ),
      ),
    );
  }
}

class _Vacancy extends StatelessWidget {
  const _Vacancy(this.number);
  final int number;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: CustomPaint(
        painter: _Mount(context.inks.line),
        child: Center(
          child: Text(
            _number(number),
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 19,
              color: context.inks.text.withValues(alpha: .5),
              fontFamily: 'IBM Plex Mono',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ),
  );
}

class _Mount extends CustomPainter {
  const _Mount(this.line);
  final Color line;
  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.width;
    final pen = Paint()
      ..color = line
      ..strokeWidth = 1.2;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x0F806128),
    );
    for (var i = 0; i < 4; i++) {
      canvas.drawLine(Offset.zero, Offset(edge, 0), pen);
      canvas.drawLine(Offset(0, edge * .19), Offset(edge * .19, 0), pen);
      canvas.translate(edge, 0);
      canvas.rotate(math.pi / 2);
    }
  }

  @override
  bool shouldRepaint(_Mount oldDelegate) => oldDelegate.line != line;
}

class _Print extends StatelessWidget {
  const _Print(this.mark, {required this.side, required this.angle});
  final Keepsake mark;
  final double side;
  final double angle;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: CustomPaint(
      painter: StampArt(mark.stamp, mark.slot + 1),
      size: Size.square(side),
    ),
  );
}

class _Postcard extends StatelessWidget {
  const _Postcard(this.mark);
  final Keepsake mark;

  @override
  Widget build(BuildContext context) {
    final issue = mark.issue;
    return Paper(
      background: InkColors.cream,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          ColoredBox(
            color: context.inks.cover,
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: InkColors.cream),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 7, 20, 0),
                    child: PageLine('Марка № ${_number(mark.slot + 1)}'),
                  ),
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final side = bounds.maxWidth * .6;
                      return Semantics(
                        container: true,
                        image: true,
                        label: mark.stamp.description,
                        child: SizedBox(
                          height: side * 1.2,
                          child: CustomPaint(
                            painter: const PostBackdrop(),
                            child: Center(
                              child: _Print(mark, side: side, angle: -.105),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const Perforation(),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 20, 21, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Caption(_date(issue.day)),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Headline(mark.stamp.motif.title, 38),
                ),
                Divider(height: 32, color: context.inks.text, thickness: 1.5),
                const Caption('На обороте  /  Мысль дня'),
                const SizedBox(height: 12),
                Text(
                  issue.attempts.last.score.insight,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.24,
                    letterSpacing: -.45,
                  ),
                ),
                const SizedBox(height: 26),
                IssueAction('К альбому', () => Navigator.pop(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Letter extends StatelessWidget {
  const _Letter({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: -.18,
      child: CustomPaint(
        size: Size(width, width * .73),
        painter: const _Envelope(),
      ),
    ),
  );
}

class _Envelope extends CustomPainter {
  const _Envelope();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 140);
    final paint = Paint();
    const paper = Rect.fromLTWH(6, 12, 126, 80);
    canvas.drawRect(
      paper.shift(const Offset(3, 4)),
      paint..color = InkColors.ink,
    );
    canvas.drawRect(paper, paint..color = InkColors.cream);
    for (var i = 0; i < 10; i++) {
      paint.color = i.isEven ? InkColors.orange : InkColors.blue;
      final x = 7 + i * 12.0;
      for (final y in [13.0, 85.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y + 6)
            ..relativeLineTo(4, -6)
            ..relativeLineTo(7, 0)
            ..relativeLineTo(-4, 6)
            ..close(),
          paint,
        );
      }
    }
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = InkColors.ink;
    canvas.drawRect(paper, paint);
    canvas.drawPath(
      Path()
        ..moveTo(6, 82)
        ..lineTo(69, 39)
        ..lineTo(132, 82),
      paint,
    );
    final flap = Path()
      ..moveTo(6, 20)
      ..lineTo(69, 65)
      ..lineTo(132, 20);
    canvas.drawPath(
      flap,
      paint
        ..style = PaintingStyle.fill
        ..color = InkColors.cream,
    );
    canvas.drawPath(
      flap,
      paint
        ..style = PaintingStyle.stroke
        ..color = InkColors.ink,
    );
    const seal = Offset(69, 59);
    canvas.drawCircle(
      seal,
      15,
      paint
        ..style = PaintingStyle.fill
        ..color = InkColors.orange,
    );
    canvas.drawCircle(
      seal,
      15,
      paint
        ..style = PaintingStyle.stroke
        ..color = InkColors.ink,
    );
    canvas.drawCircle(
      seal,
      10,
      paint
        ..style = PaintingStyle.fill
        ..color = InkColors.cream,
    );
    canvas.drawCircle(const Offset(73, 56), 5, paint..color = InkColors.blue);
    canvas.drawCircle(
      const Offset(74, 54),
      1.5,
      paint..color = InkColors.cream,
    );
  }

  @override
  bool shouldRepaint(_Envelope oldDelegate) => false;
}
