# Build environment for Braver (Brave fork). Chromium's dependency installer
# supports Ubuntu/Debian only, so the build runs here and the binary runs on the
# host (Chromium links against its own Debian sysroot).
FROM docker.io/library/ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl file git gperf lsb-release locales lsof procps \
      python-is-python3 python3 python3-pip python3-venv sudo xz-utils \
    && locale-gen en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

ARG NODE_VERSION=24.22.3
ARG NODE_SHA256=4f2b175a6d53a5c617a80dba2676238a0688cef28c6da4eba35c7d844e66fcfb
RUN curl -fsSLo /tmp/node.tar.xz \
      https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz \
    && echo "${NODE_SHA256}  /tmp/node.tar.xz" | sha256sum -c - \
    && tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1 \
    && rm /tmp/node.tar.xz \
    && npm install -g pnpm@11.28.12

ENV LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
