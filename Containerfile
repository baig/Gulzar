FROM python:3.11-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    build-essential \
    curl \
    ca-certificates \
    libharfbuzz-bin \
    && rm -rf /var/lib/apt/lists/*

# Install Rust nightly (needed by kurbopy and orjson build from source)
RUN curl https://sh.rustup.rs -sSf | sh -s -- -y --default-toolchain nightly
ENV PATH="/root/.cargo/bin:${PATH}"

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
