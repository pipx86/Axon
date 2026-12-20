import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design/journal.dart';
import '../design/palette.dart';
import '../design/paper.dart';
import '../features/armor/armor.dart';
import '../training/journal_log.dart';
import 'components.dart';

const _version = '1.0.0-rc.1 (2)';

class AboutAxon extends StatelessWidget {
  const AboutAxon({super.key, required this.log, required this.armor});
  final JournalLog log;
  final ArmorController armor;

  Future<void> _erase(BuildContext context) async {
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: InkColors.cream,
        title: const Text('Удалить прогресс?'),
        content: const Text(
          'На этом устройстве исчезнут результаты выпусков, серия, уровни и отметка о прохождении самолёта. Отменить это нельзя.',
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
        Navigator.of(context).popUntil((route) => route.isFirst);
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
        const Caption('Закрытый тест  /  $_version'),
        const SizedBox(height: 20),
        const Text(
          'Каждый день — три задания. Вернуться можно с последнего завершённого этапа. Незаконченный этап начнётся заново. Итог учитывает первые проверенные ответы и время на задания с разбором.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Это результаты игр, а не измерение IQ, диагноз или оценка твоих способностей.',
        ),
        const Divider(color: InkColors.ink, thickness: 1.5, height: 36),
        const Caption('Твои данные'),
        const SizedBox(height: 12),
        const Text(
          'На устройстве хранятся даты занятий, уровни, число верных ответов, время, выводы выпусков и отметка из архива. Отдельные ответы и имя не сохраняются. Нет аккаунта, рекламы, трекеров или облачной синхронизации.',
        ),
        const SizedBox(height: 12),
        const Text(
          'В браузере данные привязаны к адресу сайта. После очистки, смены адреса или закрытия приватной вкладки они могут исчезнуть. Веб-сервер получает запросы загрузки файлов, но не результаты занятий.',
        ),
        const SizedBox(height: 22),
        IssueAction(
          'Подготовить отзыв',
          () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const _FeedbackPage()),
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
          child: const Text(
            'Удалить прогресс на устройстве',
            style: TextStyle(color: InkColors.ink),
          ),
        ),
      ],
    ),
  );
}

class _FeedbackPage extends StatefulWidget {
  const _FeedbackPage();
  @override
  State<_FeedbackPage> createState() => _FeedbackState();
}

class _FeedbackState extends State<_FeedbackPage> {
  final _text = TextEditingController();
  String? _report;
  bool _copied = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    final report = 'Axon $_version\n${_text.text.trim()}';
    setState(() {
      _report = report;
      _copied = false;
    });
    try {
      await Clipboard.setData(ClipboardData(text: report));
      if (mounted) setState(() => _copied = true);
    } on PlatformException {
      // Local HTTP can deny clipboard access. The selectable report stays visible.
    }
  }

  @override
  Widget build(BuildContext context) => Paper(
    background: InkColors.cream,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
      children: [
        const PageLine('Закрытый тест'),
        const SizedBox(height: 20),
        const Headline('Твой отзыв', 40),
        const SizedBox(height: 16),
        const Text(
          'На каком шаге ты остановился? Что ожидал и что увидел? За каким заданием захотелось бы вернуться?',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _text,
          minLines: 4,
          maxLines: 8,
          maxLength: 900,
          onChanged: (_) => setState(() {
            _report = null;
            _copied = false;
          }),
          decoration: const InputDecoration(
            labelText: 'Наблюдения без личных данных',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
        const Text(
          'Ничего не отправляется автоматически. Передай текст тому, кто пригласил тебя. При выходе черновик исчезнет.',
        ),
        const SizedBox(height: 16),
        IssueAction(
          _copied ? 'Скопировано' : 'Скопировать отзыв',
          _text.text.trim().isEmpty ? null : _copy,
        ),
        if (_report != null) ...[
          const SizedBox(height: 16),
          const Caption('Можно выделить вручную'),
          const SizedBox(height: 8),
          SelectableText(_report!),
        ],
      ],
    ),
  );
}
