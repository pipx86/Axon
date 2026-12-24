import 'package:material_ui/material_ui.dart';

import '../../design/journal.dart';
import '../../design/palette.dart';
import '../../design/sound.dart';
import 'column.dart';

const _proofs = [
  (
    title: 'Какой рейс точнее?',
    evidence: 'В мае у «Стрелы» вовремя пришли 80 поездов из 100. У «Волны» — 27 из 30.',
    claim: '«Стрела» была пунктуальнее: 80 поездов без опоздания против 27. Разница почти втрое.',
    options: [
      'Вывод верный: 80 больше 27.',
      'Нужно сравнить доли.',
      'При разном числе рейсов сравнить нельзя.',
    ],
    feedback: [
      'Число точных рейсов больше, но у «Стрелы» и рейсов было больше.',
      'Да. Для каждого перевозчика нужна своя доля рейсов без задержки.',
      'Для сравнения за май у нас есть и число точных рейсов, и общее количество.',
    ],
    answer: 1,
    proof: '80 из 100 — это 80%. А 27 из 30 — 90%. В мае точнее была «Волна».',
    takeaway: 'Прежде чем сравнивать числа, спроси: «Из скольких?»',
  ),
  (
    title: 'Цена вернулась?',
    evidence: 'Альбом стоил 1 000 ₽. Весной цену подняли на 20%, а осенью снизили на 20% от новой цены.',
    claim:
        'Изменения компенсируют друг друга. Осенью альбом снова стоит 1 000 ₽.',
    options: [
      'Скидку считали от большей цены.',
      'Всё верно: плюс и минус сократятся.',
      'Без числа продаж это не проверить.',
    ],
    feedback: [
      'Именно. Скидка в рублях больше наценки.',
      'Двадцать процентов в двух действиях берутся от разных сумм.',
      'Продажи влияют на выручку, но цена одного альбома известна.',
    ],
    answer: 0,
    proof: 'Сначала добавили 200 ₽ и получили 1 200 ₽. Затем вычли 240 ₽. На ценнике осталось 960 ₽.',
    takeaway:
        'Процент всегда берут от чего-то. Проверь, не изменилась ли база.',
  ),
  (
    title: 'Где посылка?',
    evidence: 'По правилам почты у каждой посылки из порта есть синий штамп. На посылке Лены такого штампа нет. Правила соблюдены.',
    claim: 'Значит, посылку Лены отправили не из порта.',
    options: [
      'Надо знать все остальные штампы.',
      'Возможно, посылку забыли отметить.',
      'Здесь вывод верный.',
    ],
    feedback: [
      'Для исключения порта достаточно одного обязательного признака.',
      'Такая версия потребовала бы нарушения правила, а условие это исключает.',
      'Точно. Не каждую убедительную фразу нужно опровергать.',
    ],
    answer: 2,
    proof: 'Если бы посылка пришла из порта, синий штамп был бы обязательно. Его нет. Другое отделение называть не нужно.',
    takeaway:
        'Проверять — не значит спорить. Иногда данных достаточно для вывода.',
  ),
  (
    title: 'Дело в музыке?',
    evidence: 'Студенты сами выбирали, читать в тишине или под музыку. В среднем первая группа ответила на 7 вопросов из 10, вторая — на 8.',
    claim: 'Музыка помогает запоминать. Чтобы улучшить результат, включи её во время чтения.',
    options: [
      'Совет доказан: восемь больше семи.',
      'Группы могли отличаться ещё до чтения.',
      'Разница в один ответ ничего не значит.',
    ],
    feedback: [
      'Разница есть. Но из неё не следует, что её вызвала музыка.',
      'Верно. Например, во второй группе могло оказаться больше опытных читателей.',
      'Размер разницы сам по себе не говорит ни о причине, ни о надёжности результата.',
    ],
    answer: 1,
    proof: 'Участники сами выбрали условия. Для проверки можно случайно разделить их на группы и дать один текст и одинаковое время.',
    takeaway: 'Разделяй наблюдение и объяснение. Что ещё могло повлиять на результат?',
  ),
];

class FactCheck extends StatefulWidget {
  const FactCheck({super.key});

  @override
  State<FactCheck> createState() => _FactCheckState();
}

class _FactCheckState extends State<FactCheck> {
  int _index = 0;
  int? _choice;
  bool _checked = false;
  int _correct = 0;

  @override
  Widget build(BuildContext context) {
    final item = _proofs[_index];
    final last = _index == _proofs.length - 1;
    final right = _choice == item.answer;
    return ThinkingColumn(
      section: 'Фактчек  /  0${_index + 1} из 0${_proofs.length}',
      title: _checked ? (right ? 'Точно!' : 'Проверим вместе') : item.title,
      reveal: _checked,
      children: [
        Text(item.evidence),
        const SizedBox(height: 16),
        PullQuote('Ответ ИИ / учебный пример', item.claim),
        const SizedBox(height: 16),
        if (!_checked) ...[
          const Text(
            'Вывод следует из фактов?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          Versions(item.options, _choice, (i) => setState(() => _choice = i)),
          const SizedBox(height: 14),
          IssueAction(
            'Проверить версию',
            _choice == null
                ? null
                : () => setState(() {
                    _checked = true;
                    if (right) _correct++;
                  }),
          ),
          const SizedBox(height: 12),
          const Text(
            'Примеры составлены редакцией. Данные условные, запросов к модели нет.',
            style: TextStyle(fontSize: 14),
          ),
        ] else ...[
          Text(
            'Твоя версия: ${item.options[_choice!]}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(item.feedback[_choice!]),
          const SizedBox(height: 12),
          Text(item.proof),
          Divider(height: 28, thickness: 1.5, color: context.inks.text),
          Text(
            item.takeaway,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
          ),
          const SizedBox(height: 18),
          if (last) ...[
            Caption('Верных решений: $_correct из ${_proofs.length}'),
            const SizedBox(height: 12),
            IssueAction('В практику', () => Navigator.pop(context)),
          ] else
            IssueAction('Следующий пример', () {
              JournalSound.turnPage();
              setState(() {
                _index++;
                _choice = null;
                _checked = false;
              });
            }),
        ],
      ],
    );
  }
}
