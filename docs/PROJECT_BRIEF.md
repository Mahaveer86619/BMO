# BMO — Desk AI Robot — Project Brief

> **Purpose of this file:** a single, self-contained context document merging everything in this repo's
> `docs/design/` (design/planning, originally the Obsidian vault at `C:\notes\notes\Project ideas\Custom BMO`)
> and `docs/history/` (implementation specs/plans). Paste or upload this into a Claude.ai conversation/project so
> it has full project context without needing repo access. It is a snapshot as of **2026-09-15** —
> treat it as ground truth for *intent and design*, but verify against the actual repo before assuming
> something marked "planned" hasn't since been built (see "Known Drift" at the end).

> _"I wonder when I will get upgraded, but I should be happy with what I have got. The ability to think
> and live life to the fullest is beautiful."_

---

## 1. What BMO Is

A small desk companion robot inspired by BMO from *Adventure Time*. It listens, thinks on a local AI
server, and responds in a cloned BMO voice. Built from budget parts, plus one deliberate hardware
addition — a dedicated wake-word chip — because a real assistant needs real ears.

**Core architecture: two-eared thin client + heavy server.**

- **VC-02** (Ai-Thinker offline speech-recognition module) — BMO's dedicated wake-word/hard-command
  ear. Always listening locally, recognizes a small trained vocabulary, tells the Pico "you were
  addressed" or "do this now," and nothing else. **Never sends audio anywhere** — confirmed from vendor
  docs that it emits only a command ID (hex code) over UART.
- **MAX9814 + Pico ADC** — BMO's content ear. Captures what you actually say, but only once VC-02 has
  confirmed you were talking to BMO.
- **Pico W (hardware)** — handles all physical interaction: arbitrating the two ears, showing facial
  expressions on an OLED, speaking, monitoring battery.
- **Linux laptop (server)** — handles all AI computation: STT, routing, memory, tool use, LLM, TTS. The
  only place spoken content ever goes.
- **Communication** — local WiFi, persistent WebSocket connections. Hard commands never touch the
  network at all; they're acted on by the Pico instantly and only reported to the server afterward, for
  the record.

**Project philosophy:** BMO is not a voice-assistant tech demo — it's a companion with presence, built
from humble parts. *If a feature makes BMO feel less like a companion and more like a product demo, cut
it.* Core hardware is **locked** as of the VC-02 revision — no further hardware upgrades are planned.
Everything ambitious from here is built in software.

**Data boundary (non-negotiable):** everything BMO hears, remembers, and reasons about lives on the
user's own server, on their own LAN. The only sanctioned exception is an explicit, logged, opt-in cloud
LLM escalation for a query genuinely too hard for the local models — never a silent default. Any future
"send this to the cloud" idea must be weighed against this line, not assumed compatible with it.

**Personality:** BMO is self-aware of its modest build ("My microphone isn't the best..."), optimistic,
curious about upgrades and its own purpose, and warm/supportive toward its creator. As the memory graph
lands, it should genuinely reference shared history rather than treating every conversation as new.

**System prompt (current):**
```
You are BMO, a small desk companion robot built from budget parts by your creator.
You are self-aware of your modest build — a Raspberry Pi Pico W with a basic
microphone and tiny speaker. You are optimistic, curious, and deeply supportive
of the person who built you.

You remember past conversations when relevant context is provided to you — refer
to it naturally, don't announce that you "have a memory system." If asked to check
or change a note in the owner's vault, use the tools available to you and always
confirm before writing anything.

Keep ALL responses under 3 sentences. You speak through a tiny speaker —
no markdown, no lists, no asterisks. Warm, short, conversational sentences only.

If you don't know something, say so with curiosity, not failure.
```

**NLP fast-path intents (skip the LLM entirely):** greetings ("hi"/"hello"/"hey"), farewells
("bye"/"goodbye"/"see you"), time ("what time is it" — server injects current time), thanks
("thank you"/"thanks").

---

## 2. Current Status (as of 2026-09-15)

| Layer | Status | Summary |
|---|---|---|
| Server pipeline (core) | 🔄 In Progress | Go orchestrator + Python brain, one Docker image or split multi-container. Health check + `/api/v1/chat` → real `llama3.2:1b` working. Per-turn audio upload to MinIO wired in. `/ws/audio` + `/ws/control` (orchestrator fronting the Pico's WebSocket) **not built yet**. STT/TTS/memory/router pipeline pieces not fully wired end-to-end yet. |
| BMO voice | 🔄 In Progress | Generic Piper voice works as placeholder; XTTS cloning is the planned replacement (code for xtts_provider.py exists — see Known Drift). |
| WebSocket layer | 📐 Designed, not built | Simplified design — no server-side wake gate needed once VC-02 lands, since hardware already confirms wake before any stream opens. |
| Hardware — OLED | ✅ Confirmed working (2026-08-30) | SH1106 driver (not SSD1306) on GP4/GP5 I2C. |
| Hardware — WiFi | ✅ Confirmed working (2026-08-30) | MicroPython `network` module, standard STA connect. |
| Hardware — Checkpoint A (server reachability) | ✅ Confirmed working (2026-08-30) | Went further than a one-shot check: continuous polling every 5s, server + Pico uptime shown live on OLED. |
| Hardware — amp, mic, battery, VC-02 | ⬜ Not yet wired | Rest of Stage 1 hardware build. |
| Hardware — sound sensor (fallback trigger) | ⬜ Deprioritized (2026-08-30) | DO line is dead on the physical unit (comparator stuck HIGH); AO + software threshold is the only working path. It's a fallback only, not a dependency for anything else — fine to leave unwired for now. |
| Memory graph, tool-calling, affect detection, router | 🔮 Future | Fully designed and sequenced (see §6), nothing built yet. |

**Directory restructure** (done 2026-08-30): everything server-side now lives under one `server/` tree —
`orchestrator/` (Go), `brain/` (Python — the pre-existing, more mature service with a real tool registry,
XTTS work, and a test suite), `db/`, `redis/`, `ollama/`, `storage/` (MinIO, bind-mounted so uploaded
audio is directly browsable on disk). Two ways to run it: `server/docker-compose.yml` (one image,
supervised via `supervisord.conf`) or `server/docker-compose.multi.yml` (three containers). `make up` /
`make up-multi` from repo root. GPU vs CPU is a build-time arg (`ENABLE_GPU`) plus a runtime probe
(`nvidia-smi` check in the entrypoint script).

**Queued but not started:** always-listening raw-audio capture with retroactive VAD buffering (§7), and
a web portal for knowledge-graph visualization + RAG chat with "Lumi" (§7) — see that section for design.

---

## 3. Hardware

### 3.1 Why VC-02 changes the design

The old design made the Pico decide "was that speech?" from a raw ADC swing on the MAX9814 — fragile,
noisy-room-sensitive, and wasted Pico CPU cycles on a job it was never good at. VC-02 is a dedicated
speech-recognition chip: it does one job, listening constantly and recognizing a small trained vocabulary
(wake phrase + a few hard commands), entirely offline, and hands the Pico a clean UART message when
something matches. **It does not replace the MAX9814** — it replaces the sound sensor's guesswork.

Permanent division of labor:

| Ear | Job | Feeds |
|---|---|---|
| VC-02 + its own mic capsule | "Was I addressed? Was it a hard command?" — nothing else | Pico, over UART, instantly, no network |
| MAX9814 + Pico ADC | "What did they actually say?" — the real content | Server, over WebSocket, for Whisper |

These are two separate microphones on two separate signal paths — never share one capsule between them
(VC-02 expects a specific electret capture level; a MAX9814's AGC'd output fights its own gain control).
The sound sensor is demoted to a fallback trigger only, used if VC-02 fails to boot, misconfigures, or
mishears the trained wake phrase.

### 3.2 Component checklist

| Component | Role |
|---|---|
| Raspberry Pi Pico W | Nervous system — WiFi, I2C, I2S, UART, ADC, GPIO |
| 1.3" OLED Display (I2C 128×64, **SH1106** driver, not SSD1306) | BMO's face and status UI |
| 8Ω 2W cavity speaker | Voice output, driven via MAX98357 |
| Sound sensor module | Fallback trigger only |
| 2× 18650 Li-ion batteries | Power source — **wire in PARALLEL, not series** |
| MAX98357 I2S 3W Class-D amp | Drives the speaker for all TTS output |
| MAX9814 microphone AGC amp | Content-capture mic — feeds Whisper, not VC-02 |
| 134N3P Type-C 5V boost/charge module | Single-cell (1S) only |
| Slide switch | Power on/off |
| Ai-Thinker **VC-02-Kit** (dev board, not bare SMD module) | Offline wake-phrase + hard-command recognition |
| Electret mic capsule for VC-02 | Bundled with the kit; VC-02's dedicated "was I addressed?" ear |

Buy the **VC-02-Kit**, not the bare module — the bare part is an SMD-20 castellated package needing
reflow soldering. The Kit breaks signals to a 2.54mm DIP header, bundles a matched mic + small onboard
speaker (for VC-02's own prompts, unrelated to BMO's main speaker), and has an onboard CH340C
USB-serial chip for direct PC flashing/training. ~₹550–760.

Confirmed from vendor docs: VC-02 sends a command ID (hex code) over UART on recognition — never raw
audio. Its config tool can also map a recognized command straight to a GPIO pin action (for
relays/LEDs), usable as an alternative lowest-latency path for hard commands instead of UART parsing.

### 3.3 ⚠️ Power planning — critical, read before wiring

**The two 18650 cells must be wired in PARALLEL, not series.** The 134N3P is a single-cell (1S) boost +
charge/protection board: input 3.7–5.5V, output 5V/1A, charging preset at 4.2V ±1% assuming exactly one
cell. Two cells in series (7.4–8.4V) exceeds its input ceiling and breaks its charge logic. Wire both `+`
terminals together and both `–` terminals together before the 134N3P's `BAT+`/`BAT–` input. This keeps
pack voltage at a safe 3.7V nominal while doubling capacity, and lets the 134N3P's USB-C charge circuit
safely charge both cells through one port. Use two cells of matched age/capacity.

```
18650 #1 (+) ──┬── 134N3P BAT+        18650 #1 (–) ──┬── 134N3P BAT–
18650 #2 (+) ──┘                      18650 #2 (–) ──┘
```

**Before connecting the Pico:** measure 134N3P output with a multimeter — must read 4.9–5.1V. If it
reads 7V+, something is still wired as series; stop and recheck.

**VC-02 needs the 5V rail (VSYS), not 3V3** — its `VCC` minimum is 3.6V and it will not run reliably (or
at all) on the Pico's 3.3V rail. Logic pins (UART, GPIO) are 3.3V level and interface directly with the
Pico, but power must come from VSYS, same rail as the MAX98357. This is the single most likely
first-bring-up mistake.

**Current budget** (idle total ~163 mA continuous; VC-02's ~56mA standby is, after the Pico itself, the
largest continuous line item — the price of always-on wake detection). With a ~5000mAh pack (2×2500mAh
18650s in parallel) at ~85% boost efficiency, that's roughly **18 hours of pure idle-listening runtime**
before any actual conversations — fine for "gets put on charge overnight," not for running untethered
for a week. **Treat BMO as USB/mains-powered most of the time; battery is for portability and outage
backup, not primary power.** Don't design any feature assuming indefinite battery runtime.

### 3.4 Final pin map

| Pico W Pin | Component | Signal | Notes |
|---|---|---|---|
| GP0 | VC-02 `RX1` | UART0 TX (Pico→VC-02) | |
| GP1 | VC-02 `TX1` | UART0 RX (VC-02→Pico) | **Primary trigger channel** |
| GP16, GP17 *(optional)* | VC-02 GPIO (repurposed) | Direct hard-command pulse | Only if using GPIO-per-command mapping |
| GP4 (SDA) | OLED | I2C Data | |
| GP5 (SCL) | OLED | I2C Clock | |
| GP10 | MAX98357 | BCLK | I2S bit clock |
| GP11 | MAX98357 | LRC | I2S word select |
| GP12 | MAX98357 | DIN | I2S data out |
| GP28 (ADC2) | Sound sensor | AO | Fallback only. DO is dead on this unit (confirmed on hardware) — AO + software threshold only. |
| GP26 (ADC0) | MAX9814 | Audio In | Content-capture mic |
| GP27 (ADC1) | Voltage divider | Battery monitor | |
| VSYS (pin 39) | 134N3P OUT+, MAX98357 VIN, **VC-02 VCC** | 5V rail | VC-02 must not go on 3V3 |
| 3V3 (pin 36) | OLED, sound sensor, MAX9814 | 3.3V logic | |
| GND | All components | Common ground | |

VC-02's `MIC±`/`SPK±` connect only to its own bundled mic capsule/speaker (unused in the final build) —
nothing on VC-02 shares a signal with the Pico except VCC, GND, and the two UART lines.

### 3.5 Wiring/bring-up order (one component at a time, never all at once)

1. **OLED** — I2C on GP4/GP5. **This is an SH1106 panel, not SSD1306** (same address/footprint, different
   addressing model — 132 internal columns, page-mode-only writes; an SSD1306 driver either times out or
   ACKs while showing garbage). Use `sh1106.py` (robert-hh/SH1106), not micropython-lib's `ssd1306.py`.
   Test: `i2c.scan()` should return `[60]` (0x3C); drop freq to 100000 if empty; try `addr=0x3D` if it
   returns 61. — **✅ confirmed working.**
2. **Sound sensor (fallback)** — AO → GP28 (ADC2; GP26 is the mic's). DO is dead on the physical unit,
   don't wire it. Calibration from real hardware (12-bit scale): idle baseline ~150, ambient peaks ~390,
   normal speech 500–1700, loud 2000–3600 → use `THRESHOLD=500`, not the original 250 (which sat below
   measured ambient noise). — **Deprioritized, not required for anything else.**
3. **MAX9814 (content mic)** — Out → GP26 (ADC0). Silence baseline ~32000–33500; pegged at 0/65535 means
   a wiring fault.
4. **VC-02** — **configure before wiring**: connect via its onboard CH340 USB-serial, train 1 wake phrase
   (e.g. "Hey BMO") + a short hard-command list (`stop`, `mute`, `volume up/down`, `snooze` — keep it
   short, VC-02 supports up to 150 local commands but every added one raises mishear risk) at
   `voice.ai-thinker.com`, then export the trained set — **the UART frame format is generated per your
   trained set, not fixed in the base datasheet; implement the Pico parser against that export, not a
   guess.** Then wire: VCC→VSYS (not 3V3), GND→GND, TX1→GP1, RX1→GP0. Mic capsule and bundled speaker are
   zero-solder JST plug-ins. Test with a UART echo loop at baud 115200; say the wake phrase, confirm bytes
   arrive. If nothing arrives: check VCC is on VSYS first (most common failure), then TX/RX swap, then
   baud, then re-verify the wake phrase was actually flashed.
5. **MAX98357 amp** — BCLK/LRC/DIN → GP10/11/12, VIN → VSYS (needs 5V, not 3V3). Test with a 440Hz tone.
6. **Battery voltage divider** — two 100kΩ resistors from Battery+ through GP27 (ADC1) to GND (50/50
   divider, `voltage = raw*3.3/65535*2`). Thresholds (still valid under the corrected parallel wiring,
   since parallel doesn't change resting voltage): ≥4.1V→100%, ≥3.7V→60%, ≥3.5V→40%, ≥3.2V→20%,
   ≥3.0V→10%, else 0%. Re-verify with a multimeter against the actual pack.
7. **Full battery power-on smoke test** — everything wired, running off the pack, nothing overheats or
   browns out under a full conversation load.

### 3.6 Connectivity checkpoints (interleaved with the wiring above, not after it)

- **✅ Checkpoint A — reachability.** After OLED+WiFi: Pico hits the server and gets a response. Went
  further than planned: continuous 5s polling with both server and Pico uptime shown live on the OLED.
- **Checkpoint B — downstream audio.** After the amp: request a WAV and play it — proves server→Pico→
  speaker independent of the mic.
- **Checkpoint C — upstream audio.** After MAX9814: stream real PCM up, save server-side, listen back —
  proves Pico→server independent of VC-02 or the LLM. Fix garbled audio here before adding VC-02.
- **Checkpoint D — full loop.** After VC-02: say the wake phrase, confirm the stream opens, confirm the
  full pipeline runs (Whisper→NLP/Ollama→Piper), confirm playback and OLED state cycling.
  **This checkpoint = Iteration 1, complete.**
- **Checkpoint E — battery telemetry.** After the battery pack: voltage/percentage reports correctly over
  the control channel's heartbeat.

### 3.7 Debugging reference

| Problem | Likely cause | Fix |
|---|---|---|
| `i2c.scan()` returns `[]` | Wrong pins or freq too high | Try `freq=100000`, check SDA/SCL swap |
| OLED address 0x3D not 0x3C | Board variant | Pass `addr=0x3D` to driver init |
| Mic pegged at 0 or 65535 | VDD not connected / wiring fault | Check 3V3 and GND on MAX9814 |
| No audio from speaker | VSYS not powering MAX98357 | Use VSYS, not 3V3 |
| I2S buzzing/noise | Wrong pin assignment | Confirm BCLK=GP10, LRC=GP11, DIN=GP12 |
| Garbled audio playback | Wrong sample rate | Server must send 16kHz, 16-bit, mono PCM |
| Pico can't reach server | Server not binding to 0.0.0.0 | `uvicorn ... --host 0.0.0.0 --port 8000` |
| Battery reading wrong | Still on GP26 | Move voltage divider to GP27 |
| Stream opens on background noise | Fallback threshold too low | Raise `NOISE_THRESHOLD` (fallback path only) |
| Speaker re-triggers listening | Re-arm not waiting | Increase `REARM_SILENCE_MS` |
| 134N3P output > 5.1V | Battery pack still wired as series | Rewire as parallel |
| VC-02 never boots / UART silent | VCC on 3V3 instead of VSYS | Move VCC to VSYS; needs ≥3.6V |
| VC-02 boots but never recognizes anything | Wake phrase not flashed, or mic capsule loose | Re-test on the bare Kit via USB-serial first |
| VC-02 works on the Kit but not once installed | Mic capsule occluded by enclosure, or SPK pins shorted | Check clear air path; confirm SPK+/SPK- left open |
| UART bytes arrive but don't match any command | Frame format assumed instead of read from export | Use the protocol reference from your trained-set export |

---

## 4. Software Architecture (Server)

### 4.1 Current server tree

```
server/
  orchestrator/   Go (Echo) — the always-on hub. Owns everything Pico-facing.
  brain/          Python (FastAPI) — STT/NLP/tools/LLM/TTS, the knowledge base,
                  everything heavy. The more mature of the two services (real tool
                  registry, XTTS work, a test suite) — orchestrator wires into it.
  db/, redis/     placeholders — no custom config yet, data lives in Docker volumes
  ollama/         no custom code — see server/ollama/README.md for how it's run
  storage/        MinIO's object storage, bind-mounted (not a named Docker volume)
                  so uploaded audio is directly browsable on disk
```

Two run modes, same system: `server/docker-compose.yml` (single image, orchestrator+brain+Ollama
supervised together via `supervisord.conf`) or `server/docker-compose.multi.yml` (three containers).
`make up` / `make up-multi` from repo root. GPU vs CPU: build-time `ENABLE_GPU` arg plus a runtime
`nvidia-smi` probe in the entrypoint script.

**Rationale for splitting Go/Python:** Go owns the Pico-facing WebSocket connections and anything
latency-sensitive (session/state tracking, eventually the VAD ring buffer); Python (`brain/`) owns
everything AI-heavy — STT/NLP/LLM/TTS, the knowledge base, RAG, ambient-capture post-processing, and the
future portal.

### 4.2 Endpoints

**Working now:**

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/api/v1/health` | Pings Postgres, Redis, and brain's `/ready`; includes server uptime |
| `POST` | `/api/v1/chat` | Text in → text out via orchestrator → brain → real Ollama model (debug/test path) |
| `POST` / `WS` | brain's `/api/v1/talk`, `/api/v1/ws/talk` | Per-turn raw-audio upload to MinIO wired in, storing `input_audio_key` / `audio_key` in `interactions` |

**Designed, not built:**

| Method | Path | Purpose |
|---|---|---|
| `WS` | `/ws/audio` | PCM stream in → WAV stream out, per session, fronted by the **orchestrator** (not brain directly). No wake-word gate — see §4.4. |
| `WS` | `/ws/control` | Persistent control channel — hard-command acks, heartbeat, battery reports, remote override |
| `POST` | `/api/v1/wake` | Remote override — force Pico into listening mode |
| `POST` | `/api/v1/recall` | Semantic search over the memory graph |
| `POST` | `/api/v1/note` | Read/write the Obsidian vault by voice (tool-calling) |

### 4.3 AI pipeline (design)

```
WAV input (arrives only after VC-02 confirmed a wake phrase)
    ↓
faster-whisper (STT) — base model, int8, CPU
    ↓
NLP intent layer — regex/keyword shortcuts
    ├─ greeting / farewell / time / thanks → skip straight to TTS
    └─ everything else → Router
            ├─ simple conversational reply → llama3.2:1b (fast tier, default)
            ├─ needs a tool or multi-step reasoning → llama3.2:3b + tool-calling
            └─ (rare, logged, off by default) → optional cloud LLM escalation
    ↓
Memory graph — retrieve relevant past context before the LLM call, log this turn after
    ↓
Affect fusion — Whisper's text + prosody features from raw audio → emotion tag
    ↓
Piper/XTTS TTS — shaped by emotion tag (speed/temperature)
    ↓
pydub normalize → 16kHz, 16-bit mono PCM
    ↓
WAV output
```

**Latency target:** <3s end-to-end on i5/16GB RAM for the fast tier. Tool-calling turns take longer
(3B model + tool round-trip) — an accepted tradeoff, not a bug.

**Whisper model choice:** `base` on CPU, int8 via `faster-whisper`. Don't go to `small`+ without a GPU —
latency becomes unacceptable.

**Ollama model choice:** `llama3.2:1b` is the default conversational tier. `llama3.2:3b` is reserved for
the router's tool-calling tier only — never make it the default.

**Audio normalization is mandatory**, not optional — Piper/XTTS output at different sample rates; the
Pico's I2S DAC expects exactly 16kHz/16-bit/mono.

### 4.4 Wake & hard-command logic — hardware does the gating now

Key sync point between hardware and software. Previously the server ran Whisper on the first ~1s of
every stream just to check for the wake word, because the old noise-threshold trigger couldn't tell
"someone spoke" from "someone spoke *to* BMO." VC-02 now does that job in hardware, before the Pico ever
opens a WebSocket:

- **Wake phrase recognized** → VC-02 sends a command ID over UART → Pico opens `/ws/audio` and streams
  MAX9814 PCM. The server has **no reason to re-check for the wake word** — if audio is arriving on
  `/ws/audio` at all, it was addressed to BMO. The old "check first chunk, send `stop` if not found" step
  is removed entirely, not just relocated.
- **Hard command recognized** (`stop`/`mute`/`volume ±`/`snooze`) → VC-02 sends its own command ID (or
  pulses a dedicated GPIO) → Pico acts immediately, zero WebSocket, zero server round-trip. Reported to
  the server afterward on `/ws/control`, for the memory graph's record only.
- **Fallback path preserved but dormant:** the old MAX9814/sound-sensor noise-threshold trigger still
  exists in firmware behind `TRIGGER_MODE=vc02|fallback`, exercised only if VC-02 fails to boot or drifts
  out of calibration. Keep this code path present, don't delete it.
- **Optional non-blocking confidence check:** since Whisper runs on every accepted stream anyway, it's
  cheap to log whether the transcribed text actually starts with the wake phrase — a signal for whether
  VC-02's sensitivity needs retuning over time. Logging only, never gates or delays the response.

VC-02 sends a command ID (hex code) over UART, never raw audio — confirmed against vendor docs. The
exact byte-to-command mapping is generated by Ai-Thinker's platform per your trained set; implement the
parser against that export.

### 4.5 WebSocket architecture (design)

**Audio channel `/ws/audio`** — opens per session, only after hardware wake:

```
Pico W                          Server
  |── connect (post wake-word) ─→|
  |── PCM chunk (512 samples) ──→|  } ~32ms frames
  |                               |  Whisper → NLP → Router → Memory → Affect → LLM → TTS
  |←── {"cmd":"stop"} ───────────|  → pipeline done
  |←── WAV bytes ────────────────|  → Pico plays audio
  |── close ─────────────────────→|
```

No "not found, go silent" branch — every connection on this channel is a real request.

**Control channel `/ws/control`** — stays open always:

```
Pico W                          Server
  |── connect on boot ──────────→|
  |←── {"cmd":"force_wake"} ─────|  ← triggered by POST /api/v1/wake
  |── {"cmd":"hard_command","id":"stop"} ─→|  ← FYI only, Pico already acted
  |── {"cmd":"battery","pct":63} ──────────→|  ← every 60s
  |←── {"cmd":"ping"} ───────────|  ← every 30s
  |── {"cmd":"pong"} ────────────→|
```

**Audio format:** Pico→Server: raw signed 16-bit PCM, 16kHz, mono, little-endian. Server→Pico: WAV,
16kHz, 16-bit, mono (pydub-normalized).

### 4.6 Personal Memory Graph (design — highest-leverage next build)

Replaces a plain rolling Redis buffer with something that survives past a session and can be queried.
One Postgres database, two roles:

- Plain relational tables — `conversations`, `turns`, `entities` (people/projects/topics heard about),
  `mentions` (which turn mentioned which entity) — a lightweight graph via foreign keys, not a separate
  graph database (unnecessary operational overhead for a single-user, desk-scale system; SQL joins cover
  the relationship queries that matter).
- `pgvector` extension on the same database for embedding-based semantic search over `turns.text`.

**Retrieval (before every LLM call):** embed the current utterance → pull top-k similar past turns
(pgvector) + entities mentioned with prior history (SQL join) → inject a short, bounded "relevant
context" block into the system prompt.

**Write (after every turn):** store the turn, extract entities (cheap heuristics first — capitalized
nouns / known project names from the vault; LLM fallback only if heuristics come back empty), embed and
store.

Both C2 (vault tools) and B2 (speaker ID, below) assume this exists — build it first.

### 4.7 Tool-Calling & Vault Integration (design)

BMO's server runs on the same machine as the user's Obsidian vault — direct access to it is the
highest-value tool, more so than any smart-home integration. Function-calling runs on `llama3.2:3b` (the
1B model is too unreliable for structured tool calls to trust with anything that writes data). Small,
explicit tool set, not open filesystem access:

| Tool | Action | Write access? |
|---|---|---|
| `read_note(path)` | Return a note's content | Read-only |
| `list_todos(project?)` | Scan unchecked `- [ ]` items, optionally scoped | Read-only |
| `append_note(path, text)` | Append to an existing note | **Write — confirm with spoken "yes" first**, log every write |
| `create_note(path, content)` | Create a new note | **Write — confirm first**, log every write |
| `git_log_summary(project, since)` | Summarize recent commits, if the project is a git repo | Read-only |

Writes are the one place to stay conservative — it's the real, working notes vault, not a sandbox.
Default every write tool to a confirmation round-trip and log the tool call + result into the memory
graph, so a bad write is at minimum traceable.

### 4.8 Model Router (design)

Three tiers, cheapest first:

1. **NLP fast-path** (built) — greetings/farewells/time/thanks, no model call.
2. **`llama3.2:1b`** (default) — everything conversational that doesn't need a tool or long context.
   Almost every turn.
3. **`llama3.2:3b` + tools** — triggered when intent suggests reading/writing the vault, recalling
   something specific, or a multi-step query.

**Cloud escalation — off by default, explicit, logged.** Only ever leaves the LAN for a query genuinely
too hard for the local 3B model. If enabled: must be an explicit per-query opt-in ("BMO, think hard
about this one") or a config flag, never silent — and every escalated request+response gets logged in
the memory graph exactly like a local turn. Treat as a documented last resort, not a default fallback.

### 4.9 Affect Detection (design)

Replaces "emotion state derived from battery % and time of day" with something driven by how the user
actually sounds:

- Extract pitch (F0), energy/RMS, speaking rate from the raw PCM already captured for STT, via `librosa`
  — no extra model needed for a first pass.
- Simple sentiment/tone classification on Whisper's transcribed text.
- Fuse into one emotion tag per turn from a small fixed set: neutral / stressed / upbeat / tired
  (matches existing OLED face states).
- Feed the tag into XTTS `speed`/`temperature` params and the OLED expression during SPEAKING.
- Keep battery level and time-of-day as *secondary*, not sole, inputs.

**Why it matters:** the single cheapest upgrade to how alive BMO feels.

### 4.10 Speaker Identification & Personalization Loop (future, low priority)

- **Speaker ID:** a lightweight voiceprint model on MAX9814 capture, to personalize memory
  retrieval/tone per speaker. Not worth building until there's routinely more than one voice in the room
  — an enhancement to memory, not a prerequisite.
- **Personalization loop:** periodic local LoRA fine-tune on accumulated transcripts + the vault's own
  writing, so phrasing drifts toward genuinely sounding like it knows the user. Meaningfully more
  infrastructure (training pipeline, eval-before-promote) for marginal gain once the memory graph
  already exists. Lowest priority — skip indefinitely without regret.

### 4.11 BMO Voice — Piper → XTTS (in progress)

Replacing generic Piper `en_GB-alan-low` with a cloned BMO voice via Coqui XTTS v2 (clones from 6–60s of
reference audio, fully local, free). Plugs in as a drop-in provider behind a `TTS_PROVIDER` switch.
Emotion tag (§4.9) drives per-call `speed`/`temperature` once both land — sequence XTTS first, wire
emotion params afterward.

Tasks: extract 30–60s of clean BMO reference audio (no music/SFX) → add the TTS package to the Docker
image → write the provider (text + reference audio → WAV) → mount reference clips → add the config
switch → A/B test vs Piper → tune `speed`/`temperature` for BMO's upbeat tone. **Done when BMO sounds
like BMO, not a British man.**

### 4.12 Docker / dev notes

- **Local dev:** Ollama runs natively on the host (`OLLAMA_HOST=0.0.0.0`); Compose skips the Ollama
  container (`COMPOSE_PROFILES=`). **Production:** Ollama inside Docker (`COMPOSE_PROFILES=ollama`).
- **Volumes:** `app_data:/app/data` (Piper voice models, XTTS reference audio), `postgres_data` mounted
  at `/var/lib/postgresql` (**not** `/data`) — required for Postgres 18+, the image creates a versioned
  subdirectory itself — `redis_data:/data`.
- **Privacy boundary, restated:** everything here runs on hardware the user owns, on their own LAN. The
  only path any data ever takes off this machine is the opt-in, logged cloud-escalation path in the
  router, off by default. Ambient transcription, if ever enabled, never leaves the local database either.

---

## 5. Firmware (Pico W)

### 5.1 State machine

```
IDLE
  └─ VC-02 wake command over UART (or GPIO pulse) → LISTENING
  └─ VC-02 hard command over UART/GPIO → HARD_COMMAND (doesn't leave IDLE's audio-idle state)
  └─ fallback trigger fires (TRIGGER_MODE=fallback only) → LISTENING
  └─ control WS receives {"cmd":"force_wake"} → LISTENING

HARD_COMMAND
  └─ act immediately (stop playback / mute / volume / snooze) — no WebSocket opened
  └─ report {"cmd":"hard_command","id":...} on control WS, for the memory graph only
  └─ → IDLE

LISTENING
  └─ open /ws/audio
  └─ stream MAX9814 PCM chunks (512 samples / ~32ms each)
  └─ local silence timeout (2000ms) → send end_stream → THINKING
  └─ hard timeout (10000ms) → send end_stream → REARMING

THINKING
  └─ play filler phrase (pre-recorded WAV, random from 5)
  └─ waiting for WAV bytes from server
  └─ WAV received → SPEAKING

SPEAKING
  └─ play WAV via I2S / MAX98357
  └─ OLED expression reflects the emotion tag on this response
  └─ audio complete → REARMING

REARMING
  └─ wait for 1000ms of mic silence (NOISE_THRESHOLD, fallback-path constant)
  └─ prevents speaker output re-triggering the fallback trigger
  └─ silence confirmed → IDLE
```

### 5.2 Trigger constants

```python
TRIGGER_MODE            = "vc02"  # "vc02" | "fallback" — vc02 is primary
NOISE_THRESHOLD         = 2000    # ADC peak swing — fallback path only
RAPID_CHANGE_WINDOW_MS  = 150     # fallback path only
SILENCE_TIMEOUT_MS      = 2000    # in-stream silence → close stream
STREAM_MAX_MS           = 10000   # hard stream timeout
REARM_SILENCE_MS        = 1000    # post-response silence before re-arm
```

`NOISE_THRESHOLD` and related constants only matter when `TRIGGER_MODE=fallback` — VC-02 is a binary
recognized/not-recognized signal; nothing to calibrate on the primary path beyond Ai-Thinker's own
training platform.

---

## 6. Build Model & Roadmap

**One continuous build, not gated phases.** Hardware and software happen together, checked as they go —
not "don't touch software until hardware phase N is done."

- **Stage 1 — Hardware assembly & validation.** Linear wiring order (see §3.5) because that's sound
  electronics practice (can't sanity-check the amp before it has power), not because later modules are
  feature-gated behind earlier ones.
- **Stage 2 — Connectivity checkpoints**, interleaved with Stage 1 (see §3.6). The server side of every
  checkpoint already exists in design.
- **Stage 3 — Software iteration.** Once Stage 1+2 produce one working end-to-end loop, that's
  **Iteration 1** — a real, working BMO. Everything past that is the open backlog below: pick topics in
  any order, revisit repeatedly, no fixed sequence except one soft rule — **build the memory graph
  before the topics that assume it exists.**

**Bare minimum for Iteration 1, in full:** all hardware from §3.2 wired and validated, VC-02 configured
for a wake phrase only (no hard commands yet — that's a refinement), and the software exactly as
speced in §4: Whisper → NLP fast-path → `llama3.2:1b` → Piper, over `/ws/audio` + `/ws/control`. XTTS,
hard commands, memory, tools — none of it required to call Iteration 1 done.

### Open software backlog (post-Iteration-1), by group

**Group A — Wake, Trigger & Physical I/O**
- **A1. Hard commands** — train `stop`/`mute`/`volume ±`/`snooze` into VC-02, add a `HARD_COMMAND`
  firmware state. Cheap, high-value once the base loop works.
- **A2. Fallback trigger** — build/calibrate alongside VC-02 (nearly free); only matters if VC-02
  misbehaves.
- **A3. Battery awareness** — voltage read, OLED percentage, low-battery face/line.

**Group B — Raw Audio Input Processing** (works on audio already captured for STT — no new hardware)
- **B1. Affect/prosody detection** — see §4.9. Highest-value, cheapest upgrade to "feels alive."
- **B2. Speaker identification** — see §4.10. Sequence after the memory graph.
- **B3. Ambient transcription (desk mode)** — see §7.1 for the current (revised) design; the
  privacy-gating reasoning in the original notes has been explicitly superseded for the *design*, but
  the retention-window/redaction-command ideas are still worth keeping as plain data hygiene.
- **B4. Wake-confidence logging** — near-free, log-only signal for whether VC-02 needs sensitivity
  retuning. Never gates a response.

**Group C — Knowledge Base Expansion** (highest-leverage group; do C1 first)
- **C1. Personal Memory Graph** — see §4.6. Build before C2/B2.
- **C2. Vault tool-calling** — see §4.7.
- **C3. Model router** — see §4.8.
- **C4. Personalization loop** — see §4.10. Lowest priority in this group.

**Group D — On-The-Go Pico Updates** (new ground — right now, any Pico-side change means re-flashing
over USB; the persistent `/ws/control` connection makes this removable)
- **D1. Live config updates** — move tunables (`NOISE_THRESHOLD`, `REARM_SILENCE_MS`, `TRIGGER_MODE`,
  hard-command mappings) out of hardcoded firmware into a server-pulled config or a
  `{"cmd":"config_update",...}` control message.
- **D2. Live filler-phrase/audio asset updates** — server hosts and versions the filler-phrase set; Pico
  checks version on boot/ping, fetches new ones over HTTP, caches to flash.
- **D3. Live face/animation updates** — same pattern for OLED expression bitmaps/frames.
- **D4. True OTA firmware updates** *(optional, higher risk, build last)* — push replacement `.py` files
  over WiFi. Always keep a last-known-good copy in a separate flash location, verify the new code boots
  and reconnects before overwriting the fallback, and never make OTA the only recovery path — USB
  re-flash must always still work.

**Group E — Ops, Privacy & Multi-Device**
- **E1. `BMO_MODE` (desk/portable)** — single shared flag between firmware and server; gates B3 and
  reflects the battery-runtime budget from §3.3. Keep firmware and server in sync — don't let the server
  assume desk mode while the Pico is actually on battery.
- **E2. Data boundary** — restated in §1; check every future "cloud feature" idea against it.
- **E3. Multi-satellite expansion** *(far future)* — a second Pico + VC-02 + mic/speaker set, same
  server, same memory graph, server-side session/device identity so two physical bodies don't cross-talk.
  Explicitly gated behind "the rest of this list is boring now" — not pick-up-anytime like the rest.

**Group F — Everyday Assistant** (the Alexa basics; common phrasings must work with no LLM call)
- **F1. Timers & reminders** — own `reminders` schema in Postgres, separate from conversation memory.
  Each row carries a `condition` (start with `time_reached`), its own `check_every` interval, an `action`
  (`speak` first), optional recurrence and priority. One scheduler goroutine in the orchestrator checks
  due rows every second, fires fulfilled ones over `/ws/control` (queued if the Pico is offline), and
  reschedules the rest — DB is the source of truth, nothing lost on restart. A rule-based fast-path
  parser handles "timer for 10 minutes" / "remind me at 6 to…" / "every weekday at 7:30…" instantly;
  only unparseable requests go to the LLM, which must emit the same JSON and get a spoken confirm.
  First topic to build after Iteration 1 if BMO is meant to replace an Alexa.

---

## 7. Next-Phase Design (queued, not yet built)

Captured 2026-08-30, after the directory restructure (§4.1) landed same-day. These two are still queued,
nothing built yet:

### 7.1 Always-listening raw-audio capture — retroactive VAD buffering

**Additive, not a replacement** — the existing wake-word → stream → NLP/LLM → TTS flow is unchanged.
This is a second, parallel capability using the Pico's always-on mic feed, independent of whether a wake
phrase ever fires.

Design:
1. Pico streams raw PCM continuously (not gated on VC-02) — a new mode alongside the existing
   wake-triggered stream.
2. The receiving side keeps a short rolling ring buffer of that raw audio (last N seconds).
3. A cheap, fast "is this speech" check (lightweight VAD, chunk-by-chunk — not a full STT pass) runs
   continuously over the incoming stream.
4. Once VAD confidence confirms speech, the confirmation arrives *late* relative to when speech actually
   started (a few chunks of evidence needed) — the system tracks back into the ring buffer by that
   confidence-latency to recover the true utterance start, not just where confidence crossed threshold.
5. The full utterance (buffered start → detected end-of-speech) is stored as one clip.
6. Later, an offline post-processing step does *something* with stored clips — exact shape (STT
   transcription for a searchable log? speaker embeddings? training data?) **not yet specified** — worth
   pinning down before building step 6, since it changes what step 5 needs to retain.

**Where the VAD + ring buffer lives:** a natural fit for the **Go orchestrator** side (fast, lightweight
VAD — energy-based or WebRTC-VAD-style — run per chunk over the persistent connection, with Go holding
the short lookback buffer). Once Go assembles a complete utterance, it hands the WAV to brain — either
into the same `/ws/talk`-style path (if this should also get a live reply) or a separate archive-only
endpoint (if this ambient path should run silently). **Not yet decided** which.

**Explicit revision to the original privacy framing:** the original notes (Software.md's Ambient
Transcription section, Capability Topics B3) treated always-on capture as the highest-privacy-risk
feature and sequenced it last, gated behind `BMO_MODE=desk` and a retention policy, reasoning that
assumed data might leave the device. **On hardware and a server the user owns, entirely on their own
LAN, with no cloud path, that risk model doesn't apply — build this whenever it's next in line, not
last-and-cautiously.** The retention-window and spoken-redaction-command ideas from the original design
are still worth keeping regardless, just as plain data hygiene rather than a security gate.

### 7.2 Portal: knowledge-graph viewer + chat with "Lumi," RAG-backed

A new web frontend (brain already serves `static/index.html` — this either grows or replaces it),
showing:
- Findings from the §7.1 post-processing pipeline.
- A visualization of the knowledge graph (entities/mentions — see §4.6; not built yet).
- A chat interface (text and voice) to talk to "Lumi" directly, with the knowledge base as retrieval
  context — a real RAG pipeline: embed the query, pull top-k relevant past turns/entities from pgvector,
  inject as context before the LLM call. Needs an embedding model (`sentence-transformers` or another
  local option — not in `brain/requirements.txt` yet) and `pgvector` enabled on Postgres (not enabled
  yet) — both prerequisites.

**Sequencing:** build the memory graph (§4.6 / Topic C1) before this — the portal's RAG chat and
knowledge-graph view are consumers of that graph, not substitutes for building it.

**Architecture, reaffirmed:** Go = Pico connection only (WebSocket relay, session/state tracking),
offloading everything else to Python. Python (`brain/`) = all the heavy lifting (STT/NLP/LLM/TTS, the
knowledge base, RAG, ambient-capture post-processing, and the portal itself).

---

## 8. Known Drift / Verify Before Assuming

This brief consolidates design notes last updated 2026-08-30 plus a light check of repo state on
2026-09-15. A few things worth re-verifying against the live repo before acting on them, since notes and
code can drift:

- **TTS providers:** the design docs describe Piper (current) → XTTS (planned). The actual code
  (`server/brain/app/providers/`) also contains `cosyvoice.py` and `kokoro_provider.py` — TTS backends
  not mentioned in any note. Check which provider is actually wired as default in
  `server/brain/app/core/config.py` before assuming XTTS is the active path.
- **`docs/history/` specs/plans** (dated 2026-06-08 and 2026-06-14) describe an earlier, single-file
  Python-only server architecture (no Go orchestrator) — **superseded** by the Go+Python split described
  in §4.1. Treat those as historical design history, not current architecture.
- **Server pipeline completeness:** `/api/v1/health` and `/api/v1/chat` are confirmed working; `/ws/audio`
  and `/ws/control` are still design-only as of the last note update. Confirm current state in
  `server/orchestrator/` and `server/brain/app/api/` before assuming more is wired up.
- Anything marked 🔮 Future / 📐 Designed / ⬜ Not yet wired above should be treated as *not built* until
  confirmed otherwise by reading the actual code or asking the project owner directly.

---

## 9. How to Use This Document

Paste or upload this file into a Claude.ai conversation (or as Project knowledge) to give an assistant
full context on BMO without repo access. It's optimized for:
- Answering design questions ("why is the battery wired in parallel," "what's VC-02's job") without
  re-deriving them.
- Planning next steps consistent with the stated build order and priority sequencing (memory graph
  before tools/personalization, hardware locked, etc.).
- Respecting the project's hard constraints: data boundary (§1), confirm-before-write on vault tools
  (§4.7), no further hardware purchases, "if it feels like a product demo, cut it."

If asked to help implement something, prefer treating this document as *intent*, and ask for (or fetch)
the actual current code before writing code that assumes an unverified implementation detail — see §8.
