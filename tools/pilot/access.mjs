// The pilot has one shared invitation, not individual user accounts.
const encoder = new TextEncoder();

export default {
  async fetch(request, env) {
    const headers = new Headers({
      'Cache-Control': 'private, no-store',
      'Referrer-Policy': 'no-referrer',
      'X-Robots-Tag': 'noindex, nofollow',
    });
    if (new URL(request.url).protocol !== 'https:' || !env.PILOT_PASSWORD) {
      return new Response(null, { status: 403, headers });
    }
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      headers.set('Allow', 'GET, HEAD');
      return new Response(null, { status: 405, headers });
    }

    const credentials = encoder.encode(`axon:${env.PILOT_PASSWORD}`);
    const expected = encoder.encode(`Basic ${btoa(String.fromCharCode(...credentials))}`);
    const actual = encoder.encode(request.headers.get('Authorization') ?? '');
    if (actual.length !== expected.length || !crypto.subtle.timingSafeEqual(actual, expected)) {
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
