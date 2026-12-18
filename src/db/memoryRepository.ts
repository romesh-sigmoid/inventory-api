import { Adjustment, InventoryRepository, Item } from "./types";

/** In-memory store used for local demos and tests when DATABASE_URL is not set. */
export class MemoryRepository implements InventoryRepository {
  private items = new Map<string, Item>();
  private adjustments: Adjustment[] = [];

  constructor(seed: Omit<Item, "updatedAt">[] = []) {
    seed.forEach((i) => this.items.set(i.sku, { ...i, updatedAt: new Date().toISOString() }));
  }

  async list() {
    return [...this.items.values()].sort((a, b) => a.sku.localeCompare(b.sku));
  }

  async get(sku: string) {
    return this.items.get(sku);
  }

  async create(item: Omit<Item, "updatedAt">) {
    const created = { ...item, updatedAt: new Date().toISOString() };
    this.items.set(item.sku, created);
    return created;
  }

  async adjust(sku: string, delta: number, reason: string) {
    const item = this.items.get(sku);
    if (!item) return undefined;
    if (item.quantity + delta < 0) throw new RangeError("quantity cannot go below zero");
    item.quantity += delta;
    item.updatedAt = new Date().toISOString();
    this.adjustments.push({ sku, delta, reason, createdAt: item.updatedAt });
    return item;
  }

  async history(sku: string) {
    return this.adjustments.filter((a) => a.sku === sku);
  }

  async ping() {
    return true;
  }

  async close() {}
}

export const DEMO_ITEMS: Omit<Item, "updatedAt">[] = [
  { sku: "BOLT-M8", name: "Hex bolt M8 x 40", quantity: 420, location: "A-01" },
  { sku: "NUT-M8", name: "Hex nut M8", quantity: 8, location: "A-02" },
  { sku: "WASH-M8", name: "Flat washer M8", quantity: 150, location: "A-03" },
  { sku: "DRILL-6", name: "HSS drill bit 6 mm", quantity: 4, location: "B-11" },
  { sku: "GLOVE-L", name: "Work gloves, size L", quantity: 36, location: "C-02" },
];
