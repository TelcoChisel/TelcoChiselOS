#!/usr/bin/env bash
# Entry point of telcochisel-browser-terminal.
#   TELCOSEC_SESSION_MODE=ttyd (default): serve a login shell on $TTYD_PORT (7681).
#   TELCOSEC_SESSION_MODE=desktop: the same terminal plus a VNC desktop with
#     Wireshark, both on $TTYD_PORT behind Caddy (/vnc is the desktop).
#   anything else: run a plain shell, like telcochisel-base.
set -euo pipefail

# Keep the lab's evidence list (passed by the Academy at create time) for every
# later shell, then fetch the files in the background. A failed fetch is not
# fatal: `telcosec-range pull` retries from the terminal.
if [ -n "${TELCOSEC_RANGE_FILES:-}" ]; then
  mkdir -p "${HOME}/.config/telcosec" "${HOME}/.cache/telcosec"
  {
    printf 'TELCOSEC_RANGE_BASE=%q\n' "${TELCOSEC_RANGE_BASE:-}"
    printf 'TELCOSEC_RANGE_FILES=%q\n' "${TELCOSEC_RANGE_FILES}"
  } > "${HOME}/.config/telcosec/range.env"
  ( telcosec-range pull --quiet > "${HOME}/.cache/telcosec/range-pull.log" 2>&1 || true ) &
fi

if [ "${TELCOSEC_SESSION_MODE:-ttyd}" = "desktop" ]; then
  exec /usr/local/bin/telcochisel-desktop
fi

if [ "${TELCOSEC_SESSION_MODE:-ttyd}" != "ttyd" ]; then
  exec /bin/bash -l
fi

# -W: the terminal accepts input (ttyd 1.7+ is read-only without it).
# enableTrzsz: `trz` uploads files into the box and `tsz FILE` downloads them,
# through the same terminal connection (the box has no other way in or out).
# No credential: the academy proxy is the only way in (DO MicroVM URLs need a
# DigitalOcean bearer token), see docker/browser-terminal.Dockerfile.
exec ttyd \
  --port "${TTYD_PORT:-7681}" \
  --writable \
  --ping-interval 30 \
  -t titleFixed="TelcoChisel" \
  -t fontSize=14 \
  -t enableTrzsz=true \
  /bin/bash -l
