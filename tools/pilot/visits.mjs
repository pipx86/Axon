import { DurableObject } from 'cloudflare:workers';
import { budgetSchema, reserve } from './opponent.mjs';

const lifetime = 30 * 24 * 60 * 60 * 1000;
const encoder = new TextEncoder();

// Only uniformly random, server-issued 144-bit invitations, never human passwords.
export async function fingerprint(code) {
  return new Uint8Array(await crypto.subtle.digest('SHA-256', encoder.encode(code)));
}

export class Visits extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.sql.exec(`
      CREATE TABLE IF NOT EXISTS guests (
        id INTEGER PRIMARY KEY AUTOINCREMENT, digest BLOB NOT NULL UNIQUE,
        expires INTEGER NOT NULL
      );
      ${budgetSchema}
      CREATE TABLE IF NOT EXISTS visits (
        guest INTEGER NOT NULL REFERENCES guests(id) ON DELETE CASCADE,
        session TEXT NOT NULL, started INTEGER NOT NULL, ms INTEGER NOT NULL,
        PRIMARY KEY (guest, session)
      );
      CREATE TABLE IF NOT EXISTS choices (
        guest INTEGER PRIMARY KEY REFERENCES guests(id) ON DELETE CASCADE,
        mode TEXT NOT NULL, grantId TEXT NOT NULL, chosen INTEGER
      );
      CREATE TABLE IF NOT EXISTS snapshots (
        guest INTEGER NOT NULL, session TEXT NOT NULL, revision INTEGER NOT NULL,
        stats TEXT NOT NULL, PRIMARY KEY (guest, session),
        FOREIGN KEY (guest, session) REFERENCES visits(guest, session) ON DELETE CASCADE
      );
    `);
  }

  async issue() {
    const code = btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(18))))
      .replaceAll('+', '-').replaceAll('/', '_');
    const digest = await fingerprint(code);
    const expires = Date.now() + lifetime;
    const { id } = this.sql.exec(
      'INSERT INTO guests (digest, expires) VALUES (?, ?) RETURNING id', digest, expires,
    ).one();
    // The first outstanding invitation always expires first.
    if (await this.ctx.storage.getAlarm() === null) await this.ctx.storage.setAlarm(expires);
    return { id, code, expires };
  }

  async alarm() {
    this.sql.exec('DELETE FROM guests WHERE expires <= ?', Date.now());
    const { next } = this.sql.exec('SELECT min(expires) AS next FROM guests').one();
    if (next !== null) await this.ctx.storage.setAlarm(next);
  }

  remove(id) {
    this.sql.exec('DELETE FROM guests WHERE id = ?', id);
  }

  guest(digest) {
    const [guest] = this.sql.exec(
      `SELECT id, expires, mode, grantId FROM guests LEFT JOIN choices ON guest = id
        WHERE digest = ? AND expires > ?`, digest, Date.now(),
    );
    return guest ?? null;
  }

  choose(digest, mode) {
    const guest = this.guest(digest);
    if (!guest || !['private', 'timed', 'analytics', 'erase'].includes(mode)) return null;
    // A previous page must not send old counters with a newly selected cookie.
    const grantId = crypto.randomUUID();
    this.ctx.storage.transactionSync(() => {
      if (mode === 'erase') this.sql.exec('DELETE FROM visits WHERE guest = ?', guest.id);
      this.sql.exec(`INSERT OR REPLACE INTO choices (guest, mode, grantId, chosen)
        VALUES (?, ?, ?, ?)`, guest.id, mode === 'erase' ? 'private' : mode,
        grantId, mode === 'analytics' || mode === 'timed' ? Date.now() : null);
    });
    return { expires: guest.expires, grantId };
  }

  allowDebate(id) {
    return this.ctx.storage.transactionSync(() => reserve(this.sql, id, Date.now()));
  }

  record(digest, id, session, ms, mode, grantId, snapshot) {
    const guest = this.guest(digest);
    if (!guest || guest.id !== id || !['timed', 'analytics'].includes(mode)) return false;
    // Pre-analytics invitations had no choice row and allow time only.
    if ((guest.mode ?? 'timed') !== mode || (guest.grantId ?? '') !== grantId ||
        (snapshot && mode !== 'analytics')) return false;
    const now = Date.now();
    // Cumulative durations make retries, pagehide and reordered ticks idempotent.
    // Never let an untrusted client backdate a visit or add more than wall time.
    this.sql.exec(`INSERT INTO visits (guest, session, started, ms) VALUES (?, ?, ?, 0)
      ON CONFLICT(guest, session) DO UPDATE SET ms = max(ms, min(?, ? - started))`,
        id, session, now, ms, now);
    if (snapshot) {
      this.sql.exec(`INSERT INTO snapshots (guest, session, revision, stats) VALUES (?, ?, ?, ?)
        ON CONFLICT(guest, session) DO UPDATE SET revision=excluded.revision, stats=excluded.stats
        WHERE excluded.revision > snapshots.revision`,
        id, session, snapshot.revision, JSON.stringify(snapshot.stats));
    }
    return true;
  }

  report() {
    const now = Date.now();
    return {
      guests: this.sql.exec('SELECT id, expires FROM guests WHERE expires > ? ORDER BY id DESC', now).toArray(),
      visits: this.sql.exec(`SELECT visits.guest, started, ms, stats FROM visits
        JOIN guests ON visits.guest = guests.id LEFT JOIN snapshots
        ON visits.guest = snapshots.guest AND visits.session = snapshots.session
        WHERE expires > ? ORDER BY started DESC`, now).toArray()
        .map(({guest, started, ms, stats}) => stats
          ? {guest, started, ms, stats: JSON.parse(stats)} : {guest, started, ms}),
    };
  }
}
