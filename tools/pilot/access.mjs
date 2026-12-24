import { entry, matches, personal, timedEdition } from './entries.mjs';
export { Visits } from './visits.mjs';

const encoder = new TextEncoder();

export default {
  async fetch(request, env) {
    const headers = new Headers({
      'Cache-Control': 'private, no-store',
      'Referrer-Policy': 'no-referrer',
      'X-Robots-Tag': 'noindex, nofollow',
    });
    const url = new URL(request.url);
    if (url.protocol !== 'https:' || !env.PILOT_PASSWORD) {
      return new Response(null, { status: 403, headers });
    }
    const enabled = env.PILOT_OWNER?.length >= 32 && env.PILOT_OWNER !== env.PILOT_PASSWORD;
    if (enabled && /^\/(?:owner(?:\/.*)?|join|visit|opponent)$/.test(url.pathname)) {
      return entry(request, env, url, headers);
    }
    if (enabled && url.pathname === '/read' && request.method === 'GET') {
      return timedEdition(request, env, headers);
    }
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      headers.set('Allow', 'GET, HEAD');
      return new Response(null, { status: 405, headers });
    }

    const credentials = encoder.encode(`axon:${env.PILOT_PASSWORD}`);
    const expected = `Basic ${btoa(String.fromCharCode(...credentials))}`;
    if (!matches(request.headers.get('Authorization'), expected) &&
        !(enabled && await personal(request, env))) {
      headers.set('WWW-Authenticate', 'Basic realm="Axon", charset="UTF-8"');
      return new Response(null, { status: 401, headers });
    }

    // Only the browser may keep a copy. Every reuse must pass the invitation
    // check above, even if the request has a matching ETag from an earlier visit.
    const validate = new Headers();
    const tag = request.headers.get('If-None-Match');
    if (tag) validate.set('If-None-Match', tag);
    const asset = await env.ASSETS.fetch(new Request(request.url, {
      method: request.method,
      headers: validate,
    }));
    if ((asset.status === 200 && asset.headers.has('ETag')) || asset.status === 304) {
      headers.set('Cache-Control', 'private, no-cache, must-revalidate');
    }
    const response = new Response(asset.body, asset);
    headers.forEach((value, name) => response.headers.set(name, value));
    return response;
  },
};
