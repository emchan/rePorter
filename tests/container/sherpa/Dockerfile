# Directive-10 container for sherpa (upstream: make setup venv; codex binary installed separately upstream).
# Build context: github/sherpa/
FROM python:3.12.7-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends git docker.io && rm -rf /var/lib/apt/lists/* || apt-get install -y git
COPY harness_generator/requirements.txt /tmp/sherpa-req.txt
RUN pip install -r /tmp/sherpa-req.txt
WORKDIR /src
