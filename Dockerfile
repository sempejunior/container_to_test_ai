FROM linuxserver/webtop:debian-xfce

ENV PUID=1000
ENV PGID=1000
ENV TZ=America/Sao_Paulo

# Install base dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    wget \
    git \
    build-essential \
    ca-certificates \
    openssl \
    gnupg \
    sudo \
    vim \
    htop \
    unzip \
    jq \
    xterm \
    xdg-utils \
    dbus-x11 \
    libsecret-1-0 \
    libsecret-1-dev \
    python3 \
    python3-pip \
    python3-venv \
    python3-dev \
    chromium \
    firefox-esr \
  && rm -rf /var/lib/apt/lists/* \
  && update-ca-certificates --fresh

# Set SSL cert path for curl/node
ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
ENV NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt

# Install Node.js 22.x (latest) manually for ARM64
RUN ARCH=$(dpkg --print-architecture) \
  && if [ "$ARCH" = "arm64" ]; then NODE_ARCH="arm64"; else NODE_ARCH="x64"; fi \
  && NODE_VERSION="22.13.1" \
  && curl -fsSL https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${NODE_ARCH}.tar.xz \
      | tar -xJ -C /usr/local --strip-components=1 \
  && npm install -g npm@latest

# Install VS Code manually for ARM64
RUN ARCH=$(dpkg --print-architecture) \
  && if [ "$ARCH" = "arm64" ]; then CODE_ARCH="arm64"; else CODE_ARCH="x64"; fi \
  && wget --no-check-certificate -O /tmp/code.deb "https://update.code.visualstudio.com/latest/linux-deb-${CODE_ARCH}/stable" \
  && apt-get update \
  && apt-get install -y /tmp/code.deb \
  && rm -f /tmp/code.deb \
  && rm -rf /var/lib/apt/lists/*

# Configure git to use HTTPS instead of SSH and handle SSL properly
RUN git config --system url."https://github.com/".insteadOf "ssh://git@github.com/" \
  && git config --system url."https://github.com/".insteadOf "git@github.com:" \
  && git config --system url."https://".insteadOf "ssh://git@" \
  && git config --system http.sslVerify false

# Install OpenClaw and Claude Code
RUN npm install -g \
    openclaw@latest \
    @anthropic-ai/claude-code \
  && echo "Verifying installations..." \
  && ls -la /usr/local/bin/ | grep -E 'openclaw|claude' || echo "Warning: binaries not found in /usr/local/bin" \
  && which openclaw && openclaw --version || echo "Warning: openclaw command not available" \
  && which claude && claude --version || echo "Warning: claude command not available"

# Create python symlink if needed
RUN if ! command -v python &>/dev/null; then \
      ln -s "$(which python3)" /usr/local/bin/python; \
    fi

# Configure Firefox policies for automation (OpenClaw browser access)
RUN mkdir -p /usr/lib/firefox-esr/distribution \
  && echo '{"policies":{"DisableAppUpdate":true,"DontCheckDefaultBrowser":true,"NoDefaultBookmarks":true,"DisableTelemetry":true,"DisableFirefoxStudies":true,"DisablePocket":true,"OverrideFirstRunPage":"","OverridePostUpdatePage":"","Preferences":{"browser.shell.checkDefaultBrowser":{"Value":false,"Status":"locked"},"datareporting.policy.dataSubmissionEnabled":{"Value":false,"Status":"locked"},"browser.newtabpage.activity-stream.showSponsored":{"Value":false,"Status":"locked"},"browser.newtabpage.activity-stream.showSponsoredTopSites":{"Value":false,"Status":"locked"}}}}' \
     > /usr/lib/firefox-esr/distribution/policies.json

# Setup OpenClaw Gateway service
RUN mkdir -p /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/dependencies.d \
  && echo "longrun" > /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/type \
  && touch /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/dependencies.d/init-services \
  && printf '#!/usr/bin/with-contenv bash\nexport PATH="/usr/local/bin:$PATH"\ncd /config\nexec s6-setuidgid abc /usr/local/bin/openclaw gateway run --bind lan --port 18789\n' \
     > /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/run \
  && chmod +x /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/run \
  && touch /etc/s6-overlay/s6-rc.d/user/contents.d/svc-openclaw-gw

# Copy and setup entrypoint script
COPY entrypoint-setup.sh /custom-cont-init.d/99-setup.sh
RUN chmod +x /custom-cont-init.d/99-setup.sh

EXPOSE 3000 18789
