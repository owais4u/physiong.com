# syntax=docker/dockerfile:1
FROM node:22-bookworm-slim AS builder
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
RUN corepack enable
WORKDIR /app
ARG PORTAL
COPY . .
RUN pnpm install --filter "@physiong/${PORTAL}..." --frozen-lockfile
ARG NEXT_PUBLIC_SITE_URL=http://localhost:3000
ARG NEXT_PUBLIC_DEMO_MODE=true
ARG NEXT_PUBLIC_PORTAL_DATA_MODE=demo
ENV NEXT_PUBLIC_SITE_URL=${NEXT_PUBLIC_SITE_URL}
ENV NEXT_PUBLIC_DEMO_MODE=${NEXT_PUBLIC_DEMO_MODE}
ENV NEXT_PUBLIC_PORTAL_DATA_MODE=${NEXT_PUBLIC_PORTAL_DATA_MODE}
RUN pnpm --filter "@physiong/${PORTAL}" build \
    && mkdir -p "/out/apps/${PORTAL}/.next" \
    && cp -R "apps/${PORTAL}/.next/standalone/." /out/ \
    && cp -R "apps/${PORTAL}/.next/static" "/out/apps/${PORTAL}/.next/static" \
    && cp -R apps/web/public "/out/apps/${PORTAL}/public"

FROM node:22-bookworm-slim AS runner
ARG PORTAL
ENV NODE_ENV=production PORT=3000 HOSTNAME=0.0.0.0 PORTAL=${PORTAL}
WORKDIR /app
COPY --from=builder --chown=node:node /out/ ./
USER node
EXPOSE 3000
CMD ["sh", "-c", "exec node apps/${PORTAL}/server.js"]
