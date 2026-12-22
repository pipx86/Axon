import { DurableObject } from 'cloudflare:workers';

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
      CREATE TABLE IF NOT EXISTS visits (
        guest INTEGER NOT NULL REFERENCES guests(id) ON DELETE CASCADE,
        session TEXT NOT NULL, started INTEGER NOT NULL, ms INTEGER NOT NULL,
        PRIMARY KEY (guest, session)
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
      'SELECT id, expires FROM guests WHERE digest = ? AND expires > ?', digest, Date.now(),
    );
    return guest ?? null;
  }

  record(digest, id, session, ms) {
    const guest = this.guest(digest);
    if (guest?.id !== id) return false;
    const now = Date.now();
    // Cumulative durations make retries, pagehide and reordered ticks idempotent.
    // Never let an untrusted client backdate a visit or add more than wall time.
    this.sql.exec(`INSERT INTO visits (guest, session, started, ms) VALUES (?, ?, ?, 0)
      ON CONFLICT(guest, session) DO UPDATE SET ms = max(ms, min(?, ? - started))`,
      id, session, now, ms, now);
    return true;
  }

  report() {
    const now = Date.now();
    return {
      guests: this.sql.exec('SELECT id, expires FROM guests WHERE expires > ? ORDER BY id DESC', now).toArray(),
      visits: this.sql.exec(`SELECT guest, started, ms FROM visits JOIN guests ON guest = guests.id
        WHERE expires > ? ORDER BY started DESC`, now).toArray(),
    };
  }
}
