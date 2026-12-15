# syntax=docker/dockerfile:1

############################
# Stage 1: Build frontend
############################
FROM node:20-alpine AS frontend-builder

WORKDIR /build

# Copy package files first for layer caching
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci

COPY frontend/ .

# Build production frontend
RUN npm run build:pro

############################
# Stage 2: Download Go modules
############################
FROM golang:1.23-alpine AS go-base

ARG TARGETARCH

ENV GOTOOLCHAIN=auto

WORKDIR /build

# Install build dependencies
RUN apk add --no-cache git ca-certificates tzdata

# Copy go.mod and go.sum for dependency download
COPY core/go.mod core/go.sum ./core/
COPY agent/go.mod agent/go.sum ./agent/
RUN cd /build/core && go mod download
RUN cd /build/agent && go mod download

############################
# Stage 3: Build Go binaries
############################
FROM go-base AS go-builder

WORKDIR /build

# Copy all source code
COPY . .

# Create assets dir with frontend dist so go:embed passes compilation
COPY --from=frontend-builder /build/dist /build/core/cmd/server/web/assets
COPY --from=frontend-builder /build/dist/index.html /build/core/cmd/server/web/index.html

# Build core binary
RUN cd /build/core && \
    CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH} go build \
    -trimpath \
    -ldflags '-s -w' \
    -o /build/1panel-core \
    cmd/server/main.go

# Build agent binary
RUN cd /build/agent && \
    CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH} go build \
    -trimpath \
    -ldflags '-s -w' \
    -o /build/1panel-agent \
    cmd/server/main.go

############################
# Stage 4: Final image
############################
FROM alpine:3.19

LABEL maintainer="123panel <support@123panel.io>"
LABEL description="123panel - Docker Management Panel for Home/NAS Users"

# Install runtime dependencies
RUN apk add --no-cache \
    ca-certificates \
    curl \
    tzdata \
    supervisor \
    bash \
    sqlite \
    && rm -rf /var/cache/apk/*

# Create directories
RUN mkdir -p /etc/1panel \
    /opt/1panel \
    /opt/1panel/conf \
    /opt/1panel/db \
    /opt/1panel/backup \
    /opt/1panel/logs \
    /opt/1panel/resources \
    /opt/1panel/data \
    /opt/1panel/runtime

# Copy frontend dist to web assets (embed)
COPY --from=frontend-builder /build/dist /build/core/cmd/server/web/assets

# Copy index.html to web dir (go:embed index.html requires it in web.go dir)
COPY --from=frontend-builder /build/dist/index.html /build/core/cmd/server/web/index.html

# Copy built artifacts
COPY --from=go-builder /build/core/cmd/server/web /opt/1panel/web
COPY --from=go-builder /build/1panel-core /usr/local/bin/1panel-core
COPY --from=go-builder /build/1panel-agent /usr/local/bin/1panel-agent

# Copy configuration (embeds into binary, but copy for reference/override)
COPY core/cmd/server/conf/app.yaml /opt/1panel/conf/app.yaml

# Set working directory
WORKDIR /opt/1panel

# Expose ports
EXPOSE 9999
EXPOSE 12726

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:9999/health || exit 1

# Run the server
CMD ["1panel-core", "server"]
