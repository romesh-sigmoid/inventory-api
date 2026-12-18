import { Router } from "express";
import { InventoryRepository } from "../db/types";

export function healthRouter(repo: InventoryRepository) {
  const r = Router();
  r.get("/healthz", (_req, res) => res.json({ status: "ok" }));
  r.get("/readyz", async (_req, res) => {
    try {
      await repo.ping();
      res.json({ status: "ready" });
    } catch {
      res.status(503).json({ status: "database unavailable" });
    }
  });
  return r;
}
