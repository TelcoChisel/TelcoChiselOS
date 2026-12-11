#!/usr/bin/env bash
# Entry point of telcochisel-browser-terminal.
#   TELCOSEC_SESSION_MODE=ttyd (default): serve a login shell on $TTYD_PORT (7681).
#   anything else: run a plain shell, like telcochisel-base.
set -euo pipefail

if [ "${TELCOSEC_SESSION_MODE:-ttyd}" != "ttyd" ]; then
  exec /bin/bash -l
fi

# -W: the terminal accepts input (ttyd 1.7+ is read-only without it).
# No credential: the academy proxy is the only way in (DO MicroVM URLs need a
# DigitalOcean bearer token), see docker/browser-terminal.Dockerfile.
exec ttyd \
  --port "${TTYD_PORT:-7681}" \
  --writable \
  --ping-interval 30 \
  -t titleFixed="TelcoChisel" \
  -t fontSize=14 \
  /bin/bash -l
