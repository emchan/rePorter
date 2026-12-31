# Directive-10 container for sec-bench harness (upstream has per-instance Dockerfile templates, no root harness image).
# Build context: github/sec-bench/
FROM python:3.12.7-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends git curl && rm -rf /var/lib/apt/lists/*
WORKDIR /opt/sec-bench
COPY requirements.txt pyproject.toml ./
# Install the SEC-bench smolagents fork as an EDITABLE local checkout at /opt/smolagents.
# Why: secb-run installs smolagents inside instance containers; the git path builds
# `git+URL#egg=smolagents[...]`, which pip>=26 rejects ("invalid-egg-fragment").
# An editable install makes cli.py resolve repo_root=/opt/smolagents (pyproject.toml + src/),
# so secb-run takes the upstream-supported install_local_smolagents path instead.
RUN git clone --depth 1 https://github.com/SEC-bench/smolagents.git /opt/smolagents \
 && grep -v '^smolagents @ git' requirements.txt > /tmp/req.txt \
 && pip install -r /tmp/req.txt \
 && pip install --no-cache-dir -e '/opt/smolagents[litellm,toolkit,mcp,secb]'
ENV PYTHONPATH=/src
WORKDIR /src
