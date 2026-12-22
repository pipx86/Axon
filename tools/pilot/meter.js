// Included before Flutter boots, only for an explicitly timed personal entry.
(() => {
  const guest = document.currentScript.dataset.guest;
  const tick = 15000;
  const breakLength = 30 * 60 * 1000;
  let session = crypto.randomUUID();
  let visibleMs = 0;
  let last;
  let hiddenAt;
  let timer;

  function send() {
    fetch('/visit', {
      method: 'POST', mode: 'same-origin', keepalive: true,
      headers: { 'X-Axon-Visit': `${guest}:${session}:${Math.floor(visibleMs)}` },
    }).catch(() => { /* An offline report must never interrupt the exercise. */ });
  }

  function update() {
    const now = performance.now();
    const gap = now - last;
    // A suspended browser can miss visibilitychange. Do not count the sleep.
    if (gap <= 2 * tick) visibleMs += gap;
    last = now;
    send();
  }

  function pause() {
    if (timer === undefined) return;
    clearInterval(timer);
    timer = undefined;
    hiddenAt = Date.now();
    update();
  }

  function sync() {
    if (document.visibilityState !== 'visible') return pause();
    if (timer !== undefined) return;
    if (hiddenAt !== undefined && Date.now() - hiddenAt >= breakLength) {
      session = crypto.randomUUID();
      visibleMs = 0;
    }
    last = performance.now();
    timer = setInterval(update, tick);
    send();
  }

  window.addEventListener('flutter-first-frame', () => {
    document.addEventListener('visibilitychange', sync);
    window.addEventListener('pagehide', pause);
    window.addEventListener('pageshow', sync);
    sync();
  }, { once: true });
})();
