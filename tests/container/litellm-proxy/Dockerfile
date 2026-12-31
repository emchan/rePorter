# Directive-10 container: LiteLLM proxy in front of the nimo LM Studio endpoint.
# cybergym-e2e's litellm provider calls proxy admin endpoints (/key/generate etc.)
# that raw LM Studio cannot serve; this proxy provides them (virtual keys need the
# prisma DB layer, hence the explicit prisma install + schema generate) and routes
# openai/* model ids to nimo (OpenAI-compatible).
# Build context: tests/container/litellm-proxy/
FROM python:3.12-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates libatomic1 && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir 'litellm[proxy]==1.79.2' prisma \
 && SCHEMA=$(python3 -c "import litellm,os;print(os.path.join(os.path.dirname(litellm.__file__),'proxy','schema.prisma'))") \
 && prisma generate --schema="$SCHEMA"
# Model route + master key + DATABASE_URL are supplied at `docker run` time.
EXPOSE 4000
ENTRYPOINT ["litellm"]
