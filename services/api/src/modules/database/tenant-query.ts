import { Pool, PoolClient, QueryResult, QueryResultRow } from 'pg';

export async function withTenant<T extends QueryResultRow>(
  pool: Pool,
  tenantId: string,
  work: (client: PoolClient) => Promise<QueryResult<T>>,
  userId?: string,
): Promise<QueryResult<T>> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query("SELECT set_config('app.tenant_id', $1, true)", [tenantId]);
    await client.query("SELECT set_config('app.user_id', $1, true)", [userId ?? '']);
    const result = await work(client);
    await client.query('COMMIT');
    return result;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}
