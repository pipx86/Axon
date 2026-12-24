import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { DatabaseSync } from 'node:sqlite';
import test from 'node:test';
import { budgetSchema, opponent, reserve } from './opponent.mjs';

const topics = JSON.parse(await readFile(new URL('../../app/assets/debates.json', import.meta.url), 'utf8'));
const env = { AHUB_MODEL: 'test-model', AHUB_API_KEY: 'test-only' };
const input = {topic: 0, side: 0, reason: 0, consent: true};
function ask(payload, allow, send, credentials = env) {
  const body = JSON.stringify(payload);
  return opponent(new Request('https://test.invalid/opponent', {
    method: 'POST', body, headers: {cookie: 'private', 'content-type': 'application/json', 'content-length': Buffer.byteLength(body)},
  }), new Headers(), topics, credentials, allow, send);
}

test('only the selected editorial argument reaches the provider; private metadata stays out', async () => {
  for (const [topic, item] of topics.entries()) {
    for (const [side, position] of item.sides.entries()) {
      for (const [reason, arg] of position.arguments.entries()) {
        const question = 'Что изменило бы твою позицию?';
        const result = await ask({topic, side, reason, consent: true}, () => true, async (url, opts) => {
          assert.equal(url, 'https://aethel-store.com/v1/chat/completions');
          assert.equal(opts.redirect, 'error');
          assert.equal(opts.headers.authorization, `Bearer ${env.AHUB_API_KEY}`);
          assert.equal(opts.headers.cookie, undefined);
          const {model, messages, stream, max_tokens} = JSON.parse(opts.body);
          assert.equal(model, env.AHUB_MODEL);
          assert.equal(stream, false);
          assert.ok(max_tokens <= 256);
          assert.deepEqual(messages.slice(1), [{role: 'user', content: `${item.story}\nМоя позиция: ${position.label}. Аргумент: ${arg.reason}`}]);
          return Response.json({choices: [{message: {content: question, reasoning_content: 'hidden'}}]});
        });
        assert.deepEqual(await result.json(), {question});
      }
    }
  }
});

test('refuse missing consent, unapproved prompts, unconfigured model and exhausted budget before fetching', async () => {
  for (const edit of [{consent:false}, {side: -1}, {topic: 5}, {reason:'0'}, {text:'something'}]) {
    assert.equal((await ask({...input, ...edit}, assert.fail, assert.fail)).status, 400);
  }
  assert.equal((await ask(input, assert.fail, assert.fail, {})).status, 503);
  assert.equal((await ask(input, () => false, assert.fail)).status, 429);
});

test('never pass through upstream errors, explanations or malformed output', async () => {
  for (const response of [new Response('provider error detail', {status:401}), new Response('bad json'),
    ...['Попробуй ещё.', 'Почему? Зачем?', '<a>Куда?', 'Напиши на example.com?', 'а'.repeat(250)+'?'].map(content =>
      Response.json({choices:[{message:{content}}]}))]) {
    const result = await ask(input, () => true, async () => response);
    assert.equal(result.status, 502);
    assert.equal(await result.text(), '');
  }
});

test('SQLite enforces daily per-invitation and global caps across revocation and UTC midnight', () => {
  const db = new DatabaseSync(':memory:');
  try {
    db.exec(`PRAGMA foreign_keys = ON; CREATE TABLE guests (id INTEGER PRIMARY KEY, expires INTEGER); ${budgetSchema}`);
    const sql = {exec: (query, ...values) => db.prepare(query).all(...values)};
    for (let id = 1; id <= 11; id++) sql.exec('INSERT INTO guests VALUES (?, ?)', id, 100000000);
    const now = 86399999;
    for (let id = 1; id <= 10; id++) {
      for (let i = 0; i < 3; i++) assert.ok(reserve(sql, id, now));
      assert.equal(reserve(sql, id, now), false);
    }
    sql.exec('DELETE FROM guests WHERE id=1');
    assert.equal(sql.exec('SELECT * FROM debates WHERE guest=1').length, 0);
    assert.equal(reserve(sql, 11, now), false);
    assert.equal(reserve(sql, 1, now + 1), false);
    assert.ok(reserve(sql, 2, now + 1));
    assert.ok(reserve(sql, 11, now + 1));
    assert.equal(reserve(sql, 11, 100000000), false);
  } finally {
    db.close();
  }
});
