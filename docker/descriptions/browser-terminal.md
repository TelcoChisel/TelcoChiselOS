# TelcoChisel Browser Terminal

`telcochisel-base` plus a [ttyd](https://github.com/tsl0922/ttyd) web terminal on port **7681**.
It is the image behind TelcoSec Academy's "My TelcoChisel instance" (DigitalOcean MicroVMs).

```bash
docker run --rm -p 7681:7681 -e TELCOSEC_SESSION_MODE=ttyd telcochisel/telcochisel-browser-terminal
```

ttyd runs **without a password**: only expose it behind an authenticated proxy.
Set `TELCOSEC_SESSION_MODE` to anything other than `ttyd` for a plain shell.

## Desktop mode

`TELCOSEC_SESSION_MODE=desktop` adds a VNC desktop on the same port: Caddy sends `/vnc` to
websockify (in front of Xvnc on localhost, no VNC password) and everything else to ttyd, so the
terminal's WebSocket stays at `/ws`. The desktop is openbox with an xterm and the Wireshark GUI
open. Connect with any noVNC client to `ws://HOST:7681/vnc`. Only expose it behind an
authenticated proxy, like the terminal. Idle with Wireshark open it uses about 400 MB.

```bash
docker run --rm -p 7681:7681 -e TELCOSEC_SESSION_MODE=desktop telcochisel/telcochisel-browser-terminal
```

## Range workstation

- Evidence analysis: `jq`, `mlr` (Miller), `duckdb`, csvkit (`csvlook`, `csvjoin`, ...), `sqlite3`, `python3` with pandas and PyYAML, `rg`, plus `tshark` from the base image.
- `telcosec-range pull|list` downloads a lab's evidence into `~/range/<mission>/`. The file list comes from `TELCOSEC_RANGE_BASE` (https URL prefix) and `TELCOSEC_RANGE_FILES` (`MISSION/NAME=KEY` entries separated by `;`); the entry point fetches them at start.
- `~/notes/report-template.md` for mission write-ups.
- `tsz FILE` downloads a file to the browser and `trz` uploads one (trzsz over ttyd).

## Lab network (from 2026.4.3)

The GSM Security Range site can join a box to the range's lab network: it writes
the learner's WireGuard profile and runs `wg-quick up telcolab` (kernel WireGuard,
or the bundled `wireguard-go` when the MicroVM kernel has none). `gsm-watch` is
then the learner's Frontier Watch console: the range's cells, HLR, VLR, SMSC and
core logs, their own virtual handset, and `gsm-watch capture` to record the air
interface (GSMTAP, udp/4729) for Wireshark. Nothing on the range transmits on
radio; every identity on it is fictional. Training only: telcosec.net.
