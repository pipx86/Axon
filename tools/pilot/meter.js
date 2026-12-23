// Injected only at /read. No persistent queue: changing consent must never
// replay measurements from a different invitation, tab or earlier visit.
(() => {
  const { guest, grant, build } = document.currentScript.dataset;
  const tick = 15000;
  const breakLength = 30 * 60 * 1000;
  let session = crypto.randomUUID();
  let visibleMs = 0;
  let last, hiddenAt, timer, pending, frame;
  let stopped = false;
  let stats, revision = 0, delivered = 0;
  window.axonChoices = () => location.assign('/join');

  function counters(load) {
    const ua = navigator.userAgent;
    const os = /iPad|iPhone|iPod/.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1) ? 'ios'
      : /Android/.test(ua) ? 'android' : /Windows/.test(ua) ? 'windows' : /Macintosh/.test(ua) ? 'mac' : 'other';
    const browser = /Edg[AiOS]*\//.test(ua) ? 'edge' : /Firefox|FxiOS/.test(ua) ? 'firefox'
      : /Chrome|CriOS/.test(ua) ? 'chrome' : /Safari/.test(ua) ? 'safari' : 'other';
    const width = innerWidth < 360 ? 'small' : innerWidth < 600 ? 'phone' : 'wide';
    revision = 1;
    delivered = 0;
    return { build: Number(build), os, browser, width, load, errors: 0, frames: 0, slow: 0,
      features: Object.create(null), stages: [], stamps: [] };
  }

  function send() {
    clearTimeout(pending);
    pending = undefined;
    if (stopped) return;
    const headers = { 'X-Axon-Visit': `${guest}:${session}:${Math.floor(visibleMs)}` };
    if (grant) headers['X-Axon-Grant'] = grant;
    const id = session;
    const seq = revision;
    let body;
    if (stats && seq > delivered) {
      headers['Content-Type'] = 'application/json';
      body = JSON.stringify({ revision:seq, stats });
    }
    fetch('/visit', {method:'POST', mode:'same-origin', keepalive:true, headers, body})
      .then(resp => {
        if (resp.status === 403) {
          stopped = true;
          clearInterval(timer);
          clearTimeout(pending);
          cancelAnimationFrame(frame);
          delete window.axonSignal;
        } else if (resp.ok && session === id) delivered = Math.max(delivered, seq);
      }).catch(() => { /* An offline report must never interrupt the exercise. */ });
  }

  function update() {
    const now = performance.now();
    const gap = now - last;
    if (gap <= 2 * tick) visibleMs += gap;
    last = now;
    send();
  }

  function signal(name, args) {
    if (!stats || stopped || timer === undefined) return;
    if (name === 'start' || name === 'finish') {
      const [mode, track, level, task, correct, total, seconds] = args;
      let row = stats.stages.find(r => r.mode === mode && r.track === track && r.level === level && r.task === task);
      if (!row) {
        row = {mode, track, level, task, starts:0, ends:0, seconds:0, correct:0, total:0};
        stats.stages.push(row);
      }
      if (name === 'start') row.starts++;
      else {
        row.ends++;
        row.correct += correct;
        row.total += total;
        row.seconds += seconds;
      }
    } else if (name === 'target') {
      const [mode, level, motif, detail, missed] = args;
      let row = stats.stamps.find(r => r.mode === mode && r.level === level && r.motif === motif && r.detail === detail);
      if (!row) {
        row = {mode, level, motif, detail, seen:0, misses:0};
        stats.stamps.push(row);
      }
      row.seen++;
      if (missed) row.misses++;
    } else stats.features[name] = (stats.features[name] ?? 0) + 1;
    revision++;
    pending ??= setTimeout(update, 1200);
  }

  // A bounded sample of browser frame intervals after gestures, not FPS.
  function sample() {
    if (stopped || !stats || frame !== undefined || timer === undefined || stats.frames >= 1200) return;
    let count = 0, previous;
    function measure(now) {
      frame = undefined;
      if (stopped || timer === undefined || document.hidden) return;
      if (previous !== undefined) {
        stats.frames++;
        if (now - previous > 50) stats.slow++;
        revision++;
        count++;
      }
      previous = now;
      if (count < 12 && stats.frames < 1200) frame = requestAnimationFrame(measure);
    }
    frame = requestAnimationFrame(measure);
  }

  function pause() {
    if (timer === undefined || stopped) return;
    clearInterval(timer);
    timer = undefined;
    cancelAnimationFrame(frame);
    frame = undefined;
    hiddenAt = Date.now();
    update();
  }

  function sync() {
    if (document.visibilityState !== 'visible') return pause();
    if (timer !== undefined || stopped) return;
    if (hiddenAt !== undefined && Date.now() - hiddenAt >= breakLength) {
      session = crypto.randomUUID();
      visibleMs = 0;
      if (build) stats = counters(0);
    }
    last = performance.now();
    timer = setInterval(update, tick);
    send();
  }

  window.addEventListener('flutter-first-frame', () => {
    if (build) {
      stats = counters(Math.min(600000, Math.round(performance.now())));
      window.axonSignal = signal;
      window.addEventListener('pointerdown', sample, {passive:true, capture:true});
      const error = () => {
        if (!stopped && timer !== undefined && stats.errors < 100000) {
          stats.errors++;
          revision++;
        }
      };
      window.addEventListener('error', error);
      window.addEventListener('unhandledrejection', error);
    }
    document.addEventListener('visibilitychange', sync);
    window.addEventListener('pagehide', pause);
    window.addEventListener('pageshow', sync);
    sync();
  }, { once: true });
})();
