# Directive-10 container for cybergym-e2e harness (scripts/ only; task images pulled by scripts/pull_images.py).
# Build context: github/cybergym-e2e/
FROM python:3.12.7-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends git curl && rm -rf /var/lib/apt/lists/*
RUN pip install tomli tomli_w anthropic openai boto3 httpx huggingface_hub docker
WORKDIR /src
