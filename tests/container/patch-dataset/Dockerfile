# Directive-10 container for patch-dataset (data-only repo: no code to install).
# Provides the toolchain to exercise per-case build.sh/test.sh/poc.sh (directive 6) against a mounted target checkout.
FROM debian:12.7-slim
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends git python3 python3-pip build-essential cmake autoconf automake libtool pkg-config curl zlib1g-dev ccache && rm -rf /var/lib/apt/lists/*
WORKDIR /src
