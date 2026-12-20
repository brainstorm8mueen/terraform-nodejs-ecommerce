FROM node:22-alpine

WORKDIR /app

COPY package.json package-lock.json ./

RUN npm ci --omit=dev --no-audit --no-fund

COPY --chown=node:node . .

ENV NODE_ENV=production
ENV PORT=3001

EXPOSE 3001

USER node

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 CMD node -e 'require("http").get("http://127.0.0.1:3001/health",r=>process.exit(r.statusCode===200?0:1)).on("error",()=>process.exit(1))'

CMD ["node", "server.js"]
