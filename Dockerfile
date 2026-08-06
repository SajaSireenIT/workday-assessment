# --- Stage 1: Build Stage ---
    FROM node:20-alpine AS builder
    WORKDIR /app
    
    COPY package*.json ./
    RUN npm ci
    
    COPY . .
    RUN npm run build || true
    
    # --- Stage 2: Runtime Stage ---
    FROM node:20-alpine AS runner
    WORKDIR /app
    
    ENV NODE_ENV=production
    ENV PORT=8080
    
    RUN addgroup -g 1001 -S nodejs && \
        adduser -S nodejs -u 1001
    
    COPY package*.json ./
    RUN npm ci --only=production
    
    COPY --from=builder /app ./
    
    USER nodejs
    
    EXPOSE 8080
    
    CMD ["npm", "start"]