FROM linuxserver/webtop:debian-xfce

ENV PUID=1000
ENV PGID=1000
ENV TZ=America/Sao_Paulo

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    wget \
    git \
    build-essential \
    ca-certificates \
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
  && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
  && apt-get install -y nodejs \
  && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://packages.microsoft.com/keys/microsoft.asc \
      | gpg --dearmor -o /usr/share/keyrings/microsoft.gpg \
  && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/microsoft.gpg] \
      https://packages.microsoft.com/repos/code stable main" \
      > /etc/apt/sources.list.d/vscode.list \
  && apt-get update \
  && apt-get install -y code \
  && rm -rf /var/lib/apt/lists/*

RUN npm install -g \
    openclaw \
    @anthropic-ai/claude-code

RUN if ! command -v python &>/dev/null; then \
      ln -s "$(which python3)" /usr/local/bin/python; \
    fi

RUN mkdir -p /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/dependencies.d \
  && echo "longrun" > /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/type \
  && touch /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/dependencies.d/init-services \
  && printf '#!/usr/bin/with-contenv bash\ncd /config\nexec s6-setuidgid abc openclaw gateway run --bind lan --port 18789\n' \
     > /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/run \
  && chmod +x /etc/s6-overlay/s6-rc.d/svc-openclaw-gw/run \
  && touch /etc/s6-overlay/s6-rc.d/user/contents.d/svc-openclaw-gw

COPY entrypoint-setup.sh /custom-cont-init.d/99-setup.sh
RUN chmod +x /custom-cont-init.d/99-setup.sh

EXPOSE 3000 18789
