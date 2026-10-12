# Dev setup

How to get a fresh machine ready to run the BMO server and talk to the Pico. This was first written for the
Windows 11 desktop (i5-8th gen, 16 GB RAM, no NVIDIA GPU). The same steps work on Linux; the differences are
noted inline.

## Prerequisites

| Tool | Why | Install |
|---|---|---|
| Docker Desktop (WSL2 backend) | The whole server runs in containers | docker.com; on Linux, plain Docker Engine |
| mise | Pins the repo's CLI tools | `winget install jdx.mise` |
| GNU make | Root `Makefile` targets | Bundled with Git for Windows' bash |

Then, from the repo root:

```bash
mise install    # go (orchestrator), uv, mpremote (firmware) — see mise.toml
```

The server's Python runs only inside Docker. There's no native venv, because torch and the TTS stack are
painful on native Windows Python.

## Server

```bash
make up                                 # builds the single image on first run, then starts it
make logs-server                        # watch Ollama + brain + Go come up
curl localhost:4040/api/v1/health       # postgres/redis/brain status + uptime
curl -X POST localhost:4040/api/v1/chat -H 'Content-Type: application/json' -d '{"text":"hi BMO"}'
```

- **The first build is slow and large.** It pulls torch (CPU), Piper and its voice, and the Ollama runtime. The
  first boot then downloads `llama3.2:1b` and the Whisper/TTS models into named Docker volumes. Later starts
  reuse those volumes.
- **Ports:** 4040 (Go hub, the only port the Pico uses), 5432, 6379, 9000/9001 (MinIO console at
  http://localhost:9001, `bmo` / `bmo_secret`). Stop other stacks that bind 5432/6379 first.
- **Single vs multi image:** `make up` runs one supervised container. `make up-multi` runs separate
  orchestrator/brain/Ollama containers and also exposes brain on :8000 for direct debugging. Don't run both.
- **Docker Desktop memory:** the WSL2 VM gets about half of host RAM by default (~7.7 GB here). That's enough
  for Whisper base + `llama3.2:1b` + Piper. Raise it in `%UserProfile%\.wslconfig` before trying XTTS or `3b`.
- `server/brain/docker-compose.yml` is the older brain-only stack, driven by `server/brain/.env` (gitignored,
  template at `.env.example`). It's still handy for iterating on brain alone. Don't run it alongside `make up`.

## Letting the Pico reach the server

1. Find the PC's LAN IP: `ipconfig` (Windows) or `hostname -I` (Linux). Put it in
   `firmware/wifi_secrets.py` as `SERVER_HOST` (copy from `wifi_secrets.example.py`).
2. Give the PC a DHCP reservation on the router so `SERVER_HOST` doesn't drift.

Then run `make pico-run FILE=tests/08_server_reachability_test.py` (Checkpoint A).

## Pico tooling

See [firmware/README.md](../firmware/README.md). In short: `mise install` provides `mpremote`. The Makefile
auto-detects the board's USB serial port, and you can override it with `PORT=COM5` (Windows) or
`PORT=/dev/ttyACM0` (Linux).
