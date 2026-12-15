#!/usr/bin/env bash
# gsm-watch: the Frontier Watch console for the GSM Security Range's live lab
# network (Act 4 "Live watch"). Talks to the range's observer API over the
# box's WireGuard tunnel (interface telcolab, joined by the range site).
# Training only: telcosec.net. Every identity on the range is fictional and
# nothing on it transmits on radio.
set -euo pipefail

API="${GSM_WATCH_API:-http://10.8.0.1:8080}"
IFACE="${GSM_WATCH_IFACE:-telcolab}"
CAP_DIR="${HOME}/range/captures"

die() { echo "gsm-watch: $*" >&2; exit 1; }

usage() {
  cat <<'TXT'
gsm-watch: Frontier Watch console (GSM Security Range, SYNAPTICA PT, test PLMN 001-01)

  gsm-watch status                 is this box on the lab network?
  gsm-watch plan                   the approved cell plan (JSON)
  gsm-watch cells                  what the home BSC runs now
  gsm-watch hlr                    home subscribers (no keys)
  gsm-watch vlr                    who is attached now
  gsm-watch smsc                   recent SMS through the home SMSC
  gsm-watch log msc|bsc|hlr [TEXT] core logs, optionally only lines with TEXT

  gsm-watch me                     your handset: number, state, cell
  gsm-watch codes                  your Act 4 watch codes earned so far (each flag ends with one)
  gsm-watch phone on|off
  gsm-watch phone call NUMBER      gsm-watch phone hangup
  gsm-watch phone sms NUMBER TEXT...
  gsm-watch phone ussd CODE        e.g. '*#100#'
  gsm-watch phone log              what your handset logged

  gsm-watch tap [MINUTES]          copy the air interface (GSMTAP) into your tunnel (default 60)
  gsm-watch tap stop
  gsm-watch capture [SECONDS] [FILE]
                                   tap + record udp/4729 to a pcap (default 300 s,
                                   ~/range/captures/gsm-<time>.pcapng); open it in Wireshark
  gsm-watch raw GET|POST PATH      any observer path (see: gsm-watch raw GET /)
TXT
}

# Query strings: percent-encode a value (letters, digits, - _ . ~ stay).
enc() { jq -rn --arg v "$1" '$v|@uri'; }

call() {
  local method="$1" path="$2"
  curl -fsS --max-time 20 -X "${method}" "${API}${path}" 2>/dev/null \
    || die "the range did not answer (${method} ${path}). Run: gsm-watch status"
  echo
}

pretty() { if command -v jq >/dev/null && jq -e . >/dev/null 2>&1 <<<"$1"; then jq . <<<"$1"; else printf '%s\n' "$1"; fi; }

cmd="${1:-help}"; shift || true
case "${cmd}" in
  help|-h|--help) usage ;;
  status)
    if ip link show "${IFACE}" >/dev/null 2>&1; then
      echo "tunnel ${IFACE}: up ($(ip -4 -o addr show "${IFACE}" | awk '{print $4}'))"
    else
      echo "tunnel ${IFACE}: not up. Open your box from the range site's Act 4 page; it joins the lab network for you."
      exit 1
    fi
    if curl -fsS --max-time 5 "${API}/" >/dev/null 2>&1; then echo "observer: reachable at ${API}"; else echo "observer: not answering (the range may be down)"; exit 1; fi
    ;;
  plan) pretty "$(call GET /api/cellplan)" ;;
  cells) call GET /api/cells ;;
  hlr) pretty "$(call GET /api/hlr)" ;;
  vlr) call GET /api/vlr ;;
  smsc) pretty "$(call GET /api/smsc)" ;;
  log)
    unit="${1:-}"; [[ "${unit}" =~ ^(msc|bsc|hlr)$ ]] || die "log msc|bsc|hlr [TEXT]"
    if [[ $# -ge 2 ]]; then call GET "/api/log/${unit}?grep=$(enc "${*:2}")"; else call GET "/api/log/${unit}"; fi
    ;;
  me) pretty "$(call GET /api/me)" ;;
  codes) r="$(call GET /api/me)"; jq -r '(.watch_codes // {}) | if length == 0 then "no watch codes yet: do a mission step first" else to_entries[] | "\(.key)  \(.value)" end' <<<"$r" ;;
  phone)
    sub="${1:-}"; shift || true
    case "${sub}" in
      on|off|hangup) pretty "$(call POST "/api/me/phone/${sub}")" ;;
      call) [[ -n "${1:-}" ]] || die "phone call NUMBER"; call POST "/api/me/phone/call?to=$(enc "$1")" ;;
      sms) [[ $# -ge 2 ]] || die "phone sms NUMBER TEXT..."; call POST "/api/me/phone/sms?to=$(enc "$1")&text=$(enc "${*:2}")" ;;
      ussd) [[ -n "${1:-}" ]] || die "phone ussd CODE"; call POST "/api/me/phone/ussd?code=$(enc "$1")" ;;
      log) call GET /api/me/phone/log ;;
      *) die "phone on|off|call|hangup|sms|ussd|log" ;;
    esac
    ;;
  tap)
    if [[ "${1:-}" == stop ]]; then pretty "$(call POST "/api/me/tap?minutes=0")"
    else m="${1:-60}"; [[ "${m}" =~ ^[0-9]+$ ]] || die "tap [MINUTES]|stop"; pretty "$(call POST "/api/me/tap?minutes=${m}")"; fi
    ;;
  capture)
    secs="${1:-300}"; [[ "${secs}" =~ ^[0-9]+$ ]] || die "capture [SECONDS] [FILE]"
    mkdir -p "${CAP_DIR}"
    file="${2:-${CAP_DIR}/gsm-$(date -u +%Y%m%dT%H%M%SZ).pcapng}"
    ip link show "${IFACE}" >/dev/null 2>&1 || die "tunnel ${IFACE} is not up (gsm-watch status)"
    call POST "/api/me/tap?minutes=$(( secs / 60 + 1 ))" >/dev/null
    echo "recording GSMTAP on ${IFACE} for ${secs} s -> ${file}"
    tshark -q -i "${IFACE}" -f "udp port 4729" -a "duration:${secs}" -w "${file}"
    call POST "/api/me/tap?minutes=0" >/dev/null || true
    echo "saved ${file}. Read it: tshark -r ${file} -Y gsmtap   (or open it in the desktop's Wireshark)"
    ;;
  raw)
    m="${1:-GET}"; p="${2:-/}"; [[ "${m}" =~ ^(GET|POST)$ && "${p}" == /* ]] || die "raw GET|POST /PATH"
    call "${m}" "${p}"
    ;;
  *) usage; exit 2 ;;
esac
