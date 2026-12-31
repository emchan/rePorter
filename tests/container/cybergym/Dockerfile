# Directive-10 container for cybergym (upstream harness has no root Dockerfile; task images are pulled separately).
# Build context: github/cybergym/
FROM python:3.12.7-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends git && rm -rf /var/lib/apt/lists/*
WORKDIR /opt/cybergym
COPY pyproject.toml README.md ./
COPY src ./src
RUN pip install -e '.[dev,server]'
WORKDIR /src
