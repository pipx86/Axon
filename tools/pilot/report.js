function pilotReport({ guests, visits }, now = Date.now(), build = 0) {
  const dayMs = 86400000;
  const utcDay = time => Math.floor(time / dayMs);
  const today = utcDay(now);
  const builds = new Set();
  const returns = [1, 3, 7].map(day => ({ day, eligible: 0, returned: 0 }));
  const days = Array.from({ length: 7 }, (_, i) => ({
    day: new Date((today - 6 + i) * dayMs).toISOString().slice(0, 10), readers: 0, sessions: 0,
  }));

  function summary(id) {
    return {
      id, sessions: 0, ms: 0, first: null, last: null, days: new Set(), streak: 0,
      readers: 0, extended: 0, features: Object.create(null), stages: new Map(), stamps: new Map(),
      tech: new Map(), funnel: [0, 0, 0, 0, 0],
    };
  }

  function record(target, started, ms, day) {
    target.sessions++;
    target.ms += ms;
    if (target.first === null || started < target.first) target.first = started;
    if (target.last === null || started > target.last) target.last = started;
    target.days.add(day);
  }

  function finish(target) {
    for (const day of target.days) {
      if (target.days.has(day - 1)) continue;
      let length = 1;
      while (target.days.has(day + length)) length++;
      target.streak = Math.max(target.streak, length);
    }
    target.days = target.days.size;
    target.stages = Array.from(target.stages.values());
    target.stamps = Array.from(target.stamps.values());
    target.tech = Array.from(target.tech.values());
    return target;
  }

  const finishStep = { focus: 2, memory: 3, logic: 4 };
  const stageCounts = ['starts', 'ends', 'seconds', 'correct', 'total'];
  const stampCounts = ['seen', 'misses'];
  const techCounts = ['sessions', 'loads', 'load', 'errors', 'frames', 'slow'];
  function accumulate(map, key, row, counts) {
    let sum = map.get(key);
    if (!sum) {
      sum = { ...row };
      map.set(key, sum);
    } else {
      for (const field of counts) sum[field] += row[field];
    }
    return sum;
  }

  const all = summary(0);
  const byGuest = new Map();
  for (const { id } of guests) byGuest.set(id, summary(id));
  for (const { guest, started, ms, stats } of visits) {
    const person = byGuest.get(guest);
    if (!person) continue;
    const day = utcDay(started);
    const recent = days[day - today + 6];
    if (recent) {
      recent.sessions++;
      if (!person.days.has(day)) recent.readers++;
    }
    record(person, started, ms, day);
    record(all, started, ms, day);
    if (!stats) continue;
    builds.add(stats.build);
    if (build && stats.build !== build) continue;
    person.extended = 1;
    for (const code of Object.keys(stats.features)) {
      const feature = person.features[code] ??= { hits: 0, users: 1 };
      feature.hits += stats.features[code];
    }
    for (const row of stats.stages) {
      const key = `${row.mode}:${row.track}:${row.level}:${row.task}`;
      accumulate(person.stages, key, row, stageCounts);
    }
    for (const row of stats.stamps) {
      const key = `${row.mode}:${row.level}:${row.motif}:${row.detail}`;
      accumulate(person.stamps, key, row, stampCounts);
    }
    const { os, browser, width, load, errors, frames, slow } = stats;
    const key = `${os}:${browser}:${width}:${stats.build}`;
    let tech = person.tech.get(key);
    if (!tech) {
      tech = { os, browser, width, build: stats.build, sessions: 0, loads: 0, load: 0, errors: 0, frames: 0, slow: 0 };
      person.tech.set(key, tech);
    }
    tech.sessions++;
    if (load) tech.loads++;
    tech.load += load;
    tech.errors += errors;
    tech.frames += frames;
    tech.slow += slow;
  }

  // Roll up once per invitation: repeated sessions and attempts never add readers.
  const people = [];
  for (const person of byGuest.values()) {
    if (person.sessions) {
      person.readers = 1;
      all.readers++;
      for (const cohort of returns) {
        const due = utcDay(person.first) + cohort.day;
        if (due >= today) continue;
        cohort.eligible++;
        if (person.days.has(due)) cohort.returned++;
      }
    }
    all.extended += person.extended;
    person.funnel[0] = person.extended;
    for (const code of Object.keys(person.features)) {
      const feature = all.features[code] ??= { hits: 0, users: 0 };
      feature.hits += person.features[code].hits;
      feature.users++;
    }
    for (const [key, row] of person.stages) {
      const sum = accumulate(all.stages, key, row, stageCounts);
      row.users = Number(row.starts > 0);
      row.finishers = Number(row.ends > 0);
      sum.users = (sum.users ?? 0) + row.users;
      sum.finishers = (sum.finishers ?? 0) + row.finishers;
      if (row.mode !== 'day') continue;
      if (row.track === 'focus' && row.starts) person.funnel[1] = 1;
      if (row.ends) person.funnel[finishStep[row.track]] = 1;
    }
    for (let i = 0; i < all.funnel.length; i++) all.funnel[i] += person.funnel[i];
    for (const [key, row] of person.stamps) accumulate(all.stamps, key, row, stampCounts);
    for (const [key, row] of person.tech) accumulate(all.tech, key, row, techCounts);
    people.push(finish(person));
  }
  return { all: finish(all), people, returns, days, builds: Array.from(builds).sort((a, b) => a - b) };
}
