FROM python:3.11-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    build-essential \
    harfbuzz-utils \
    && rm -rf /var/lib/apt/lists/*

# Install just
RUN curl -sSf https://just.systems/install.sh | bash -s -- --to /usr/local/bin

WORKDIR /src

# Install Python dependencies first for layer caching
COPY requirements.txt .
RUN python3 -m venv venv && . venv/bin/activate && pip install --no-cache-dir -Ur requirements.txt

# Copy project sources
COPY . .

ENTRYPOINT ["just"]
CMD ["build"]
