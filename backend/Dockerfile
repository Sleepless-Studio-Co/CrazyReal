# syntax=docker/dockerfile:1

# ---------------------------------------------------------------------------
# Base: shared tooling (Node + ffmpeg for video processing)
# ---------------------------------------------------------------------------
FROM node:20-alpine AS base

RUN apk add --no-cache ffmpeg

WORKDIR /app

COPY package.json package-lock.json ./

# ---------------------------------------------------------------------------
# Development: hot reload, devDependencies, source bind-mounted by compose
# ---------------------------------------------------------------------------
FROM base AS development

ENV NODE_ENV=development

RUN npm ci

COPY . .

RUN npx prisma generate

EXPOSE 3000

CMD ["npm", "run", "start:dev"]

# ---------------------------------------------------------------------------
# Build: compile the NestJS application
# ---------------------------------------------------------------------------
FROM base AS build

RUN npm ci

COPY . .

RUN npx prisma generate \
 && npm run build

# ---------------------------------------------------------------------------
# Production: runtime only, no devDependencies, no hot reload, non-root
# ---------------------------------------------------------------------------
FROM base AS production

ENV NODE_ENV=production

# Install runtime dependencies only. Prisma CLI is a production dependency,
# so migrations can still be applied at startup.
RUN npm ci --omit=dev

# Reuse the Prisma client generated in the build stage (no extra download here).
COPY --from=build /app/node_modules/.prisma ./node_modules/.prisma
COPY --from=build /app/node_modules/@prisma/client ./node_modules/@prisma/client

# Compiled application, schema/migrations and startup entrypoint.
COPY --from=build /app/dist ./dist
COPY prisma ./prisma
COPY docker-entrypoint.sh ./docker-entrypoint.sh

RUN chmod +x docker-entrypoint.sh \
 && mkdir -p uploads \
 && chown -R node:node /app

USER node

EXPOSE 3000

ENTRYPOINT ["./docker-entrypoint.sh"]
CMD ["node", "dist/main"]
