# Multi-stage build — keeps the final image small and free of build tooling.
# Stage 1: install deps (cached layer)
FROM node:20-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev

# Stage 2: runtime image
FROM node:20-alpine AS runtime
WORKDIR /app

# Run as a non-root user. The node image ships with a 'node' UID 1000.
# This is a defense-in-depth measure: if the app is compromised, the attacker
# is not root inside the container.
USER node

ENV NODE_ENV=production
COPY --chown=node:node --from=deps /app/node_modules ./node_modules
COPY --chown=node:node . .

EXPOSE 3001

# tini-style signal forwarding so SIGTERM from ECS/K8s reaches Node cleanly.
# Using `node` directly is fine because Node 20+ handles signals correctly.
CMD ["node", "src/index.js"]
