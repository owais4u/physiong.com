# syntax=docker/dockerfile:1.7
FROM node:22-bookworm-slim AS build
ENV PNPM_HOME=/pnpm PATH=/pnpm:$PATH
RUN corepack enable
WORKDIR /app
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY apps/web/package.json ./apps/web/package.json
COPY apps/hospital-portal/package.json ./apps/hospital-portal/package.json
COPY packages ./packages
COPY services/api/package.json ./services/api/package.json
RUN --mount=type=cache,id=physiong-pnpm-store,target=/pnpm/store,sharing=locked \
    pnpm install --filter @physiong/hospital-portal... --frozen-lockfile
COPY apps ./apps
COPY services ./services
ARG NEXT_PUBLIC_SITE_URL=http://localhost:3000
ARG NEXT_PUBLIC_DEMO_MODE=true
ARG NEXT_PUBLIC_PORTAL_DATA_MODE=demo
ENV NEXT_PUBLIC_SITE_URL=$NEXT_PUBLIC_SITE_URL \
    NEXT_PUBLIC_DEMO_MODE=$NEXT_PUBLIC_DEMO_MODE \
    NEXT_PUBLIC_PORTAL_DATA_MODE=$NEXT_PUBLIC_PORTAL_DATA_MODE
RUN pnpm --filter @physiong/hospital-portal build \
    && mkdir -p /out/apps/hospital-portal/.next \
    && cp -R apps/hospital-portal/.next/standalone/. /out/ \
    && cp -R apps/hospital-portal/.next/static /out/apps/hospital-portal/.next/static \
    && cp -R apps/web/public /out/apps/hospital-portal/public

FROM node:22-bookworm-slim AS runner
ENV NODE_ENV=production PORT=3000 HOSTNAME=0.0.0.0
WORKDIR /app
COPY --from=build --chown=node:node /out/ ./
USER node
EXPOSE 3000
CMD ["node", "apps/hospital-portal/server.js"]
