# syntax=docker/dockerfile:1
# inventory-api: Express + TypeScript. One image serves the API (default CMD)
# and the migration job (command override: node dist/scripts/migrate.js).
# Node 22 LTS: Node 20 reached end of life in April 2026; package.json allows >=20.

ARG NODE_IMAGE=node:22-bookworm-slim

# --- production dependencies only ---
FROM ${NODE_IMAGE} AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

# --- compile TypeScript ---
FROM ${NODE_IMAGE} AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --ignore-scripts
COPY tsconfig.json tsconfig.build.json ./
COPY src ./src
COPY scripts ./scripts
RUN npm run build

# --- runtime ---
FROM ${NODE_IMAGE} AS runtime
ENV NODE_ENV=production \
    PORT=3000
WORKDIR /app
COPY --chown=node:node package.json ./
COPY --from=deps --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
# app.ts resolves public/ and migrate.ts resolves migrations/ relative to dist/
COPY --chown=node:node public ./public
COPY --chown=node:node migrations ./migrations
USER node
EXPOSE 3000
# Probes (/healthz, /readyz) are configured on Container Apps, not here.
CMD ["node", "dist/src/server.js"]
