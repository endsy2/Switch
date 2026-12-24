# For development on this computer. Going online will need a separate production setup.
FROM node:22-slim

ENV NEXT_TELEMETRY_DISABLED=1

WORKDIR /srv/portal
RUN chown node:node /srv/portal
USER node

COPY --chown=node:node package.json package-lock.json ./
RUN npm ci --no-audit --no-fund

COPY --chown=node:node . .

CMD ["npx", "next", "dev", "-H", "0.0.0.0", "-p", "3010"]
