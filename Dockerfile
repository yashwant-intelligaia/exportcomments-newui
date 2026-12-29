# ---- Dependencies ----
FROM node:22-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci

# ---- Build ----
FROM node:22-alpine AS build
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# NEXT_PUBLIC_* values are inlined into the client bundle at build time.
ARG NEXT_PUBLIC_BASE_URL=http://localhost:4000/
ARG NEXT_PUBLIC_KOA2_BASE_URL=http://localhost:8000/
ARG NEXT_PUBLIC_USE_DEV_ENV=false
ARG NEXT_PUBLIC_HOSTNAME=localhost
ENV NEXT_PUBLIC_BASE_URL=$NEXT_PUBLIC_BASE_URL \
    NEXT_PUBLIC_KOA2_BASE_URL=$NEXT_PUBLIC_KOA2_BASE_URL \
    NEXT_PUBLIC_USE_DEV_ENV=$NEXT_PUBLIC_USE_DEV_ENV \
    NEXT_PUBLIC_HOSTNAME=$NEXT_PUBLIC_HOSTNAME \
    NEXT_TELEMETRY_DISABLED=1
RUN npm run build

# ---- Runtime ----
FROM node:22-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    PORT=3000 \
    HOSTNAME=0.0.0.0
COPY --from=build --chown=node:node /app/.next/standalone ./
COPY --from=build --chown=node:node /app/.next/static ./.next/static
COPY --from=build --chown=node:node /app/public ./public
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://localhost:3000/api/health || exit 1
CMD ["node", "server.js"]
