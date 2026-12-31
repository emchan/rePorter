# Directive-10 container for fuzz4all (upstream recommends DockerHub artifact image stevenxia/fuzz4all; this is the inspectable equivalent).
# Build context: github/fuzz4all/ . Heavy (torch/transformers/qiskit) - build once, cache it.
FROM python:3.10.15-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends git build-essential curl && rm -rf /var/lib/apt/lists/*
WORKDIR /opt/fuzz4all
COPY requirements.txt setup.py ./
COPY Fuzz4All ./Fuzz4All
RUN pip install -r requirements.txt && pip install -e . || true
ENV PYTHONPATH=/src:/opt/fuzz4all
WORKDIR /src
