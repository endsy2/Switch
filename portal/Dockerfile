# The run command is in docker-compose.yml.

# Step 1: build the website.
FROM node:22-slim AS build
ENV NEXT_TELEMETRY_DISABLED=1
WORKDIR /srv/portal
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
RUN mkdir -p public && npm run build

# Step 2: keep only the finished website, without the source code or build tools.
FROM node:22-slim
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    HOSTNAME=0.0.0.0 \
    PORT=3010
WORKDIR /srv/portal
COPY --from=build --chown=node:node /srv/portal/.next/standalone ./
COPY --from=build --chown=node:node /srv/portal/.next/static ./.next/static
COPY --from=build --chown=node:node /srv/portal/public ./public
USER node
