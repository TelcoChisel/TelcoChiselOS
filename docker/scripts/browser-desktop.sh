#!/usr/bin/env bash
# telcochisel-desktop: TELCOSEC_SESSION_MODE=desktop of telcochisel-browser-terminal.
# Runs a VNC desktop (Xvnc + openbox, Wireshark open) and the ttyd terminal
# behind Caddy on $TTYD_PORT (7681), the only port a DigitalOcean MicroVM
# exposes: /vnc is the desktop (websockify), everything else is ttyd.
# Xvnc listens on localhost only, without a VNC password: the MicroVM edge
# demands the team bearer, and the range site is the only client.
set -euo pipefail

export DISPLAY=":${TELCOSEC_DISPLAY:-1}"
VNC_PORT=$((5900 + ${TELCOSEC_DISPLAY:-1}))
GEOMETRY="${TELCOSEC_DESKTOP_GEOMETRY:-1280x800}"
export TTYD_PORT="${TTYD_PORT:-7681}"
export TTYD_INNER_PORT="${TTYD_INNER_PORT:-7682}"
export WEBSOCKIFY_PORT="${WEBSOCKIFY_PORT:-6080}"
LOG_DIR="${HOME}/.cache/telcosec"
mkdir -p "${LOG_DIR}"

pids=()
stop_all() { kill "${pids[@]}" 2>/dev/null || true; }
trap stop_all EXIT INT TERM

Xvnc "${DISPLAY}" -geometry "${GEOMETRY}" -depth 24 \
  -rfbport "${VNC_PORT}" -localhost=1 -SecurityTypes None \
  -AlwaysShared=1 -AcceptSetDesktopSize=1 -nolisten tcp \
  > "${LOG_DIR}/xvnc.log" 2>&1 &
pids+=($!)
for _ in $(seq 1 50); do
  xdpyinfo >/dev/null 2>&1 && break
  sleep 0.1
done

openbox-session > "${LOG_DIR}/openbox.log" 2>&1 &
pids+=($!)

websockify "127.0.0.1:${WEBSOCKIFY_PORT}" "127.0.0.1:${VNC_PORT}" \
  > "${LOG_DIR}/websockify.log" 2>&1 &
pids+=($!)

# Same terminal as ttyd mode, one port in.
ttyd --port "${TTYD_INNER_PORT}" --interface lo \
  --writable --ping-interval 30 \
  -t titleFixed="TelcoChisel" -t fontSize=14 -t enableTrzsz=true \
  /bin/bash -l &
pids+=($!)

caddy run --adapter caddyfile --config /etc/telcochisel/Caddyfile &
pids+=($!)

# One part gone = the session is broken: stop the rest so the box restarts clean.
wait -n "${pids[@]}"
