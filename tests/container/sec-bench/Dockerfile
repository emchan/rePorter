# Directive-10 container for sec-bench harness (upstream has per-instance Dockerfile templates, no root harness image).
# Build context: github/sec-bench/
FROM python:3.12.7-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends git curl && rm -rf /var/lib/apt/lists/*
WORKDIR /opt/sec-bench
COPY requirements.txt pyproject.toml ./
RUN pip install -r requirements.txt
ENV PYTHONPATH=/src
WORKDIR /src
