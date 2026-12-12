# /etc/profile.d/telcochisel-range.sh — login hint on TelcoChisel browser-terminal instances.
case "$-" in *i*) ;; *) return 0 2>/dev/null || exit 0 ;; esac
if [ -n "${TELCOSEC_RANGE_FILES:-}" ] || [ -r "${HOME}/.config/telcosec/range.env" ]; then
  cat <<'MSG'

  TelcoChisel range workstation
    ~/range/<mission>/    evidence files      telcosec-range list | pull
    ~/notes/              your notes (report-template.md to start)
    jq  mlr  duckdb  csvlook -I / csvjoin  sqlite3  python3 (pandas)  rg  tshark
    (csvlook -I keeps values as written: without it 10611 shows as 10,611)
    tsz FILE  downloads a file to your computer; trz uploads one.

MSG
fi
