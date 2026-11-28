FROM node:22-bookworm-slim AS build
WORKDIR /app
COPY package.json package-lock.json ./
# better-sqlite3 ships prebuilt binaries, so no install scripts or compilers are needed.
RUN npm ci --ignore-scripts
COPY tsconfig.json ./
COPY src ./src
RUN npm run build && npm prune --omit=dev

FROM node:22-bookworm-slim
WORKDIR /app
ENV NODE_ENV=production \
    PORT=3000 \
    DB_PATH=/data/quizduel.db
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
COPY data ./data
RUN mkdir -p /data && chown node:node /data
USER node
VOLUME /data
EXPOSE 3000
# The seed is idempotent, so questions and their English translations are (re)imported on every start.
CMD ["sh", "-c", "node dist/seed/seed.js data/quizfragen_de.json && if [ -f data/quizfragen_en.json ]; then node dist/seed/seed.js data/quizfragen_en.json --locale en; fi && exec node dist/index.js"]
