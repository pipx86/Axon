import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import { runInNewContext } from 'node:vm';
import { validSnapshot } from './stats.mjs';

const source = await readFile(new URL('./report.js', import.meta.url), 'utf8');
const pilotReport = runInNewContext(`${source}\npilotReport`);
const midnight = Date.UTC(2026, 0, 1);
const dayMs = 86400000;
const guests = [{ id: 1 }, { id: 2 }, { id: 3 }];
const visit = (guest, started, stats) => ({ guest, started, ms: 10, stats });
const report = (visits, now = midnight, build = 0) =>
  structuredClone(pilotReport({ guests, visits }, now, build));

for (const day of [1, 3, 7]) {
  test(`D${day} closes at UTC midnight, even for an already observed return`, () => {
    const first = midnight - day * dayMs - 1;
    const visits = [visit(1, midnight - 1), visit(1, first), visit(2, first)];
    const cohort = now => report(visits, now).returns.find(row => row.day === day);
    assert.deepEqual(cohort(midnight - 1), { day, eligible: 0, returned: 0 });
    visits.push(visit(2, midnight));
    assert.deepEqual(cohort(midnight), { day, eligible: 2, returned: 1 });
  });
}

test('unordered visits count distinct readers and UTC dates, not unknown guests', () => {
  const first = midnight - 2 * dayMs - 1;
  const { people: [one, , empty], all, days } = report([
    visit(1, midnight), visit(2, midnight - 1), visit(1, first), visit(1, midnight - 1),
    visit(1, midnight - 2), visit(0, first - 1), visit(99, first - 1),
  ]);
  assert.deepEqual([one.first, one.last, one.days, one.streak], [first, midnight, 3, 2]);
  assert.deepEqual([empty.first, empty.last, empty.readers], [null, null, 0]);
  assert.deepEqual([all.readers, all.sessions, all.ms, all.days, all.extended], [2, 5, 50, 3, 0]);
  assert.equal(days[0].day, '2025-12-26');
  assert.deepEqual(days.slice(-3), [
    { day: '2025-12-30', readers: 0, sessions: 0 },
    { day: '2025-12-31', readers: 2, sessions: 3 },
    { day: '2026-01-01', readers: 1, sessions: 1 },
  ]);
});

const stats = overrides => ({
  build: 10, os: 'ios', browser: 'safari', width: 'phone', load: 0, errors: 0, frames: 4, slow: 1,
  features: { eye: 2 }, stages: [], stamps: [], ...overrides,
});
const logic = Object.freeze({
  mode: 'day', track: 'logic', level: 1, task: 1, starts: 1, ends: 0, seconds: 2, correct: 0, total: 0,
});

test('build selection leaves visits and retention intact, but filters samples and feature users', () => {
  const visits = [
    visit(1, midnight - 2 * dayMs, stats({ build: 2, stages: [logic] })),
    visit(1, midnight - dayMs, stats({ load: 180 })), visit(1, midnight, stats({ errors: 2 })),
    visit(2, midnight, stats({ build: 2 })),
  ];
  const { all, returns, builds } = report(visits, midnight, 10);
  assert.deepEqual(builds, [2, 10]);
  assert.deepEqual([all.readers, all.sessions, all.extended, all.stages.length], [2, 4, 1, 0]);
  assert.deepEqual(returns[0], { day: 1, eligible: 1, returned: 1 });
  assert.deepEqual(all.features.eye, { hits: 4, users: 1 });
  assert.deepEqual(all.tech, [{ os: 'ios', browser: 'safari', width: 'phone', build: 10,
    sessions: 2, loads: 1, load: 180, errors: 2, frames: 8, slow: 2 }]);
  assert.equal(report(visits).all.tech.length, 2);
});

test('harbor is practice only; per-level counts stay separate from the station', () => {
  for (const level of [1, 2, 3]) {
    const harbor = { ...logic, mode:'practice', track:'memory', level, ends:1, total:2 * level + 1, correct:2 };
    const station = { ...harbor, task:0, correct:1 };
    const allowed = (row, build = 22) => validSnapshot({
      revision:1, stats:stats({build, stages:[row]}),
    });
    assert.ok(allowed(station, 20));
    assert.ok(allowed(harbor));
    assert.ok(!allowed(harbor, 21));
    assert.ok(!allowed({...harbor, mode:'day'}));
    assert.ok(!allowed({...harbor, task:2}));
    assert.ok(!allowed({...harbor, track:'focus', total:3}));
    assert.ok(!allowed({...harbor, total:harbor.total - 1}));
    const {all} = report([visit(1, midnight, stats({build:22, stages:[station, harbor]}))]);
    assert.deepEqual(all.stages.map(r => [r.task, r.correct]), [[0, 1], [1, 2]]);
    assert.deepEqual(all.funnel, [1, 0, 0, 0, 0]);
  }
});

test('partial attempts count starters and finishers independently across sessions', () => {
  const focus = { ...logic, track: 'focus', task: 0, ends: 1 };
  const stamp = { mode: 'day', level: 1, motif: 0, detail: 'small', seen: 2, misses: 1 };
  const repeated = stats({ stages: [logic, focus], stamps: [stamp] });
  const { all, people } = report([
    visit(1, midnight, repeated), visit(1, midnight, repeated),
    visit(2, midnight, stats({ stages: [
      { ...logic, starts: 0, ends: 1, correct: 1, total: 1 }, { ...logic, level: 2 },
      { ...logic, task: 0 }, { ...logic, mode: 'practice' }, { ...focus, mode: 'practice' },
    ], stamps: [{ ...stamp, detail: 'large' }] })),
  ]);
  assert.deepEqual(all.funnel, [2, 1, 1, 0, 1]);
  assert.deepEqual(people[1].funnel, [1, 0, 0, 0, 1]);
  assert.equal(all.stages.length, 6);
  assert.deepEqual(all.stages.find(row => row.ends && row.track === 'logic'), {
    ...logic, starts: 2, ends: 1, seconds: 6, correct: 1, total: 1, users: 1, finishers: 1,
  });
  assert.deepEqual(all.stamps.find(row => row.detail === 'small'), { ...stamp, seen: 4, misses: 2 });
});
