# ── Build stage ──────────────────────────────────────────────────────────────
FROM python:3.11-slim AS builder

# System deps needed to compile pyqubo / openjij C++ extensions
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        cmake \
        git \
        libopenblas-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

COPY backend/requirements.txt requirements.txt
RUN pip install --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt

# ── Runtime stage ─────────────────────────────────────────────────────────────
FROM python:3.11-slim AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends \
        libopenblas0 \
    && rm -rf /var/lib/apt/lists/*

# Copy installed packages from builder
COPY --from=builder /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=builder /usr/local/bin /usr/local/bin

WORKDIR /app

# Copy backend source and data
COPY backend/ ./backend/

# Expose port (Railway sets $PORT automatically)
ENV PORT=8000
EXPOSE 8000

# Start FastAPI with uvicorn; Railway injects $PORT at runtime
CMD uvicorn backend.main:app --host 0.0.0.0 --port ${PORT}
