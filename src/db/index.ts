import { Config } from "../config";
import { logger } from "../logger";
import { DEMO_ITEMS, MemoryRepository } from "./memoryRepository";
import { PostgresRepository } from "./postgresRepository";
import { InventoryRepository } from "./types";

export function createRepository(config: Config): InventoryRepository {
  if (config.databaseUrl) {
    logger.info("using PostgreSQL repository");
    return new PostgresRepository(config.databaseUrl);
  }
  logger.warn("DATABASE_URL not set: using in-memory repository (data is lost on restart)");
  return new MemoryRepository(DEMO_ITEMS);
}
