#!/usr/bin/env bash
# telcosec-range — put a lab's evidence files into ~/range on a TelcoChisel
# browser-terminal instance (TelcoSec Academy, DigitalOcean MicroVMs).
#
# The Academy passes the file list when it creates the instance:
#   TELCOSEC_RANGE_BASE   https URL prefix of the evidence files
#   TELCOSEC_RANGE_FILES  entries separated by ';', each MISSION/NAME=KEY:
#                         the file KEY under BASE is saved as ~/range/MISSION/NAME
# The session entry point copies both into ~/.config/telcosec/range.env, so new
# shells and resumed instances see them too.
#
#   telcosec-range pull [MISSION...] [--force] [--quiet]   download (skips files already there)
#   telcosec-range list                                    missions and files, with what is downloaded
#   telcosec-range path MISSION                            print the mission's folder
set -euo pipefail

RANGE_DIR="${TELCOSEC_RANGE_DIR:-${HOME}/range}"
ENV_FILE="${HOME}/.config/telcosec/range.env"
NAME_RE='^[A-Za-z0-9._-]+$'
KEY_RE='^[A-Za-z0-9._-]+$'

if [ -z "${TELCOSEC_RANGE_FILES:-}" ] && [ -r "${ENV_FILE}" ]; then
  # shellcheck disable=SC1090
  . "${ENV_FILE}"
fi
BASE="${TELCOSEC_RANGE_BASE:-}"
FILES="${TELCOSEC_RANGE_FILES:-}"

die() { echo "telcosec-range: $*" >&2; exit 1; }

no_list() {
  cat >&2 <<'MSG'
telcosec-range: this instance has no evidence list.
Instances started before the range tools were added have none: use Reset on
your instance page to start a fresh one, or download the files from each
mission briefing on the range portal.
MSG
  exit 2
}

# Prints "mission<TAB>name<TAB>key" for every valid entry.
entries() {
  local IFS=';' entry mission name key
  for entry in ${FILES}; do
    [ -n "${entry}" ] || continue
    mission="${entry%%/*}"
    name="${entry#*/}"; name="${name%%=*}"
    key="${entry#*=}"
    if [[ "${entry}" != */*=* || ! "${mission}" =~ ${NAME_RE} || ! "${name}" =~ ${NAME_RE} || ! "${key}" =~ ${KEY_RE} ]]; then
      echo "telcosec-range: skipping malformed entry: ${entry}" >&2
      continue
    fi
    printf '%s\t%s\t%s\n' "${mission}" "${name}" "${key}"
  done
}

cmd_pull() {
  local force=0 quiet=0 want=() ok=0 skipped=0 failed=0
  for a in "$@"; do
    case "$a" in
      --force) force=1 ;;
      --quiet|-q) quiet=1 ;;
      -*) die "unknown option $a" ;;
      *) want+=("$a") ;;
    esac
  done
  [ -n "${FILES}" ] || no_list
  [[ "${BASE}" == https://* ]] || die "TELCOSEC_RANGE_BASE must be an https URL"
  BASE="${BASE%/}/"
  local mission name key dest tmp
  while IFS=$'\t' read -r mission name key; do
    if [ "${#want[@]}" -gt 0 ] && [[ ! " ${want[*]} " == *" ${mission} "* ]]; then continue; fi
    dest="${RANGE_DIR}/${mission}/${name}"
    if [ -s "${dest}" ] && [ "${force}" -eq 0 ]; then skipped=$((skipped + 1)); continue; fi
    mkdir -p "${RANGE_DIR}/${mission}"
    tmp="${dest}.part"
    if curl -fsSL --retry 3 --retry-delay 2 --max-time 120 -o "${tmp}" "${BASE}${key}"; then
      mv -f "${tmp}" "${dest}"
      ok=$((ok + 1))
      [ "${quiet}" -eq 1 ] || echo "  ${mission}/${name}"
    else
      rm -f "${tmp}"
      failed=$((failed + 1))
      echo "telcosec-range: could not download ${mission}/${name}" >&2
    fi
  done < <(entries)
  [ "${quiet}" -eq 1 ] || echo "Downloaded ${ok}, already there ${skipped}, failed ${failed}. Files are in ${RANGE_DIR}/"
  [ "${failed}" -eq 0 ]
}

cmd_list() {
  [ -n "${FILES}" ] || no_list
  local last="" mission name key mark
  while IFS=$'\t' read -r mission name key; do
    if [ "${mission}" != "${last}" ]; then echo "${mission}/"; last="${mission}"; fi
    if [ -s "${RANGE_DIR}/${mission}/${name}" ]; then mark="downloaded"; else mark="not downloaded"; fi
    printf '  %-40s %s\n' "${name}" "${mark}"
  done < <(entries)
}

case "${1:-list}" in
  pull) shift; cmd_pull "$@" ;;
  list) cmd_list ;;
  path) [ -n "${2:-}" ] && [[ "$2" =~ ${NAME_RE} ]] || die "usage: telcosec-range path MISSION"; echo "${RANGE_DIR}/$2" ;;
  -h|--help|help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//' ;;
  *) die "unknown command '$1' (try: telcosec-range help)" ;;
esac
