# TelcoChisel Browser Terminal

`telcochisel-base` plus a [ttyd](https://github.com/tsl0922/ttyd) web terminal on port **7681**.
It is the image behind TelcoSec Academy's "My TelcoChisel instance" (DigitalOcean MicroVMs).

```bash
docker run --rm -p 7681:7681 -e TELCOSEC_SESSION_MODE=ttyd telcochisel/telcochisel-browser-terminal
```

ttyd runs **without a password**: only expose it behind an authenticated proxy.
Set `TELCOSEC_SESSION_MODE` to anything other than `ttyd` for a plain shell.

## Range workstation

- Evidence analysis: `jq`, `mlr` (Miller), `duckdb`, csvkit (`csvlook`, `csvjoin`, ...), `sqlite3`, `python3` with pandas and PyYAML, `rg`, plus `tshark` from the base image.
- `telcosec-range pull|list` downloads a lab's evidence into `~/range/<mission>/`. The file list comes from `TELCOSEC_RANGE_BASE` (https URL prefix) and `TELCOSEC_RANGE_FILES` (`MISSION/NAME=KEY` entries separated by `;`); the entry point fetches them at start.
- `~/notes/report-template.md` for mission write-ups.
- `tsz FILE` downloads a file to the browser and `trz` uploads one (trzsz over ttyd).
