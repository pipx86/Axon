import { fingerprint } from './visits.mjs';
import join from './join.html';
import owner from './owner.html';
import css from './pages.css';
import { validSnapshot } from './stats.mjs';
import report from './report.js';
import panels from './panels.js';
import version from './web/version.json';
import topics from './web/assets/assets/debates.json';
import { opponent } from './opponent.mjs';

const dashboard = owner.replace('/*REPORT*/', () => report).replace('/*PANELS*/', () => panels);

const encoder = new TextEncoder();
const cookie = '__Host-axon';
const validCode = /^[a-zA-Z0-9_-]{24}$/;
const label = id => `№ ${String(id).padStart(2, '0')}`;
const book = env => env.VISITS.getByName('pilot');

export function matches(actual, expected) {
  const a = encoder.encode(actual ?? '');
  const b = encoder.encode(expected);
  return a.length === b.length && crypto.subtle.timingSafeEqual(a, b);
}

function access(request) {
  const value = request.headers.get('Cookie')?.split(/;\s*/).find(v => v.startsWith(`${cookie}=`));
  if (!value) return null;
  const [mode, code, grantId = ''] = value.slice(cookie.length + 1).split('.');
  if (!['timed', 'private', 'analytics'].includes(mode) || !validCode.test(code)) return null;
  return { mode, code, grantId };
}

export async function personal(request, env) {
  const session = access(request);
  if (!session) return null;
  const guest = await book(env).guest(await fingerprint(session.code));
  if (!guest) return null;
  const mode = guest.grantId == null
    ? (session.mode === 'timed' ? 'timed' : 'private')
    : (session.grantId === guest.grantId && session.mode === guest.mode ? guest.mode : 'private');
  return {id: guest.id, mode, grantId: guest.grantId ?? ''};
}

function page(template, headers, status = 200) {
  headers.set('Content-Type', 'text/html; charset=utf-8');
  headers.set('Content-Security-Policy', "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; connect-src 'self'; frame-ancestors 'none'; form-action 'self'; base-uri 'none'");
  headers.set('Referrer-Policy', 'same-origin');
  return new Response(template.replace('/*STYLE*/', css), { status, headers });
}

function form(guest, headers, error = '') {
  const identity = guest
    ? `<div>Приглашение <b>${label(guest.id)}</b> · <a href="/join?new">Сменить код</a></div>
       <input type="hidden" name="resume" value="${guest.id}">`
    : `<div><label for="code">Личный код из сообщения</label>
       <input type="password" name="code" id="code" autocomplete="current-password" maxlength="64" required></div>`;
  const choice = {private:'без учёта', timed:'только время', analytics:'расширенная статистика'};
  const current = guest ? `<small>В этом браузере: ${choice[guest.mode]}.</small>` : '';
  return page(join.replace('<!--IDENTITY-->', identity + current).replace('<!--ERROR-->', error), headers, error ? 403 : 200);
}

async function enter(request, env, headers) {
  if (request.headers.get('Content-Type') !== 'application/x-www-form-urlencoded' ||
      !(Number(request.headers.get('Content-Length') ?? Infinity) <= 256)) {
    return new Response(null, { status: 400, headers });
  }
  const fields = new URLSearchParams(await request.text());
  const mode = fields.get('mode');
  const code = fields.has('resume') ? access(request)?.code : fields.get('code')?.trim();
  const digest = validCode.test(code) && await fingerprint(code);
  const resumed = fields.has('resume');
  if (!digest || !['timed','private','analytics','erase'].includes(mode) ||
      (resumed && String((await book(env).guest(digest))?.id) !== fields.get('resume'))) {
    return form(null, headers, 'Проверь код и выбранный режим входа.');
  }
  const grant = await book(env).choose(digest, mode);
  if (!grant) return form(null, headers, 'Код неверный или уже не действует. Попроси новое приглашение.');
  const seconds = Math.floor((grant.expires - Date.now()) / 1000);
  const selected = mode === 'erase' ? 'private' : mode;
  headers.set('Set-Cookie', `${cookie}=${selected}.${code}.${grant.grantId}; Secure; HttpOnly; SameSite=Lax; Path=/; Max-Age=${seconds}`);
  headers.set('Location', selected === 'private' ? '/' : '/read');
  return new Response(null, { status: 303, headers });
}

async function ownerAction(request, env, path, headers) {
  if (!matches(request.headers.get('Authorization'), `Bearer ${env.PILOT_OWNER}`)) {
    return new Response(null, { status: 403, headers });
  }
  const visits = book(env);
  const remove = /^\/owner\/remove\/([1-9]\d{0,8})$/.exec(path);
  let ticket;
  if (remove) await visits.remove(Number(remove[1]));
  else if (path === '/owner/issue') ticket = await visits.issue();
  else if (path !== '/owner/list') return new Response(null, { status: 404, headers });
  return Response.json({ ...await visits.report(), ticket }, { headers });
}

async function measure(request, env, headers) {
  const session = access(request);
  const event = /^([1-9]\d{0,8}):([0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}):(\d{1,10})$/.exec(
    request.headers.get('X-Axon-Visit'));
  if (!event || !session || session.mode === 'private' ||
      (request.headers.get('X-Axon-Grant') ?? '') !== session.grantId) {
    return new Response(null, {status:403, headers});
  }
  let snapshot;
  if (request.body !== null && request.headers.get('Content-Length') !== '0') {
    if (session.mode !== 'analytics' || request.headers.get('Content-Type') !== 'application/json' ||
        !(Number(request.headers.get('Content-Length') ?? Infinity) <= 32768)) {
      return new Response(null, {status:403, headers});
    }
    snapshot = await request.json().catch(() => null);
    if (!validSnapshot(snapshot)) return new Response(null, {status:400, headers});
  }
  const accepted = await book(env).record(await fingerprint(session.code),
    Number(event[1]), event[2], Number(event[3]), session.mode, session.grantId, snapshot);
  return new Response(null, { status: accepted ? 204 : 403, headers });
}

export async function entry(request, env, url, headers) {
  const path = url.pathname;
  if (request.method === 'GET') {
    if (path === '/owner') return page(dashboard, headers);
    if (path === '/join') return form(url.searchParams.has('new') ? null : await personal(request, env), headers);
  }
  if (request.method !== 'POST') return new Response(null, { status: 405, headers });
  if (request.headers.get('Origin') !== url.origin) return new Response(null, { status: 403, headers });
  if (path === '/join') return enter(request, env, headers);
  if (path === '/visit') return measure(request, env, headers);
  if (path === '/opponent') {
    const guest = await personal(request, env);
    if (!guest) return new Response(null, {status: 403, headers});
    return opponent(request, headers, topics, env, () => book(env).allowDebate(guest.id));
  }
  return ownerAction(request, env, path, headers);
}

export async function timedEdition(request, env, headers) {
  const guest = await personal(request, env);
  if (!guest || guest.mode === 'private') {
    headers.set('Location', '/join');
    return new Response(null, { status: 303, headers });
  }
  const asset = await env.ASSETS.fetch(new URL('/', request.url));
  headers.set('Content-Type', 'text/html; charset=utf-8');
  headers.set('Referrer-Policy', 'same-origin');
  headers.set('Content-Security-Policy', "frame-ancestors 'none'");
  // Install the listener synchronously so even a warm first frame is counted.
  const html = new HTMLRewriter().on('head', {
    element(head) {
      const extended = guest.mode === 'analytics' ? ` data-build="${Number(version.build_number)}"` : '';
      head.append(`<script src="/meter.js" data-guest="${guest.id}" data-grant="${guest.grantId}"${extended}></script>`, { html: true });
    },
  });
  return html.transform(new Response(asset.body, { status: asset.status, headers }));
}
