// Run next to wrangler.jsonc in an unpacked Pilot ZIP. This never deploys.
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { readFile, stat } from 'node:fs/promises';
import { get } from 'node:https';
import { unstable_dev } from 'wrangler';

const password = () => randomBytes(24).toString('hex');
const login = value => `Basic ${Buffer.from(`axon:${value}`).toString('base64')}`;
const invitation = password();
const auth = { authorization: login(invitation) };
const key = 'if-none-match';
const files = [
  '/', '/manifest.json', '/flutter_bootstrap.js', '/flutter_service_worker.js',
  '/main.dart.js', '/canvaskit/canvaskit.wasm', '/canvaskit/chromium/canvaskit.wasm',
  '/assets/assets/stamps.webp', '/assets/assets/post.webp', '/assets/assets/sounds/leaf.wav',
];

async function localPilot(secret, check) {
  const worker = await unstable_dev('access.mjs', {
    config: 'wrangler.jsonc', local: true, localProtocol: 'https', ip: '127.0.0.1',
    port: 0, inspectorPort: 0, persist: false, logLevel: 'error', envFiles: [],
    vars: { PILOT_PASSWORD: secret },
    experimental: { disableExperimentalWarning: true, watch: false, disableDevRegistry: true },
  });
  try {
    await check(async (path, expected, headers = {}, method = 'GET') => {
      // Only this loopback server uses Wrangler's self-signed development cert.
      // No redirects, no public host, and no global TLS settings.
      const response = await new Promise((resolve, reject) => {
        get({
          host: '127.0.0.1', port: worker.port, path, headers, method,
          rejectUnauthorized: false, signal: AbortSignal.timeout(10000),
        }, resolve).on('error', reject);
      });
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
        const local = await stat(path === '/' ? 'web/index.html' : `web${path}`);
        assert.equal(size, local.size, label);
        assert.ok(size > 0 && result.etag, `${label}: нет данных или ETag`);
        if (path.endsWith('.wasm')) assert.match(result['content-type'], /^application\/wasm/, label);
      }
      return result.etag;
    });
  } finally {
    await worker.stop();
  }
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
  await request('/missing-file.js', 404, auth);
  console.log(`Проверены вход, повторная загрузка и смена версии: ${files.length} ресурсов.`);
});
await localPilot('', async request => {
  for (const [path, tag] of tags) await request(path, 403, { ...auth, [key]: tag });
  console.log('После отзыва пароля доступ закрыт, включая запросы с прежним ETag.');
});
