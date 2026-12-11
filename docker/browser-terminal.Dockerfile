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
# =============================================================================
ARG BASE_IMAGE=telcochisel-base
FROM ${BASE_IMAGE}

ARG VERSION=2026.4.0

LABEL org.opencontainers.image.title="TelcoSec TelcoChisel Browser Terminal" \
      org.opencontainers.image.description="TelcoSec TelcoChisel base toolchain with a ttyd web terminal on port 7681, for TelcoSec Academy lab instances" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.url="https://telcochisel.com" \
      org.opencontainers.image.documentation="https://telcochisel.com" \
      org.opencontainers.image.source="https://github.com/TelcoChisel/TelcoChiselOS" \
      org.opencontainers.image.vendor="TelcoSec" \
      org.opencontainers.image.licenses="GPL-3.0"

USER root
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ttyd curl ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && ttyd --version

COPY docker/scripts/browser-terminal-session.sh /usr/local/bin/telcochisel-session
RUN chmod 0755 /usr/local/bin/telcochisel-session

USER telcosec
WORKDIR /home/telcosec
ENV TELCOSEC_SESSION_MODE=ttyd \
    TTYD_PORT=7681

EXPOSE 7681

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD ["/usr/local/bin/container-healthcheck.sh"]

ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["/usr/local/bin/telcochisel-session"]
