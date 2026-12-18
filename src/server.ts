import { createApp } from "./app";
import { loadConfig } from "./config";
import { createRepository } from "./db";
import { logger } from "./logger";

const config = loadConfig();
const repo = createRepository(config);
const app = createApp(repo, config);

const server = app.listen(config.port, () => {
  logger.info({ port: config.port, env: config.nodeEnv }, "inventory-api listening");
});

for (const signal of ["SIGTERM", "SIGINT"] as const) {
  process.on(signal, () => {
    logger.info({ signal }, "shutting down");
    server.close(() => repo.close().finally(() => process.exit(0)));
  });
}
