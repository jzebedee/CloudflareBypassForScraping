# Use an image with a desktop environment
FROM ubuntu:22.04 AS base

# Set environment variables to avoid interactive prompts during build
ENV DEBIAN_FRONTEND=noninteractive

# Install necessary packages for Xvfb and pyvirtualdisplay
USER root
RUN apt-get update && \
    apt-get install -y \
      wget curl gnupg libgconf-2-4 ca-certificates xvfb dbus dbus-x11 build-essential \
      gconf-service libasound2 libatk1.0-0 libc6 libcairo2 libcurl4-gnutls-dev libcups2 libdbus-1-3 libexpat1 libfontconfig1 libgcc1 libgconf-2-4 libgdk-pixbuf2.0-0 libglib2.0-0 libgtk-3-0 libnspr4 libpango-1.0-0 libpangocairo-1.0-0 libstdc++6 libx11-6 libx11-xcb1 libxcb1 libxcomposite1 libxcursor1 libxdamage1 libxext6 libxfixes3 libxi6 libxrandr2 libxrender1 libxss1 libxtst6 ca-certificates fonts-liberation libappindicator1 libnss3 lsb-release xdg-utils fonts-arphic-ukai fonts-arphic-uming fonts-ipafont-mincho fonts-ipafont-gothic fonts-unfonts-core fonts-wqy-zenhei fonts-thai-tlwg fonts-kacst fonts-noto unzip \
      libgbm1 libvulkan1 fonts-ipafont-gothic fonts-wqy-zenhei fonts-thai-tlwg fonts-kacst fonts-freefont-ttf libxss1 \
      --no-install-recommends \
    && rm -rf /var/lib/apt/lists/* /var/cache/apt/*

# Add Google Chrome repository and install Google Chrome

# RUN wget -q -O - https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor | tee /etc/apt/trusted.gpg.d/google.gpg >/dev/null && \
#     echo "deb [arch=amd64 signed-by=/etc/apt/trusted.gpg.d/google.gpg] http://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list && \
#     apt-get update && \
#     apt-get install -y google-chrome-stable
#     #apt-get install -y google-chrome-stable=${CHROME_VERSION}

#ARG CHROME_VERSION=138.0.7204.183-1
ARG CHROME_VERSION=132.0.6834.159-1
ARG CHROME_URL=https://github.com/NDViet/google-chrome-stable/releases/download/132.0.6834.159-1/google-chrome-stable_${CHROME_VERSION}_amd64.deb
RUN wget -q -O /tmp/chrome.deb \
  ${CHROME_URL} \
  && dpkg -i /tmp/chrome.deb \
  && apt-get install -f \
  && rm /tmp/chrome.deb

FROM base AS final

# Create non-root user with fixed UID/GID
RUN groupadd -g 1001 chromeuser \
    && useradd -u 1001 -g 1001 -m -s /bin/bash chromeuser

# Set up app directory and permissions
WORKDIR /app
RUN chown -R 1001:1001 /app

# Fix perms
RUN mkdir -p /tmp/.X11-unix && chmod 1777 /tmp/.X11-unix
RUN dbus-uuidgen > /etc/machine-id

# Switch to non-root user (using numeric UID/GID)
USER 1001:1001

# Set environment variables
ENV PUPPETEER_SKIP_CHROMIUM_DOWNLOAD true
ENV DISPLAY :99

# Copy application files
COPY *.py *.sh *.toml *.lock ./

# Install uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

# Install Python dependencies
RUN uv sync --locked

# Copy and set up startup script
COPY --chmod=+x docker_startup.sh ./

# Set docker mode
ENV DOCKER_MODE=true

# Set the entrypoint directly to the startup script
ENTRYPOINT ["/app/docker_startup.sh"]

# Expose the port for the FastAPI server
EXPOSE 8000
