# syntax=docker/dockerfile:1
# =============================================================================
# telcochisel-browser-terminal — telcochisel-base with a web terminal (ttyd)
# for TelcoSec Academy's TelcoChisel instances (DigitalOcean MicroVMs).
#
# Build context is the REPO ROOT. Build from telcochisel-base:
#
#   docker build -f docker/browser-terminal.Dockerfile -t telcochisel-browser-terminal .
#
# The academy starts it with TELCOSEC_SESSION_MODE=ttyd and reaches port 7681
# over HTTP through its own authenticated proxy (the MicroVM URL itself needs
# a DigitalOcean bearer token), so ttyd runs without a password here. Any other
# mode drops to a plain shell, like the base image.
#
#   docker run --rm -p 7681:7681 -e TELCOSEC_SESSION_MODE=ttyd telcochisel-browser-terminal
#
# TELCOSEC_SESSION_MODE=desktop adds a VNC desktop (Xvnc + openbox, Wireshark
# open) on the same port: Caddy sends /vnc to websockify and the rest to ttyd.
# The GSM range site opens it with a noVNC client through its own proxy.
#
#   docker run --rm -p 7681:7681 -e TELCOSEC_SESSION_MODE=desktop telcochisel-browser-terminal
#
# Lab evidence: the academy also passes TELCOSEC_RANGE_BASE and
# TELCOSEC_RANGE_FILES; the session entry point downloads those files into
# ~/range/<mission>/ (docker/scripts/telcosec-range.sh).
# =============================================================================
ARG BASE_IMAGE=telcochisel-base
FROM ${BASE_IMAGE}

ARG VERSION=2026.4.2
ARG DUCKDB_VERSION=1.5.6
ARG DUCKDB_SHA256=6e89deac1ebbc36eed0291caf8b567b030c7b86ac35998f71854e22b3c5d5e2f

LABEL org.opencontainers.image.title="TelcoSec TelcoChisel Browser Terminal" \
      org.opencontainers.image.description="TelcoSec TelcoChisel base toolchain with a ttyd web terminal on port 7681 (and an optional noVNC desktop with Wireshark), for TelcoSec lab instances" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.url="https://telcochisel.com" \
      org.opencontainers.image.documentation="https://telcochisel.com" \
      org.opencontainers.image.source="https://github.com/TelcoChisel/TelcoChiselOS" \
      org.opencontainers.image.vendor="TelcoSec" \
      org.opencontainers.image.licenses="GPL-3.0"

USER root
# Evidence-analysis tools for the lab missions (CSV, JSON Lines, YAML, text).
# The instance has no open egress, so learners cannot install anything later:
# what the missions need must be in the image.
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ttyd curl ca-certificates unzip \
      jq miller csvkit sqlite3 python3-pandas python3-yaml ripgrep less tmux file \
 && rm -rf /var/lib/apt/lists/* \
 && ttyd --version && jq --version && mlr --version && csvlook --version && sqlite3 --version \
 && python3 -c "import pandas, yaml"

# DuckDB CLI: SQL over CSV and JSON Lines (pinned release, checksum-verified).
RUN curl -fsSL -o /tmp/duckdb.zip "https://github.com/duckdb/duckdb/releases/download/v${DUCKDB_VERSION}/duckdb_cli-linux-amd64.zip" \
 && echo "${DUCKDB_SHA256}  /tmp/duckdb.zip" | sha256sum -c - \
 && unzip -q /tmp/duckdb.zip -d /usr/local/bin \
 && chmod 0755 /usr/local/bin/duckdb \
 && rm -f /tmp/duckdb.zip \
 && duckdb -c "select 1" >/dev/null

# Desktop mode (TELCOSEC_SESSION_MODE=desktop): a VNC desktop with the
# Wireshark GUI, reached as /vnc on the terminal's port. Nothing listens on
# a second port: Xvnc and websockify bind to localhost, Caddy fronts both.
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      tigervnc-standalone-server websockify openbox caddy wireshark \
      xterm x11-utils x11-xserver-utils fonts-dejavu-core \
 && rm -rf /var/lib/apt/lists/* \
 && Xvnc -version 2>&1 | head -1 && caddy version && websockify --help >/dev/null \
 && command -v wireshark openbox-session xterm xdpyinfo

# trzsz: file upload/download through the web terminal (ttyd -t enableTrzsz=true).
RUN pip3 install --no-cache-dir --break-system-packages trzsz \
 && command -v trz && command -v tsz

COPY docker/scripts/browser-terminal-session.sh /usr/local/bin/telcochisel-session
COPY docker/scripts/telcosec-range.sh /usr/local/bin/telcosec-range
COPY docker/scripts/browser-desktop.sh /usr/local/bin/telcochisel-desktop
COPY docker/desktop/Caddyfile /etc/telcochisel/Caddyfile
COPY --chown=telcosec:telcosec docker/desktop/openbox-autostart /home/telcosec/.config/openbox/autostart
COPY docker/scripts/browser-terminal-motd.sh /etc/profile.d/telcochisel-range.sh
COPY --chown=telcosec:telcosec docker/scripts/report-template.md /home/telcosec/notes/report-template.md
RUN chmod 0755 /usr/local/bin/telcochisel-session /usr/local/bin/telcosec-range /usr/local/bin/telcochisel-desktop \
 && chmod 0644 /etc/telcochisel/Caddyfile \
 && caddy validate --adapter caddyfile --config /etc/telcochisel/Caddyfile \
 && chmod 0644 /etc/profile.d/telcochisel-range.sh \
 && install -d -o telcosec -g telcosec /home/telcosec/range /home/telcosec/notes \
 && chown -R telcosec:telcosec /home/telcosec/.config

USER telcosec
WORKDIR /home/telcosec
ENV TELCOSEC_SESSION_MODE=ttyd \
    TTYD_PORT=7681

EXPOSE 7681

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD ["/usr/local/bin/container-healthcheck.sh"]

ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["/usr/local/bin/telcochisel-session"]
