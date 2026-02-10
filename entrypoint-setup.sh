#!/bin/bash

USER_HOME="/config"

mkdir -p \
  "$USER_HOME/.config/Code" \
  "$USER_HOME/.vscode/extensions" \
  "$USER_HOME/.XDG" \
  "$USER_HOME/.local/share" \
  "$USER_HOME/workspace" \
  "$USER_HOME/Desktop"

chown -R abc:abc \
  "$USER_HOME/.config" \
  "$USER_HOME/.vscode" \
  "$USER_HOME/.XDG" \
  "$USER_HOME/.local" \
  "$USER_HOME/workspace" \
  "$USER_HOME/Desktop"

XDG_RT="/tmp/runtime-abc"
mkdir -p "$XDG_RT"
chown abc:abc "$XDG_RT"
chmod 700 "$XDG_RT"

if [ -f "$USER_HOME/.env" ]; then
  set -a
  # shellcheck disable=SC1091
  source "$USER_HOME/.env"
  set +a

  if ! grep -q 'source.*\.env' "$USER_HOME/.bashrc" 2>/dev/null; then
    cat >> "$USER_HOME/.bashrc" <<'BASHEOF'

if [ -f "$HOME/.env" ]; then
  set -a
  source "$HOME/.env"
  set +a
fi
BASHEOF
  fi
fi

if ! grep -q 'alias code=' "$USER_HOME/.bashrc" 2>/dev/null; then
  cat >> "$USER_HOME/.bashrc" <<'BASHEOF'

export XDG_RUNTIME_DIR=/tmp/runtime-abc
alias code='code --no-sandbox --user-data-dir=$HOME/.config/Code'
cd ~/workspace 2>/dev/null
BASHEOF
fi

TOKEN_FILE="$USER_HOME/.openclaw-gateway-token"

if [ -z "${OPENCLAW_GATEWAY_TOKEN:-}" ]; then
  if [ -f "$TOKEN_FILE" ]; then
    OPENCLAW_GATEWAY_TOKEN="$(cat "$TOKEN_FILE")"
  else
    OPENCLAW_GATEWAY_TOKEN="$(openssl rand -hex 16)"
    echo "$OPENCLAW_GATEWAY_TOKEN" > "$TOKEN_FILE"
    chown abc:abc "$TOKEN_FILE"
    chmod 600 "$TOKEN_FILE"
  fi
fi

su -s /bin/bash abc -c "HOME=$USER_HOME openclaw config set gateway.mode local" 2>/dev/null || true
su -s /bin/bash abc -c "HOME=$USER_HOME openclaw config set gateway.bind lan" 2>/dev/null || true
su -s /bin/bash abc -c "HOME=$USER_HOME openclaw config set gateway.auth.mode token" 2>/dev/null || true
su -s /bin/bash abc -c "HOME=$USER_HOME openclaw config set gateway.auth.token $OPENCLAW_GATEWAY_TOKEN" 2>/dev/null || true
su -s /bin/bash abc -c "HOME=$USER_HOME openclaw config set gateway.controlUi.allowInsecureAuth true" 2>/dev/null || true
su -s /bin/bash abc -c "HOME=$USER_HOME openclaw config set gateway.controlUi.dangerouslyDisableDeviceAuth true" 2>/dev/null || true
su -s /bin/bash abc -c "HOME=$USER_HOME openclaw config set agents.defaults.model.primary openai/gpt-5" 2>/dev/null || true

echo ""
echo "=============================================="
echo "  OpenClaw Gateway Token: $OPENCLAW_GATEWAY_TOKEN"
echo "=============================================="
echo ""

if [ ! -f "$USER_HOME/.gitconfig" ]; then
  cat > "$USER_HOME/.gitconfig" <<'GITEOF'
[init]
  defaultBranch = main
[core]
  editor = code --no-sandbox --wait
GITEOF
fi

DESKTOP_DIR="$USER_HOME/Desktop"
rm -f "$DESKTOP_DIR/code-server.desktop"
rm -f "$DESKTOP_DIR/core" "$DESKTOP_DIR/core."*

cat > "$DESKTOP_DIR/vscode.desktop" <<'DESKEOF'
[Desktop Entry]
Name=VS Code
Exec=env XDG_RUNTIME_DIR=/tmp/runtime-abc code --no-sandbox --user-data-dir=/config/.config/Code /config/workspace
Icon=vscode
Type=Application
Categories=Development;
StartupNotify=true
DESKEOF
chmod +x "$DESKTOP_DIR/vscode.desktop"

cat > "$DESKTOP_DIR/chromium.desktop" <<'DESKEOF'
[Desktop Entry]
Name=Chromium
Exec=chromium --no-sandbox %u
Icon=chromium
Type=Application
Categories=Network;WebBrowser;
DESKEOF
chmod +x "$DESKTOP_DIR/chromium.desktop"

cat > "$DESKTOP_DIR/firefox.desktop" <<'DESKEOF'
[Desktop Entry]
Name=Firefox
Exec=firefox-esr --no-remote %u
Icon=firefox-esr
Type=Application
Categories=Network;WebBrowser;
DESKEOF
chmod +x "$DESKTOP_DIR/firefox.desktop"

cat > "$DESKTOP_DIR/terminal.desktop" <<'DESKEOF'
[Desktop Entry]
Name=Terminal
Exec=xfce4-terminal --working-directory=/config/workspace
Icon=utilities-terminal
Type=Application
Categories=System;TerminalEmulator;
DESKEOF
chmod +x "$DESKTOP_DIR/terminal.desktop"

chown -R abc:abc "$USER_HOME/.bashrc" "$USER_HOME/.gitconfig" "$DESKTOP_DIR"

echo "[setup] done."
