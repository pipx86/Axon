import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

final Future<String> Function(int, int, int)? askModel =
    Uri.base.scheme == 'https' ? _ask : null;

Future<String> _ask(int topic, int side, int reason) async {
  final response = await web.window
      .fetch(
        '/opponent'.toJS,
        web.RequestInit(
          method: 'POST',
          mode: 'same-origin',
          redirect: 'error',
          headers: web.Headers()..set('Content-Type', 'application/json'),
          body: jsonEncode({
            'topic': topic,
            'side': side,
            'reason': reason,
            'consent': true,
          }).toJS,
        ),
      )
      .toDart
      .onError((error, stack) => throw Exception('Network request failed'));
  if (response.status != 200) {
    throw StateError(switch (response.status) {
      401 || 403 => 'Для разговора с ИИ нужен действующий личный вход.',
      429 => 'Лимит вопросов на сегодня исчерпан.',
      404 || 405 || 503 => 'В этом выпуске модель не подключена.',
      _ => 'Не удалось получить вопрос от модели.',
    });
  }
  final data = jsonDecode((await response.text().toDart).toDart);
  if (data case {'question': final String question}) return question;
  throw const FormatException();
}
