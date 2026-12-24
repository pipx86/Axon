const endpoint = 'https://aethel-store.com/v1/chat/completions';
const instruction = 'Ты доброжелательный оппонент в журнале для подростков. На русском задай один короткий встречный вопрос к указанному аргументу. Выяви одно скрытое допущение или проверяемый контрпример. Не давай ответа, не оценивай человека и не проси личных данных. Только вопрос, до 220 знаков, без ссылок, кавычек, заголовков и разметки.';

export const budgetSchema = `
  CREATE TABLE IF NOT EXISTS debates (
    guest INTEGER PRIMARY KEY REFERENCES guests(id) ON DELETE CASCADE,
    day INTEGER NOT NULL, calls INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS debate_total (
    id INTEGER PRIMARY KEY, day INTEGER NOT NULL, calls INTEGER NOT NULL
  );
`;

// Called synchronously inside one Durable Object transaction. The aggregate
// stays independent of guest deletion so a new invitation cannot reset it.
export function reserve(sql, guest, now) {
  const day = Math.floor(now / 86400000);
  if (![...sql.exec('SELECT 1 FROM guests WHERE id = ? AND expires > ?', guest, now)].length) return false;
  const [usage] = sql.exec('SELECT calls FROM debates WHERE guest = ? AND day = ?', guest, day);
  const [total] = sql.exec('SELECT calls FROM debate_total WHERE day = ?', day);
  if (usage?.calls >= 3 || total?.calls >= 30) return false;
  sql.exec('INSERT OR REPLACE INTO debates (guest, day, calls) VALUES (?, ?, ?)', guest, day, (usage?.calls ?? 0) + 1);
  sql.exec('INSERT OR REPLACE INTO debate_total (id, day, calls) VALUES (1, ?, ?)', day, (total?.calls ?? 0) + 1);
  return true;
}

export async function opponent(request, headers, topics, env, allow, send = fetch) {
  const fail = status => new Response(null, {status, headers});
  if (request.headers.get('Content-Type') !== 'application/json' ||
      !(Number(request.headers.get('Content-Length') ?? Infinity) <= 128)) return fail(400);
  const input = await request.json().catch(() => null);
  if (input?.consent !== true || Object.keys(input).length !== 4 ||
      ![input.topic, input.side, input.reason].every(Number.isSafeInteger)) return fail(400);
  const topic = topics[input.topic];
  const position = topic?.sides[input.side];
  const argument = position?.arguments[input.reason];
  if (!argument) return fail(400);
  if (!env.AHUB_API_KEY || !env.AHUB_MODEL) return fail(503);
  if (!await allow()) return fail(429);
  // Only editorial copy crosses this boundary. Never relay headers, raw input,
  // upstream errors, or arbitrary completions to the other party.
  const payload = {
    model: env.AHUB_MODEL, stream: false, max_tokens: 256,
    messages: [
      {role: 'system', content: instruction},
      {role: 'user', content: `${topic.story}\nМоя позиция: ${position.label}. Аргумент: ${argument.reason}`},
    ],
  };
  const signal = AbortSignal.timeout(12000);
  try {
    const response = await send(endpoint, {
      method: 'POST', redirect: 'error', signal,
      headers: {authorization: `Bearer ${env.AHUB_API_KEY}`, 'content-type': 'application/json'},
      body: JSON.stringify(payload),
    });
    if (!response.ok) return fail(502);
    const data = await response.json();
    const text = data?.choices?.[0]?.message?.content;
    if (typeof text !== 'string') return fail(502);
    const question = text.trim();
    if (question.length > 240 || !/[а-яё]/i.test(question) || !/^[^?!<>\r\n]+\?$/u.test(question) ||
        /https?:|www\.|@|\.[a-zа-я]{2,}|\d{6}/i.test(question)) return fail(502);
    return Response.json({question}, {headers});
  } catch (error) {
    if (signal.aborted) return fail(504);
    if (error instanceof TypeError || error instanceof SyntaxError) return fail(502);
    throw error;
  }
}
