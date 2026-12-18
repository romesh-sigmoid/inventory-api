import express, { NextFunction, Request, Response } from "express";
import fs from "fs";
import path from "path";
import { Config } from "./config";
import { InventoryRepository } from "./db/types";
import { logger } from "./logger";
import { healthRouter } from "./routes/health";
import { itemsRouter } from "./routes/items";

export function createApp(repo: InventoryRepository, config: Config) {
  const app = express();
  app.disable("x-powered-by");
  app.use(express.json({ limit: "100kb" }));

  app.use(healthRouter(repo));
  app.use("/api", itemsRouter(repo, config));
  // public/ sits next to src/ in dev and next to dist/ after a build
  const publicDir = [path.join(__dirname, "..", "public"), path.join(__dirname, "..", "..", "public")].find((d) =>
    fs.existsSync(d),
  );
  if (publicDir) app.use(express.static(publicDir));

  app.use((err: Error, _req: Request, res: Response, _next: NextFunction) => {
    logger.error({ err }, "unhandled error");
    res.status(500).json({ error: "internal error" });
  });
  return app;
}
