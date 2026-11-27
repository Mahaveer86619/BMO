# BMO — Desk AI Robot

An Adventure Time–inspired desk companion. The design is a thin client and a heavy server: a Raspberry Pi
Pico W handles the face (OLED), ears (VC-02 wake chip + MAX9814 mic), voice (MAX98357 amp) and battery,
while a PC on the LAN runs all the AI (Whisper → NLP/Ollama → TTS).

Full context: [docs/PROJECT_BRIEF.md](docs/PROJECT_BRIEF.md). The docs index is [docs/README.md](docs/README.md).

## Layout

```
server/        everything server-side (Docker)
  orchestrator/  Go hub, the only thing the Pico talks to (port 4040)
  brain/         Python FastAPI: STT, NLP, tools, LLM, TTS, plus its own test suite
  db/ redis/ ollama/ storage/   service placeholders + MinIO's bind-mounted audio
firmware/      MicroPython for the Pico W (lib/ drivers, tests/ bring-up scripts)
hardware/      KiCad schematic/PCB + custom symbol library
docs/          brief, design notes, bring-up reports, superseded history
archive/       superseded experiments (Pico SDK C tests, openWakeWord)
```

## Quick start

```bash
mise install          # mpremote, uv, go (see mise.toml)
make up               # build + start the single-image server (first boot takes several minutes)
curl localhost:4040/api/v1/health
make help             # server + pico-* targets
```

Machine setup, including Windows, is covered in [docs/setup-guide/](docs/setup-guide/README.md). The firmware
workflow is in [firmware/README.md](firmware/README.md).
