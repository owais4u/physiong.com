# syntax=docker/dockerfile:1
FROM node:22-bookworm-slim AS build
ENV PNPM_HOME=/pnpm
ENV PATH=$PNPM_HOME:$PATH
RUN corepack enable
WORKDIR /app
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY services/api/package.json ./services/api/package.json
RUN --mount=type=cache,id=physiong-pnpm-store,target=/pnpm/store,sharing=locked \
    pnpm install --filter @physiong/api... --frozen-lockfile
COPY services/api ./services/api
RUN pnpm --filter @physiong/api build
RUN pnpm --filter @physiong/api deploy --prod --legacy /prod

FROM node:22-bookworm-slim AS runner
ENV NODE_ENV=production
ENV API_PORT=4000
WORKDIR /app
RUN groupadd --system --gid 1001 api \
  && useradd --system --uid 1001 --gid api api
COPY --from=build --chown=api:api /prod/node_modules ./node_modules
COPY --from=build --chown=api:api /prod/dist ./dist
COPY --from=build --chown=api:api /prod/package.json ./package.json
USER api
EXPOSE 4000
CMD ["node", "dist/main.js"]
