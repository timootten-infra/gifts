# Copy just the executables. Node's bundled npm still ships vulnerable
# versions of tar, glob, minimatch and postcss-selector-parser.
FROM node:26-alpine AS node-bin
FROM oven/bun:1.5.0-alpine@sha256:7e147893b5d516a55e86dddb9e2613c9ff255533f43d88ae870f5fc86e897645 AS installer

FROM alpine:3.25 AS builder
RUN apk upgrade --no-cache \
    && apk add --no-cache ca-certificates libatomic libstdc++ \
    && apk info --installed 'busybox>=1.38.0-r13' 'busybox-binsh>=1.38.0-r13' 'ssl_client>=1.38.0-r13' \
        'musl>=1.2.6-r9' 'musl-utils>=1.2.6-r9' 'zlib>=1.4-r0' \
    && apk list --installed alpine-release busybox busybox-binsh ssl_client musl musl-utils zlib
COPY --from=node-bin /usr/local/bin/node /usr/local/bin/node
COPY --from=installer /usr/local/bin/bun /usr/local/bin/bun

WORKDIR /app
COPY package.json package-lock.json ./
# Import the npm lock in memory. Keep package scripts and Astro on Node.
RUN node --version && bun install --frozen-lockfile --ignore-scripts

# Tailwind uses .gitignore to exclude dependencies from class detection.
COPY .gitignore astro.config.mjs tsconfig.json ./
COPY src ./src
COPY public ./public
COPY test ./test
RUN node --run test && node --run build

FROM nginx:1.31-alpine
RUN apk upgrade --no-cache \
    && apk info --installed 'busybox>=1.37.0-r35' 'busybox-binsh>=1.37.0-r35' 'ssl_client>=1.37.0-r35' \
        'musl>=1.2.6-r5' 'musl-utils>=1.2.6-r5' 'zlib>=1.4-r0' \
    && apk list --installed alpine-release nginx busybox busybox-binsh ssl_client musl musl-utils zlib
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html
RUN nginx -t

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD wget -q --spider http://127.0.0.1/ || exit 1
EXPOSE 80
