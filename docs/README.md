# BMO docs

Start with **[PROJECT_BRIEF.md](PROJECT_BRIEF.md)**: one self-contained snapshot of the whole project
(architecture, hardware, pin map, server design, firmware state machine, roadmap). It's also the file to paste
into a Claude.ai conversation for full context.

## Setup

- [setup-guide/](setup-guide/README.md): getting a fresh machine ready: tools, server, Pico + VS Code, and the troubleshooting log of problems hit so far. Add to it whenever setup turns up something new.

## Design (`design/`)

These are the working notes, originally from an Obsidian vault. They cross-link with `[[wikilinks]]`, so
open `docs/` as an Obsidian vault to follow them, and keep the filenames as they are.

| Note | What's in it |
|---|---|
| [Custom BMO – Desk AI Bot](design/Custom%20BMO%20–%20Desk%20AI%20Bot.md) | Project hub: vision, philosophy, status |
| [Hardware](design/Hardware.md) | Components, power planning, pin map, per-module wiring + test steps |
| [Software](design/Software.md) | Server architecture, AI pipeline, WebSocket protocol, firmware state machine |
| [BMO – Full Build Roadmap](design/BMO%20–%20Full%20Build%20Roadmap.md) | Stage 1 wiring checklist, Stage 2 connectivity checkpoints, Stage 3 iteration |
| [BMO – Capability Topics](design/BMO%20–%20Capability%20Topics.md) | Post-Iteration-1 backlog, groups A–F |
| [Next Phase — Restructure, Ambient Capture, RAG Portal](design/Next%20Phase%20—%20Restructure,%20Ambient%20Capture,%20RAG%20Portal.md) | Queued designs: retroactive-VAD ambient capture, RAG portal |

## Wiring map (`hardware/site/`)

- [hardware/site/index.html](hardware/site/index.html): interactive breadboard map (Pico W pins, rails, per-step wire tables).
  Served tailnet-only at https://inbound-dabba.tail77aaec.ts.net/bmo by a localhost `python3 -m http.server 8787`
  user service (`bmo-site.service`) behind `tailscale serve --https=443 --set-path /bmo`. To update it after editing:
  `scp docs/hardware/site/index.html minipc:bmo-site/index.html` (no restart needed).

## Bring-up reports (`bringup/`)

Hardware results confirmed on the real board. Open these in a browser.

- [oled_bringup_final.html](bringup/oled_bringup_final.html): why the panel is SH1106, not SSD1306
- [sound_sensor_final.html](bringup/sound_sensor_final.html): DO pin dead, AO + threshold calibration

## History (`history/`)

The June 2026 specs and plans for the original Python-only server. They were **superseded** by the Go
orchestrator + Python brain split under `server/`. They're kept for design history, not as current
architecture.
