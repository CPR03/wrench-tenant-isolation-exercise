import { Pool, PoolClient } from 'pg';

export const pool = new Pool({
  host: process.env.PGHOST ?? 'localhost',
  port: Number(process.env.PGPORT ?? 55432),
  user: process.env.PGUSER ?? 'app_user',
  password: process.env.PGPASSWORD ?? 'app_pw',
  database: process.env.PGDATABASE ?? 'wrench',
});

/**
 * Runs `fn` with the tenant context set for the duration of a single
 * transaction. Every tenant-scoped query is expected to go through here so that
 * `app.current_org_id` is set before any row is read or written.
 *
 * `set_config(..., true)` scopes the setting to the current transaction only, so
 * it cannot leak onto the next checkout of this pooled connection.
 */
export async function withOrgContext<T>(
  orgId: string,
  fn: (client: PoolClient) => Promise<T>,
): Promise<T> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query('SELECT set_config($1, $2, true)', ['app.current_org_id', orgId]);
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}
