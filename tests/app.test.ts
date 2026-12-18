import request from "supertest";
import { beforeEach, describe, expect, it } from "vitest";
import { createApp } from "../src/app";
import { Config } from "../src/config";
import { DEMO_ITEMS, MemoryRepository } from "../src/db/memoryRepository";

const config: Config = {
  port: 0, nodeEnv: "test", logLevel: "silent", adminApiToken: "t0ken", lowStockThreshold: 10,
};
const auth = { Authorization: "Bearer t0ken" };

describe("inventory-api", () => {
  let app: ReturnType<typeof createApp>;
  beforeEach(() => {
    app = createApp(new MemoryRepository(DEMO_ITEMS), config);
  });

  it("reports health and readiness", async () => {
    await request(app).get("/healthz").expect(200, { status: "ok" });
    await request(app).get("/readyz").expect(200, { status: "ready" });
  });

  it("lists items", async () => {
    const res = await request(app).get("/api/items").expect(200);
    expect(res.body).toHaveLength(DEMO_ITEMS.length);
  });

  it("returns low-stock items at or below the threshold", async () => {
    const res = await request(app).get("/api/items/low-stock").expect(200);
    expect(res.body.items.map((i: { sku: string }) => i.sku).sort()).toEqual(["DRILL-6", "NUT-M8"]);
  });

  it("requires the admin token for writes", async () => {
    await request(app).post("/api/items/BOLT-M8/adjust").send({ delta: -1, reason: "x" }).expect(401);
  });

  it("adjusts stock and records history", async () => {
    await request(app).post("/api/items/BOLT-M8/adjust").set(auth).send({ delta: -20, reason: "picked" }).expect(200);
    const res = await request(app).get("/api/items/BOLT-M8").expect(200);
    expect(res.body.quantity).toBe(400);
    expect(res.body.history).toHaveLength(1);
  });

  it("refuses to go below zero", async () => {
    await request(app).post("/api/items/DRILL-6/adjust").set(auth).send({ delta: -5, reason: "oops" }).expect(422);
  });

  it("creates items and rejects duplicates", async () => {
    const body = { sku: "TAPE-50", name: "Duct tape 50 m", quantity: 12, location: "C-07" };
    await request(app).post("/api/items").set(auth).send(body).expect(201);
    await request(app).post("/api/items").set(auth).send(body).expect(409);
  });
});
