import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/sound.dart';
import 'column.dart';
import 'request_local.dart' if (dart.library.js_interop) 'request_web.dart';

typedef _Argument = ({String reason, String question});
typedef _Side = ({String label, List<_Argument> reasons});
typedef _Topic = ({String title, String story, List<_Side> sides, String test});

Future<List<_Topic>> _load() async {
  final json =
      jsonDecode(await rootBundle.loadString('assets/debates.json')) as List;
  return [
    for (final topic in json)
      (
        title: topic['title'] as String,
        story: topic['story'] as String,
        sides: [
          for (final side in topic['sides'])
            (
              label: side['label'] as String,
              reasons: [
                for (final arg in side['arguments'])
                  (
                    reason: arg['reason'] as String,
                    question: arg['question'] as String,
                  ),
              ],
            ),
        ],
        test: topic['test'] as String,
      ),
  ];
}

typedef AskOpponent = Future<String> Function(int topic, int side, int reason);

class Opponent extends StatefulWidget {
  Opponent({super.key, AskOpponent? ask}) : ask = ask ?? askModel;
  final AskOpponent? ask;

  @override
  State<Opponent> createState() => _OpponentState();
}

class _OpponentState extends State<Opponent> {
  late final _topics = _load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _topics,
    builder: (context, result) {
      final topics = result.data;
      if (topics == null) {
        return ThinkingColumn(
          section: 'Мышление',
          title: 'ИИ-оппонент',
          children: [
            Text(
              result.hasError
                  ? 'Не удалось открыть темы. Проверь загрузку журнала.'
                  : 'Открываем темы…',
            ),
          ],
        );
      }
      return ThinkingColumn(
        section: 'Мышление  /  Дискуссия',
        title: 'ИИ-оппонент',
        children: [
          const Text(
            'Выбери тему, займи позицию и объясни свой выбор. Оппонент задаст один неудобный вопрос. Передумать можно — оценки не будет.',
          ),
          const SizedBox(height: 18),
          Caption(
            widget.ask == null
                ? 'Без сети  /  Вопросы редакции'
                : 'На выбор  /  Редакция или ИИ',
          ),
          for (final (i, topic) in topics.indexed) ...[
            Divider(height: 24, thickness: 1.5, color: context.inks.text),
            IssueAction(topic.title, () {
              JournalSound.turnPage();
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => _Debate(topic, i, widget.ask),
                ),
              );
            }),
          ],
          if (widget.ask == null) ...[
            const SizedBox(height: 18),
            const Text(
              'В этой версии модель не подключена. Разбери те же темы с вопросами редакции — без отправки данных.',
            ),
          ],
        ],
      );
    },
  );
}

class _Debate extends StatefulWidget {
  const _Debate(this.topic, this.index, this.ask);
  final AskOpponent? ask;
  final _Topic topic;
  final int index;

  @override
  State<_Debate> createState() => _DebateState();
}

class _DebateState extends State<_Debate> {
  int? _side;
  int? _reason;
  bool _pending = false;
  String? _error;
  String? _question;
  bool _fromModel = false;
  int? _decision;

  Future<void> _ask() async {
    final send = widget.ask;
    if (send == null || _pending || _question != null) return;
    setState(() {
      _pending = true;
      _error = null;
    });
    String? question;
    String? error;
    try {
      question = await send(
        widget.index,
        _side!,
        _reason!,
      ).timeout(const Duration(seconds: 16));
    } on StateError catch (e) {
      error = e.message;
    } on TimeoutException {
      error = 'Модель не успела ответить.';
    } on FormatException {
      error = 'Вместо вопроса пришёл нечитаемый ответ.';
    } on Exception {
      error = 'Не удалось связаться с оппонентом. Проверь подключение.';
    }
    if (!mounted) return;
    setState(() {
      _pending = false;
      _error = error;
      _question = question;
      _fromModel = question != null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;
    final side = _side == null ? null : topic.sides[_side!];
    final argument = _reason == null ? null : side!.reasons[_reason!];
    if (_question != null) {
      const decisions = [
        'Остаюсь при своём',
        'Меняю позицию',
        'Нужны ещё данные',
      ];
      return ThinkingColumn(
        section: _decision == null
            ? 'Дискуссия  /  Встречный вопрос'
            : 'Дискуссия  /  Итог',
        title: topic.title,
        reveal: _decision != null,
        children: [
          Text('Твоя позиция: ${side!.label}. ${argument!.reason}'),
          const SizedBox(height: 16),
          PullQuote(_fromModel ? 'Вопрос ИИ' : 'Вопрос редакции', _question!),
          const SizedBox(height: 16),
          if (_decision == null) ...[
            const Text('Ответь про себя. Что теперь думаешь?'),
            Versions(decisions, null, (i) => setState(() => _decision = i)),
          ] else ...[
            Caption(decisions[_decision!]),
            const SizedBox(height: 10),
            Text(
              const [
                'При каком наблюдении ты всё-таки изменишь мнение?',
                'Какой довод оказался решающим? Как его проверить?',
                'Какое одно наблюдение поможет выбрать между версиями?',
              ][_decision!],
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
            ),
            Divider(height: 28, color: context.inks.text),
            const Caption('Как проверить  /  Идея редакции'),
            const SizedBox(height: 8),
            Text(topic.test),
            const SizedBox(height: 18),
            IssueAction('К темам', () => Navigator.pop(context)),
          ],
        ],
      );
    }
    return ThinkingColumn(
      section: 'Дискуссия  /  0${widget.index + 1}',
      title: topic.title,
      children: [
        Text(topic.story),
        const SizedBox(height: 16),
        const Caption('Твоя позиция'),
        if (_pending)
          Text(side!.label)
        else
          Versions(
            [for (final s in topic.sides) s.label],
            _side,
            (i) => setState(() {
              if (_side != i) _reason = null;
              _side = i;
            }),
          ),
        if (side != null) ...[
          const SizedBox(height: 16),
          const Caption('Главный довод'),
          if (_pending)
            Text(argument!.reason)
          else
            Versions(
              [for (final a in side.reasons) a.reason],
              _reason,
              (i) => setState(() => _reason = i),
            ),
        ],
        if (argument != null) ...[
          Divider(height: 28, color: context.inks.text),
          if (_pending)
            Semantics(
              liveRegion: true,
              child: const Text('Оппонент читает довод…'),
            )
          else ...[
            IssueAction(
              'Вопрос редакции',
              () => setState(() => _question = argument.question),
            ),
            const SizedBox(height: 8),
            const Text(
              'Готовый вопрос, без отправки данных.',
              style: TextStyle(fontSize: 14),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
            if (widget.ask != null) ...[
              Divider(height: 28, color: context.inks.text),
              const Caption('По желанию  /  ИИ'),
              const SizedBox(height: 8),
              const Text(
                'По кнопке ниже Axon передаст через A-Hub модели только текст темы, позиции и довода. Без кода и истории. Модель может ошибаться. До 3 запросов на приглашение в сутки по UTC; сервер считает попытки, даже неудачные.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              IssueAction('Отправить довод ИИ', _ask),
            ],
          ],
        ],
      ],
    );
  }
}
