# Use an image with a desktop environment
FROM kasmweb/desktop:1.16.0-rolling-daily AS base

# Set environment variables to avoid interactive prompts during build
ENV DEBIAN_FRONTEND=noninteractive

# Install necessary packages for Xvfb and pyvirtualdisplay
        # python3 \
        # python3-pip \
USER root
RUN apt-get update && \
    apt-get install -y \
        wget \
        gnupg \
        ca-certificates \
        libx11-xcb1 \
        libxcomposite1 \
        libxdamage1 \
        libxrandr2 \
        libxss1 \
        libxtst6 \
        libnss3 \
        libatk-bridge2.0-0 \
        libgtk-3-0 \
        x11-apps \
        fonts-liberation \
        libappindicator3-1 \
        libu2f-udev \
        libvulkan1 \
        libdrm2 \
        xdg-utils \
        xvfb \
        libasound2 \
        libcurl4 \
        libgbm1 \
        && rm -rf /var/lib/apt/lists/*

# Add Google Chrome repository and install Google Chrome
#ARG CHROME_VERSION=138.0.7204.183-1
ARG CHROME_VERSION=132.0.6834.83-1
# RUN wget -q -O - https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor | tee /etc/apt/trusted.gpg.d/google.gpg >/dev/null && \
#     echo "deb [arch=amd64 signed-by=/etc/apt/trusted.gpg.d/google.gpg] http://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list && \
#     apt-get update && \
#     apt-get install -y google-chrome-stable
#     #apt-get install -y google-chrome-stable=${CHROME_VERSION}
ARG CHROME_URL=https://mirror.cs.uchicago.edu/google-chrome/pool/main/g/google-chrome-stable/google-chrome-stable_${CHROME_VERSION}_amd64.deb
RUN wget -q -O /tmp/chrome.deb \
  ${CHROME_URL} \
  && dpkg -i /tmp/chrome.deb \
  && apt-get install -f \
  && rm /tmp/chrome.deb

# 
FROM base AS final
USER kasm-user

# Set up a working directory
WORKDIR /app

# Copy application files
COPY . .

# Install uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

# Install Python dependencies
RUN uv sync --locked

# Copy and set up startup script
COPY --chmod=+x docker_startup.sh /

# Set the entrypoint directly to the startup script
ENTRYPOINT ["/docker_startup.sh"]

# Expose the port for the FastAPI server
EXPOSE 8000
