FROM node:20-alpine

WORKDIR /app

# Copy package files from root (server shares root package.json)
COPY package*.json ./

# Install only production dependencies
RUN npm ci --omit=dev

# Copy server code
COPY server/ ./server/

# Expose the backend port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:3000/ || exit 1

# Start the server
CMD ["node", "server/server.js"]
