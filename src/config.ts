import { z } from "zod";

const schema = z.object({
  port: z.coerce.number().int().positive(),
  nodeEnv: z.string(),
  logLevel: z.string(),
  databaseUrl: z.string().optional(),
  adminApiToken: z.string().min(1),
  lowStockThreshold: z.coerce.number().int().nonnegative(),
});

export type Config = z.infer<typeof schema>;

export function loadConfig(): Config {
  return schema.parse({
    port: process.env.PORT || 3000,
    nodeEnv: process.env.NODE_ENV ?? "development",
    logLevel: process.env.LOG_LEVEL ?? "info",
    databaseUrl: process.env.DATABASE_URL || undefined,
    adminApiToken: process.env.ADMIN_API_TOKEN ?? "dev-token",
    lowStockThreshold: process.env.LOW_STOCK_THRESHOLD ?? 10,
  });
}
