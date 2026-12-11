# TelcoChisel Browser Terminal

`telcochisel-base` plus a [ttyd](https://github.com/tsl0922/ttyd) web terminal on port **7681**.
It is the image behind TelcoSec Academy's "My TelcoChisel instance" (DigitalOcean MicroVMs).

```bash
docker run --rm -p 7681:7681 -e TELCOSEC_SESSION_MODE=ttyd telcochisel/telcochisel-browser-terminal
```

ttyd runs **without a password**: only expose it behind an authenticated proxy.
Set `TELCOSEC_SESSION_MODE` to anything other than `ttyd` for a plain shell.
