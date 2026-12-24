// Run next to wrangler.jsonc in an unpacked Pilot ZIP. This never deploys.
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { readFile, stat } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { request } from 'node:https';
import { unstable_dev } from 'wrangler';

const password = () => randomBytes(24).toString('hex');
const login = value => `Basic ${Buffer.from(`axon:${value}`).toString('base64')}`;
const invitation = password();
const ownerKey = password();
const auth = { authorization: login(invitation) };
const key = 'if-none-match';
const files = [
  '/', '/manifest.json', '/flutter_bootstrap.js', '/flutter_service_worker.js',
  '/assets/assets/debates.json',
  '/main.dart.js', '/canvaskit/canvaskit.wasm', '/canvaskit/chromium/canvaskit.wasm',
  '/assets/assets/stamps.webp', '/assets/assets/post.webp', '/assets/assets/sounds/leaf.wav',
];

async function localPilot(secret, check, owner = '') {
  const worker = await unstable_dev('access.mjs', {
    config: 'wrangler.jsonc', local: true, localProtocol: 'https', ip: '127.0.0.1',
    port: 0, inspectorPort: 0, persist: false, logLevel: 'error', envFiles: [],
    vars: { PILOT_PASSWORD: secret, PILOT_OWNER: owner },
    experimental: { disableExperimentalWarning: true, watch: false, disableDevRegistry: true },
  });
  const origin = `https://127.0.0.1:${worker.port}`;
  // Only this loopback server uses Wrangler's self-signed development cert.
  // No redirects, no public host, and no global TLS settings.
  function send(path, headers, method, body) {
    return new Promise((resolve, reject) => {
      request({
        host: '127.0.0.1', port: worker.port, path, headers, method,
        rejectUnauthorized: false, signal: AbortSignal.timeout(10000),
      }, resolve).on('error', reject).end(body);
    });
  }
  async function api(path, status, headers = {}, body, method = 'POST') {
    const response = await send(path, { origin, ...headers }, method, body);
    let text = '';
    response.setEncoding('utf8');
    for await (const chunk of response) text += chunk;
    assert.equal(response.statusCode, status, `${path}: ${response.statusCode} вместо ${status}`);
    assert.match(response.headers['cache-control'], /private, no-store/);
    return { text, ...response.headers };
  }
  try {
    await check(async (path, expected, headers = {}, method = 'GET') => {
      const response = await send(path, headers, method);
      let size = 0;
      for await (const chunk of response) size += chunk.length;
      const label = `${method} ${path}`;
      assert.equal(response.statusCode, expected, `${label}: ${response.statusCode}, ожидался ${expected}`);
      const result = response.headers;
      const policy = result['cache-control'];
      assert.match(policy, /\bprivate\b/, label);
      if (expected >= 400) {
        assert.match(policy, /\bno-store\b/, label);
        assert.equal(result.etag, undefined, label);
        if (expected === 401) assert.match(result['www-authenticate'], /^Basic /, label);
      } else {
        assert.match(policy, /\bno-cache\b/, label);
        assert.match(policy, /\bmust-revalidate\b/, label);
        assert.doesNotMatch(policy, /\bpublic\b|\bno-store\b/, label);
      }
      if (method === 'HEAD' || expected === 304) assert.equal(size, 0, label);
      if (expected === 200 && method === 'GET') {
        const local = await stat(`web${path}${path.endsWith('/') ? 'index.html' : ''}`);
        assert.equal(size, local.size, label);
        assert.ok(size > 0 && result.etag, `${label}: нет данных или ETag`);
        if (path.endsWith('.wasm')) assert.match(result['content-type'], /^application\/wasm/, label);
      }
      return result.etag;
    }, api);
  } finally {
    await worker.stop();
  }
}

if (existsSync('web/focus')) {
  files.push('/focus/', '/focus/main.dart.js', '/focus/flutter_bootstrap.js',
    '/focus/assets/assets/stamps.webp', '/focus/canvaskit/canvaskit.wasm');
}
const fonts = JSON.parse(await readFile('web/assets/FontManifest.json', 'utf8'));
for (const family of fonts) {
  for (const font of family.fonts) files.push(`/assets/${font.asset}`);
}
const tags = new Map();
await localPilot(invitation, async request => {
  const wrong = { authorization: login(password()) };
  for (const path of files) {
    await request(path, 401);
    const tag = await request(path, 200, auth);
    tags.set(path, tag);
    await request(path, 401, { [key]: tag });
    await request(path, 401, { ...wrong, [key]: tag });
    await request(path, 304, { ...auth, [key]: tag });
  }
  await request('/main.dart.js', 200, { ...auth, [key]: '"old-build"' });
  await request('/main.dart.js', 304, { ...auth, [key]: tags.get('/main.dart.js') }, 'HEAD');
  await request('/', 401, {}, 'HEAD');
  await request('/', 200, auth, 'HEAD');
  await request('/', 405, auth, 'POST');
  await request('/opponent', 405, auth, 'POST');
  await request('/missing-file.js', 404, auth);
  console.log(`Проверены вход, повторная загрузка и смена версии: ${files.length} ресурсов.`);
});
await localPilot('', async (request, api) => {
  for (const [path, tag] of tags) await request(path, 403, { ...auth, [key]: tag });
  await api('/owner/list', 403, { authorization: `Bearer ${ownerKey}` });
  console.log('После отзыва пароля доступ закрыт, включая запросы с прежним ETag.');
}, ownerKey);

await localPilot(invitation, async (asset, api) => {
  const owner = { authorization: `Bearer ${ownerKey}` };
  const action = async name => JSON.parse((await api(`/owner/${name}`, 200, owner)).text);
  const join = async (code, mode, status = 303) => {
    const result = await api('/join', status, { 'content-type': 'application/x-www-form-urlencoded' },
      new URLSearchParams({ mode, code }).toString());
    if (status !== 303) return;
    assert.equal(result.location, ['timed','analytics'].includes(mode) ? '/read' : '/');
    const [set] = result['set-cookie'];
    assert.match(set, /^__Host-axon=.*; Secure; HttpOnly; SameSite=Lax; Path=\//);
    const cookie = set.split(';')[0];
    return { cookie, 'x-axon-grant': cookie.split('.').at(-1) };
  };
  await asset('/', 401);
  await asset('/', 200, auth);
  await asset('/meter.js', 401);
  await api('/owner/list', 403, auth);
  await api('/owner/issue', 403, { ...owner, origin: 'https://other.invalid' });
  assert.deepEqual(await action('list'), { guests: [], visits: [] });
  const { ticket } = await action('issue');
  const second = (await action('issue')).ticket;
  assert.notEqual(ticket.code, second.code);
  await join(password(), 'timed', 403);
  const quiet = await join(ticket.code, 'private');
  const debate = (user, status, extra = {}) => api('/opponent', status, {
    ...user, 'content-type': 'application/json',
  }, JSON.stringify({topic: 0, side: 0, reason: 0, consent: true, ...extra}));
  await debate({}, 403);
  await debate(auth, 403);
  await debate({...quiet, origin: 'https://other.invalid'}, 403);
  await debate(quiet, 400, {consent: false});
  await debate(quiet, 400, {topic: 99});
  await debate(quiet, 400, {prompt: 'extra'});
  await debate(quiet, 503);
  await asset('/', 200, quiet);
  if (existsSync('web/focus')) await asset('/focus/', 200, quiet);
  await api('/read', 303, quiet, undefined, 'GET');
  const tag = `${ticket.id}:${crypto.randomUUID()}:`;
  const tick = (user, ms, status) => api('/visit', status, { ...user, 'x-axon-visit': tag + ms });
  await tick(quiet, 0, 403);
  await tick(auth, 0, 403);
  const timed = await join(ticket.code, 'timed');
  await api('/owner/list', 403, timed);
  await tick(await join(second.code, 'timed'), 0, 403);
  const edition = await api('/read', 200, timed, undefined, 'GET');
  assert.match(edition.text, /src="\/meter\.js"/);
  assert.doesNotMatch(edition.text, /data-build=/);
  await asset('/main.dart.js', 200, timed);
  await asset('/meter.js', 200, timed);
  assert.deepEqual((await action('list')).visits, []);
  await tick(timed, 0, 204);
  await tick(timed, -1, 403);
  await tick(timed, 3600000, 204);
  const before = (await action('list')).visits;
  assert.equal(before.length, 1);
  assert.equal(before[0].guest, ticket.id);
  assert.ok(before[0].ms >= 0 && before[0].ms < 3600000);
  await tick(timed, 0, 204);
  const report = await action('list');
  assert.deepEqual(report.visits, before);
  assert.deepEqual(Object.keys(report.guests[0]).sort(), ['expires','id']);
  assert.deepEqual(Object.keys(report.visits[0]).sort(), ['guest','ms','started']);
  const stats = {
    build:20, os:'ios', browser:'safari', width:'phone', load:845, errors:0, frames:12, slow:1,
    features:{album:1}, stages:[{mode:'day', track:'focus', task:0, level:2,
      starts:1, ends:1, correct:2, total:3, seconds:48}],
    stamps:[{mode:'day', level:2, motif:1, detail:'large', seen:1, misses:0}],
  };
  const upload = (user, revision, data, status) => api('/visit', status, {
    ...user, 'content-type':'application/json', 'x-axon-visit':tag + 1500,
  }, JSON.stringify({revision, stats:data}));
  await upload(timed, 1, stats, 403);
  const extended = await join(ticket.code, 'analytics');
  const personal = await api('/read', 200, extended, undefined, 'GET');
  assert.match(personal.text, /data-build="[0-9]+"/);
  await tick(timed, 1200, 403);
  await upload({...extended, 'x-axon-grant': timed['x-axon-grant']}, 1, stats, 403);
  await upload(extended, 2, {...stats, text:'not allowed'}, 400);
  await upload(extended, 2, {...stats, features:{unknown:1}}, 400);
  await upload(extended, 2, {...stats, stages:[{...stats.stages[0], correct:4}]}, 400);
  await upload(extended, 2, {...stats, stamps:[{...stats.stamps[0], motif:15}]}, 400);
  await upload(extended, 2, stats, 204);
  await upload(extended, 2, stats, 204);
  await upload(extended, 1, {...stats, features:{}}, 204);
  assert.deepEqual((await action('list')).visits[0].stats, stats);
  const privateAgain = await join(ticket.code, 'private');
  await upload(extended, 3, stats, 403);
  await asset('/', 200, privateAgain);
  assert.equal((await action('list')).visits.length, 1);
  const erased = await join(ticket.code, 'erase');
  await asset('/', 200, erased);
  await api('/read', 303, erased, undefined, 'GET');
  await upload(extended, 4, stats, 403);
  assert.deepEqual((await action('list')).visits, []);
  const fresh = await join(ticket.code, 'analytics');
  await upload(fresh, 1, stats, 204);
  assert.equal((await action('list')).visits.length, 1);
  const after = await action(`remove/${ticket.id}`);
  assert.deepEqual(after.visits, []);
  assert.equal(after.guests.length, 1);
  await tick(timed, 0, 403);
  await upload(fresh, 2, stats, 403);
  await join(ticket.code, 'private', 403);
  await debate(fresh, 403);
  await asset('/main.dart.js', 401, { ...timed, [key]: tags.get('/main.dart.js') });
  const legacy = {cookie:`__Host-axon=timed.${(await action('issue')).ticket.code}`};
  const oldPage = await api('/read', 200, legacy, undefined, 'GET');
  assert.doesNotMatch(oldPage.text, /data-build=/);
  await api('/owner', 200, {}, undefined, 'GET');
  await api('/join', 200, {}, undefined, 'GET');
  console.log('Проверены личный и обычный вход, согласие, доступ владельца, время, отзыв и удаление.');
}, ownerKey);
