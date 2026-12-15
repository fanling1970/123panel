# syntax=docker/dockerfile:1

############################
# Stage 1: Build frontend
############################
FROM node:20-alpine AS frontend-builder

WORKDIR /build

# Copy package files first for layer caching
COPY frontend/package.json frontend/package-lock.json ./frontend/
RUN cd frontend && npm ci

COPY frontend/ ./frontend/

# Build production frontend (vite outDir ../core/cmd/server/web resolves to /build/core/cmd/server/web)
RUN cd frontend && npm run build:pro && \
    mkdir -p /build/dist && \
    mv /build/core/cmd/server/web/* /build/dist/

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

# Copy Go source code
COPY core/ ./core/
COPY agent/ ./agent/

# Copy frontend dist to web dir for go:embed
COPY --from=frontend-builder /build/dist /build/core/cmd/server/web

# Build core binary
RUN cd /build/core && \
    CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH} go build \
    -trimpath \
    -ldflags '-s -w' \
    -o /build/1panel-core \
    cmd/server/main.go

# Create placeholder KVM binaries so go:embed in agent/utils/vm/helper passes
# (real binaries are built from QEMU upstream and not needed for this ARM64 panel)
RUN mkdir -p /build/agent/utils/vm/helper/bin && \
    touch /build/agent/utils/vm/helper/bin/1panel-kvm-amd64 \
          /build/agent/utils/vm/helper/bin/1panel-kvm-arm64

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
