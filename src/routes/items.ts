import { NextFunction, Request, Response, Router } from "express";
import { z } from "zod";
import { Config } from "../config";
import { InventoryRepository } from "../db/types";

const newItem = z.object({
  sku: z.string().regex(/^[A-Z0-9-]{2,32}$/),
  name: z.string().min(1).max(200),
  quantity: z.number().int().nonnegative(),
  location: z.string().min(1).max(20),
});

const adjustment = z.object({
  delta: z.number().int().refine((d) => d !== 0, "delta must not be 0"),
  reason: z.string().min(1).max(200),
});

export function itemsRouter(repo: InventoryRepository, config: Config) {
  const r = Router();

  const requireAdmin = (req: Request, res: Response, next: NextFunction) => {
    if (req.header("authorization") !== `Bearer ${config.adminApiToken}`) {
      return res.status(401).json({ error: "admin token required" });
    }
    next();
  };

  r.get("/items", async (_req, res) => {
    res.json(await repo.list());
  });

  r.get("/items/low-stock", async (_req, res) => {
    const items = await repo.list();
    res.json({
      threshold: config.lowStockThreshold,
      items: items.filter((i) => i.quantity <= config.lowStockThreshold),
    });
  });

  r.get("/items/:sku", async (req, res) => {
    const item = await repo.get(req.params.sku);
    if (!item) return res.status(404).json({ error: "not found" });
    res.json({ ...item, history: await repo.history(item.sku) });
  });

  r.post("/items", requireAdmin, async (req, res) => {
    const parsed = newItem.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });
    if (await repo.get(parsed.data.sku)) return res.status(409).json({ error: "sku exists" });
    res.status(201).json(await repo.create(parsed.data));
  });

  r.post("/items/:sku/adjust", requireAdmin, async (req, res) => {
    const parsed = adjustment.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });
    try {
      const item = await repo.adjust(req.params.sku, parsed.data.delta, parsed.data.reason);
      if (!item) return res.status(404).json({ error: "not found" });
      res.json(item);
    } catch (err) {
      if (err instanceof RangeError) return res.status(422).json({ error: err.message });
      throw err;
    }
  });

  return r;
}
