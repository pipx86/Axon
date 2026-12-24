import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../features/armor/armor.dart';
import '../training/journal_log.dart';
import '../training/pilot.dart';
import 'components.dart';
import 'format.dart';

const _version = '1.3.0-dev.9 (23)';

class AboutAxon extends StatelessWidget {
  const AboutAxon({super.key, required this.log, required this.armor});
  final JournalLog log;
  final ArmorController armor;

  Future<void> _erase(BuildContext context) async {
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: dialog.inks.paper,
        title: const Text('Удалить прогресс?'),
        content: const Text(
          'На этом устройстве исчезнут результаты выпусков, альбом марок, серия, уровни и отметка о прохождении самолёта. Отменить это нельзя.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (!context.mounted || agreed != true) return;
    try {
      await log.clear();
      armor.openCover(erase: true);
      if (context.mounted) {
        Navigator.pop(context, true);
      }
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Не удалось удалить данные. Проверь доступ к хранилищу.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Paper(
    background: InkColors.cream,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
      children: [
        const PageLine('Об издании'),
        const SizedBox(height: 18),
        const Headline('Об Axon', 46),
        const SizedBox(height: 12),
        const Caption('Живой журнал  /  $_version'),
        const SizedBox(height: 20),
        const Text(
          'Каждый день — три задания. Вернуться можно с последнего завершённого этапа. Незаконченный этап начнётся заново. Итог учитывает первые проверенные ответы и время на задания с разбором.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Это результаты игр, а не измерение IQ, диагноз или оценка твоих способностей.',
        ),
        Divider(color: context.inks.text, thickness: 1.5, height: 36),
        const Caption('Твои данные'),
        const SizedBox(height: 12),
        const Text(
          'История, уровни, результаты, номера ошибок, выводы и архивная отметка хранятся на устройстве. После очистки данных или смены браузера они могут исчезнуть. Облачной синхронизации нет.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Вопросы редакции работают без модели. Только по кнопке «Отправить довод ИИ» текст темы, позиции и довода передаётся модели через A-Hub. Код и история не передаются. Сервер Axon ограничивает число запросов по приглашению отдельно от статистики.',
        ),
        const SizedBox(height: 12),
        if (Pilot.changeChoice case final change?) ...[
          const Text(
            'По личному приглашению можно делиться временем или также статистикой заданий, функций и работы приложения. Замеры доступны автору по номеру приглашения до 30 дней. Удаление прогресса на устройстве их не стирает.',
          ),
          TextButton(
            onPressed: change,
            child: const Text('Изменить выбор или удалить замеры'),
          ),
        ] else
          const Text(
            'В этом окне статистика занятий и времени не отправляется. Изменить выбор и удалить прежние замеры можно по ссылке личного входа.',
          ),
        const SizedBox(height: 22),
        IssueAction(
          'Подготовить отзыв',
          () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => _FeedbackPage(log: log)),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Axon',
            applicationVersion: _version,
          ),
          child: const Text('Лицензии и шрифты'),
        ),
        TextButton(
          onPressed: () => _erase(context),
          child: Text(
            'Удалить прогресс на устройстве',
            style: TextStyle(color: context.inks.text),
          ),
        ),
      ],
    ),
  );
}

class _FeedbackPage extends StatefulWidget {
  const _FeedbackPage({required this.log});
  final JournalLog log;
  @override
  State<_FeedbackPage> createState() => _FeedbackState();
}

class _FeedbackState extends State<_FeedbackPage> {
  final _text = TextEditingController();
  bool _includeDays = false;
  late final _today = dayOf(DateTime.now());
  late int _start = (widget.log.firstRecordedDay ?? _today).clamp(
    _today - 8,
    _today,
  );
  bool _confirmed = false;
  String? _copied;

  String _summary() {
    final result = StringBuffer('Завершено этапов из 3');
    for (var i = 0; i < 8; i++) {
      final day = _start + i;
      result.write(i % 4 == 0 ? '\n' : '  ');
      result.write('D$i:');
      if (day > _today) {
        result.write('—');
      } else {
        final count = widget.log.edition(day).attempts.length;
        result.write(count == 0 ? '?' : count);
      }
    }
    result.write('\n? нет записи · — день ещё не наступил');
    return result.toString();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _copy(String report) async {
    try {
      await Clipboard.setData(ClipboardData(text: report));
      if (mounted) setState(() => _copied = report);
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Не удалось скопировать. Выдели текст отзыва вручную.',
            ),
          ),
        );
      }
    }
  }

  void _moveStart(int delta) => setState(() {
    _start += delta;
    _confirmed = false;
    _copied = null;
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.log,
    builder: (context, _) => _form(),
  );

  Widget _form() {
    final note = _text.text.trim();
    final canShare = !widget.log.readFailed;
    final choosing = canShare && _includeDays;
    final share = choosing && _confirmed;
    final start = dateOf(_start);
    final report = [
      'Axon $_version',
      if (note.isNotEmpty) note,
      if (share && widget.log.writeFailed)
        'Не все результаты сохранены на устройстве.',
      if (share) _summary(),
    ].join('\n');
    return Paper(
      background: InkColors.cream,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
        children: [
          const PageLine('Закрытый тест'),
          const SizedBox(height: 20),
          const Headline('Твой отзыв', 40),
          const SizedBox(height: 16),
          const Text(
            'Где было непонятно? Если возвращался, что открыл и почему? Если нет, что делал вместо этого?',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            minLines: 4,
            maxLines: 8,
            maxLength: 900,
            onChanged: (_) => setState(() => _copied = null),
            decoration: const InputDecoration(
              labelText: 'Наблюдения без личных данных',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (canShare)
            CheckboxListTile(
              activeColor: context.inks.link,
              checkColor: context.inks.paper,
              contentPadding: EdgeInsets.zero,
              value: _includeDays,
              onChanged: (value) => setState(() {
                _includeDays = value!;
                _confirmed = false;
                _copied = null;
              }),
              title: const Text('Добавить сводку за 8 дней'),
            )
          else
            const Text('Сводка недоступна: есть ошибка хранения истории.'),
          if (choosing) ...[
            if (widget.log.writeFailed)
              SaveNotice(readError: false, onRetry: widget.log.retry),
            const Text(
              'Сверь первый день теста (D0) с ведущим. В сводке — только число завершённых этапов по дням, без дат и ответов.',
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Днём раньше',
                  onPressed: () => _moveStart(-1),
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: Text(
                    '${calendarDate(start)} ${start.year}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Днём позже',
                  onPressed: _start >= _today ? null : () => _moveStart(1),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            ),
            if (!_confirmed)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: context.inks.link),
                  foregroundColor: context.inks.link,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => setState(() => _confirmed = true),
                child: const Text('Подтвердить дату начала'),
              ),
          ],
          Divider(color: context.inks.text, height: 28),
          const Text(
            'Ничего не отправляется автоматически. Ты сам решаешь, кому передать текст. При выходе черновик исчезнет.',
          ),
          if (share || note.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Caption('Можно выделить вручную'),
            const SizedBox(height: 8),
            SelectableText(report),
          ],
          const SizedBox(height: 16),
          IssueAction(
            _copied == report ? 'Скопировано' : 'Скопировать отзыв',
            share || (!choosing && note.isNotEmpty)
                ? () => _copy(report)
                : null,
          ),
        ],
      ),
    );
  }
}
