import { Pool } from "pg";
import { Adjustment, InventoryRepository, Item } from "./types";

type ItemRow = { sku: string; name: string; quantity: number; location: string; updated_at: Date };

const toItem = (r: ItemRow): Item => ({
  sku: r.sku,
  name: r.name,
  quantity: r.quantity,
  location: r.location,
  updatedAt: r.updated_at.toISOString(),
});

export class PostgresRepository implements InventoryRepository {
  private pool: Pool;

  constructor(connectionString: string) {
    this.pool = new Pool({
      connectionString,
      max: 10,
      ssl: process.env.PGSSLMODE === "disable" ? false : { rejectUnauthorized: true },
    });
  }

  async list() {
    const { rows } = await this.pool.query<ItemRow>("SELECT * FROM items ORDER BY sku");
    return rows.map(toItem);
  }

  async get(sku: string) {
    const { rows } = await this.pool.query<ItemRow>("SELECT * FROM items WHERE sku = $1", [sku]);
    return rows[0] ? toItem(rows[0]) : undefined;
  }

  async create(item: Omit<Item, "updatedAt">) {
    const { rows } = await this.pool.query<ItemRow>(
      "INSERT INTO items (sku, name, quantity, location) VALUES ($1, $2, $3, $4) RETURNING *",
      [item.sku, item.name, item.quantity, item.location],
    );
    return toItem(rows[0]);
  }

  async adjust(sku: string, delta: number, reason: string) {
    const client = await this.pool.connect();
    try {
      await client.query("BEGIN");
      const { rows } = await client.query<ItemRow>(
        "UPDATE items SET quantity = quantity + $2, updated_at = now() WHERE sku = $1 RETURNING *",
        [sku, delta],
      );
      if (!rows[0]) {
        await client.query("ROLLBACK");
        return undefined;
      }
      await client.query("INSERT INTO adjustments (sku, delta, reason) VALUES ($1, $2, $3)", [sku, delta, reason]);
      await client.query("COMMIT");
      return toItem(rows[0]);
    } catch (err) {
      await client.query("ROLLBACK").catch(() => undefined);
      // 23514 = check_violation (quantity >= 0)
      if ((err as { code?: string }).code === "23514") throw new RangeError("quantity cannot go below zero");
      throw err;
    } finally {
      client.release();
    }
  }

  async history(sku: string): Promise<Adjustment[]> {
    const { rows } = await this.pool.query(
      "SELECT sku, delta, reason, created_at FROM adjustments WHERE sku = $1 ORDER BY created_at",
      [sku],
    );
    return rows.map((r) => ({ sku: r.sku, delta: r.delta, reason: r.reason, createdAt: r.created_at.toISOString() }));
  }

  async ping() {
    await this.pool.query("SELECT 1");
    return true;
  }

  async close() {
    await this.pool.end();
  }
}
