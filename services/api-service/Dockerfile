# =========================
# Stage 1 - Builder
# =========================
FROM python:3.9-slim-bullseye AS builder

# Working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    build-essential \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first (better caching)
COPY requirements.txt .

# Install Python dependencies globally
RUN pip install --no-cache-dir -r requirements.txt

# Copy application source code
COPY . .

# =========================
# Stage 2 - Production
# =========================
FROM python:3.9-slim-bullseye

# Working directory
WORKDIR /app

# Copy installed packages from builder
COPY --from=builder /usr/local /usr/local

# Copy application files
COPY --from=builder /app /app

# Create non-root user
RUN useradd -m appuser

# Switch to non-root user
USER appuser

# Expose FastAPI port
EXPOSE 8000

# Run FastAPI application
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]