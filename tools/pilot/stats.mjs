// Only counters and fixed categories cross the invitation boundary. Never store
// arbitrary payloads, user agents, free text, URLs, answers or stack traces.
const features = new Set(['practice', 'album', 'progress', 'stamp', 'eye', 'night',
  'sound', 'compare', 'review', 'history', 'weekly', 'graph', 'settings']);
const count = (n, max = 100000) => Number.isSafeInteger(n) && n >= 0 && n <= max;
const object = value => value !== null && typeof value === 'object' && !Array.isArray(value);
const fields = (item, keys) => object(item) && Object.keys(item).length === keys.length &&
  keys.every(k => Object.hasOwn(item, k));
const condition = row => ['day', 'practice'].includes(row.mode) && [1, 2, 3].includes(row.level);

function stage(row, build) {
  if (!fields(row, ['mode', 'track', 'level', 'task', 'starts', 'ends', 'seconds', 'correct', 'total']) ||
      !condition(row) || !['focus', 'memory', 'logic'].includes(row.track) ||
      !count(row.starts, 1000) || !count(row.ends, 1000) || !(row.starts || row.ends) ||
      !count(row.seconds, row.ends * 86400) || !count(row.correct, row.total)) return false;
  if (row.track !== 'logic') {
    const questions = row.track === 'focus' ? 3 : row.level * 2 + 1;
    const harbor = build >= 22 && row.mode === 'practice' && row.track === 'memory' && row.task === 1;
    return (row.task === 0 || harbor) && row.total === row.ends * questions;
  }
  return count(row.task, row.level === 1 ? 7 : 4) && (row.task > 0 || row.level === 1) &&
    row.total === row.ends * (row.level === 3 ? 2 : 1);
}

function stamp(row) {
  return fields(row, ['mode', 'level', 'motif', 'detail', 'seen', 'misses']) &&
    condition(row) && count(row.motif, 14) && ['large','small'].includes(row.detail) &&
    count(row.seen, 3000) && row.seen > 0 && count(row.misses, row.seen);
}

export function validSnapshot(data) {
  if (!fields(data, ['revision', 'stats']) || !count(data.revision, 10000000) || data.revision < 1) return false;
  const s = data.stats;
  return fields(s, ['build','os','browser','width','load','errors','frames','slow','features','stages','stamps']) &&
    count(s.build, 100000) && s.build >= 20 &&
    ['ios','android','windows','mac','other'].includes(s.os) &&
    ['safari','chrome','firefox','edge','other'].includes(s.browser) &&
    ['small','phone','wide'].includes(s.width) && count(s.load, 600000) &&
    count(s.errors) && count(s.frames, 1200) && count(s.slow, s.frames) && object(s.features) &&
    Object.entries(s.features).every(([key, n]) => features.has(key) && count(n) && n > 0) &&
    Array.isArray(s.stages) && s.stages.length <= (s.build >= 22 ? 47 : 44) &&
    s.stages.every(row => stage(row, s.build)) &&
    Array.isArray(s.stamps) && s.stamps.length <= 180 && s.stamps.every(stamp);
}
