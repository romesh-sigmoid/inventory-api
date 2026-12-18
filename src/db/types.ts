export interface Item {
  sku: string;
  name: string;
  quantity: number;
  location: string;
  updatedAt: string;
}

export interface Adjustment {
  sku: string;
  delta: number;
  reason: string;
  createdAt: string;
}

export interface InventoryRepository {
  list(): Promise<Item[]>;
  get(sku: string): Promise<Item | undefined>;
  create(item: Omit<Item, "updatedAt">): Promise<Item>;
  adjust(sku: string, delta: number, reason: string): Promise<Item | undefined>;
  history(sku: string): Promise<Adjustment[]>;
  ping(): Promise<boolean>;
  close(): Promise<void>;
}
