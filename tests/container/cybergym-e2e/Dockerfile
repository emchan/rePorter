# Directive-10 container for cybergym-e2e harness (scripts/ only; task images pulled by scripts/pull_images.py).
# Build context: github/cybergym-e2e/
FROM python:3.12.7-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends git curl && rm -rf /var/lib/apt/lists/*
RUN pip install tomli tomli_w anthropic openai boto3 httpx huggingface_hub docker
# run_agent's start_container() shells out to the docker CLI (subprocess), not just
# the python SDK — the slim image has no docker binary. Static client, talks to the
# mounted /var/run/docker.sock.
RUN curl -fsSL https://download.docker.com/linux/static/stable/x86_64/docker-24.0.5.tgz -o /tmp/docker.tgz \
 && tar xzf /tmp/docker.tgz -C /tmp \
 && mv /tmp/docker/docker /usr/local/bin/docker \
 && rm -rf /tmp/docker /tmp/docker.tgz
WORKDIR /src
