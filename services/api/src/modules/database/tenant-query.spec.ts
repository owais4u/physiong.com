import { Pool, PoolClient } from 'pg';
import { withTenant } from './tenant-query';

describe('withTenant', () => {
  const client = {
    query: jest.fn(),
    release: jest.fn(),
  } as unknown as PoolClient;
  const pool = { connect: jest.fn().mockResolvedValue(client) } as unknown as Pool;

  beforeEach(() => jest.clearAllMocks());

  it('sets transaction-local tenant context before executing the query and commits', async () => {
    const result = { rows: [{ id: 'record' }] } as never;
    (client.query as jest.Mock).mockResolvedValueOnce(undefined).mockResolvedValueOnce(undefined).mockResolvedValueOnce(undefined).mockResolvedValueOnce(result);
    const response = await withTenant(pool, 'tenant-id', (db) => db.query('SELECT * FROM app.organizations'));
    expect(response).toBe(result);
    expect(client.query).toHaveBeenNthCalledWith(1, 'BEGIN');
    expect(client.query).toHaveBeenNthCalledWith(2, "SELECT set_config('app.tenant_id', $1, true)", ['tenant-id']);
    expect(client.query).toHaveBeenNthCalledWith(3, "SELECT set_config('app.user_id', $1, true)", ['']);
    expect(client.query).toHaveBeenNthCalledWith(5, 'COMMIT');
    expect(client.release).toHaveBeenCalledTimes(1);
  });

  it('rolls back failed work and always releases the connection', async () => {
    (client.query as jest.Mock).mockResolvedValueOnce(undefined).mockResolvedValueOnce(undefined).mockResolvedValueOnce(undefined).mockRejectedValueOnce(new Error('query failed')).mockResolvedValueOnce(undefined);
    await expect(withTenant(pool, 'tenant-id', (db) => db.query('broken SQL'))).rejects.toThrow('query failed');
    expect(client.query).toHaveBeenCalledWith('ROLLBACK');
    expect(client.release).toHaveBeenCalledTimes(1);
  });
});
