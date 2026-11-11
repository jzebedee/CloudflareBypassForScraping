FROM ubuntu:rolling

# Copy the standalone uv binary for dependency resolution and installation.
COPY --from=ghcr.io/astral-sh/uv:0.12.10 /uv /uvx /usr/local/bin/

ENV DEBIAN_FRONTEND=noninteractive
ENV CLOAKBROWSER_AUTO_UPDATE=false
ENV PYTHONUNBUFFERED=1
ENV UV_NO_CACHE=1

USER root
RUN apt-get update && apt-get install -y \
    python3 \
    wget \
    curl \
    ca-certificates \
    xvfb \
    fonts-liberation \
    fonts-noto-color-emoji \
    libnss3 \
    libnspr4 \
    libatk1.0-0 \
    libatk-bridge2.0-0 \
    libcups2 \
    libdrm2 \
    libxkbcommon0 \
    libxcomposite1 \
    libxdamage1 \
    libxfixes3 \
    libxrandr2 \
    libgbm1 \
    libpango-1.0-0 \
    libcairo2 \
    libasound2t64 \
    libatspi2.0-0 \
    libx11-6 \
    libxcb1 \
    libxext6 \
    libgtk-3-0 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install locked runtime dependencies before copying the application source.
# The explicit system interpreter matches Ubuntu's /usr/bin/python3 layout and
# avoids creating a project environment in the image.
COPY pyproject.toml uv.lock ./
RUN uv export --locked --no-dev --no-emit-project --format requirements.txt \
        --output-file /tmp/runtime-requirements.txt \
    && uv pip install --system --break-system-packages --python /usr/bin/python3 \
        --requirement /tmp/runtime-requirements.txt \
    && rm /tmp/runtime-requirements.txt

COPY . .
RUN uv pip install --system --break-system-packages --python /usr/bin/python3 --no-deps .

RUN chmod +x /app/docker-entrypoint.sh \
    && chown -R ubuntu:ubuntu /app

USER ubuntu

# Download the patched stealth Chromium into the ubuntu user's cache
ARG CLOAKBROWSER_LICENSE_KEY
ENV CLOAKBROWSER_LICENSE_KEY=${CLOAKBROWSER_LICENSE_KEY}
RUN mkdir -p ~/.cloakbrowser/ && \
  echo "${CLOAKBROWSER_LICENSE_KEY}" > ~/.cloakbrowser/license.key && \
  python3 -c "import cloakbrowser; print(cloakbrowser.ensure_binary())"

# Browser must run headed for managed Turnstile; the entrypoint provides Xvfb
CMD ["/app/docker-entrypoint.sh"]
