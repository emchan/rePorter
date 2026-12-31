# Directive-10 container for backportbench (upstream ships no root Dockerfile).
# Pinned base; deps installed at build time; source mounted read-only at run time.
FROM python:3.12.7-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /src
RUN apt-get update && apt-get install -y --no-install-recommends git && rm -rf /var/lib/apt/lists/*
COPY requirement.txt /tmp/req.txt
RUN pip install -r /tmp/req.txt
