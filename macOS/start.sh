#!/bin/bash
set -e

cd "$(dirname "$0")"

# Use Rancher Desktop context if available
if docker context inspect rancher-desktop >/dev/null 2>&1; then
  export DOCKER_CONTEXT=rancher-desktop
  echo "Using Rancher Desktop context"
fi

if [ ! -f .env ]; then
  echo "ERROR: .env file not found."
  echo "Copy .env.example to .env and fill in your API keys."
  exit 1
fi

mkdir -p data

docker compose down 2>/dev/null || true
docker compose build
docker compose up -d

echo ""
echo "Waiting for container to initialize..."
sleep 5

TOKEN=""
for _ in $(seq 1 12); do
  TOKEN=$(docker exec openclaw-desktop cat /config/.openclaw-gateway-token 2>/dev/null || true)
  if [ -n "$TOKEN" ]; then break; fi
  sleep 2
done

echo ""
echo "================================================================"
echo "  OpenClaw Desktop"
echo "================================================================"
echo ""
echo "  Desktop (browser):   http://localhost:3080"
echo "  Gateway:             http://localhost:18789"
echo ""
echo "  Tools: openclaw, claude, code, node, python, git"
echo ""
echo "----------------------------------------------------------------"
echo "  GATEWAY TOKEN:"
echo ""
if [ -n "$TOKEN" ]; then
echo "  $TOKEN"
else
echo "  (not ready yet, check: docker compose logs)"
fi
echo ""
echo "----------------------------------------------------------------"
echo "  Configure your host machine:"
echo ""
echo "  openclaw config set gateway.url ws://localhost:18789"
echo "  openclaw config set gateway.auth.token $TOKEN"
echo "----------------------------------------------------------------"
echo ""
echo "  Stop:     docker compose down"
echo "  Logs:     docker compose logs -f"
echo "  Restart:  ./start.sh"
echo "================================================================"
echo ""
echo "Tailing logs (Ctrl+C to detach, container keeps running):"
echo ""

docker compose logs -f
