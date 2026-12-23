# BMO enclosure

A two-piece 3D-printable case that encloses every component in the locked BOM
(`docs/design/Hardware.md` §3.2, matching the KiCad schematic `hardware/kicad/BMO_Desk_Bot.kicad_sch`).

Source of truth is `bmo_case.scad` — fully parametric. The STLs next to it are generated from it.

```powershell
.\build.ps1 -Version v1.1.0                       # checks, then exports STL + 3MF (~10 min)
.\slice.ps1 -Version v1.1.0 -Machine "..." -Filament "..."   # optional, needs a configured printer
openscad bmo_case.scad -D 'part=\"fit\"'          # visual collision check with component blocks
```

## Releases

Every revision is a folder. `bmo_case.scad` at the top of this directory is the working copy and may
be ahead of the newest release; `releases/<version>/source/` holds the exact `.scad` each release
was built from. See `CHANGELOG.md` for what changed and why.

```
releases/v1.1.0/
  BUILD.md      verification results and print notes for this revision
  source/       frozen .scad
  stl/          binary STL, one per shell
  3mf/          same geometry, units embedded — preferred for Bambu Studio
  gcode/        sliced output (populated by slice.ps1)
  logs/         raw OpenSCAD render logs
```

**Current release: v1.1.0** — 120 × 142 × 62 mm, four 18650s.

Use `build.ps1` rather than calling `openscad` by hand on Windows: PowerShell strips bare double
quotes from native-command arguments, so `-D 'part="front"'` silently leaves `part` at its default
and writes the exploded assembly view into both files.

## What is inside

| Ref | Component | Size used in the model (mm) | Where it mounts |
|---|---|---|---|
| U1 | Raspberry Pi Pico W | 51 × 21 × 1.0 (+USB) | Back shell top right, 4 × M2 standoffs on the 47 × 11.4 hole pattern. Micro-USB aligned to the right-wall cutout so USB reflash works with the case shut. |
| J1 | 1.3" OLED, SH1106 I2C | 35 × 33, ~5 stack | Front plate, 4 × M2 posts, glass pressed against the inside of the plate behind a 31 × 17.5 bevelled window |
| J6 | Ai-Thinker VC-02-Kit | 52 × 32, ~12 stack | Back shell, corner clips (no screws — hole pattern varies) |
| — | VC-02 electret capsule | Ø9.8 × 7 | Front plate, press-fit pocket behind its **own** Ø3.2 port |
| J3 | MAX9814 mic AGC amp | 26.4 × 15.4 | Front plate right side, rotated 90°, corner clips, capsule meets a **separate** Ø3.2 port |
| J4 | MAX98357 I2S amp | 20.3 × 17.8 | Back shell, corner clips, under the back vent slots |
| LS1 | 8 Ω 2 W cavity speaker | Ø40 × 6 | Front plate, retaining ring + 3 clip tabs, behind a hex grille |
| J2 | Sound sensor (fallback) | 36 × 16 | Front plate, corner clips behind the left grille |
| J5 | 134N3P USB-C boost/charger | 28 × 18 | Back shell, corner clips, USB-C aligned to the left-wall cutout |
| BT1–BT4 | 4 × 18650, four single holders in a 2×2 block, all in parallel | 77 × 42 × 42 | Back shell floor, three-sided tray; the closed front plate is the fourth stop |
| — | Perfboard for the 100 kΩ/100 kΩ divider | 25 × 25 | Back shell centre, corner clips — with spare area for future parts |
| SW1 | SS12D00 slide switch | 8.2 × 4.2 slot | Right wall, below the Pico — the bottom wall is blocked by the pack across its full width |
| R1/R2 | 2 × 100 kΩ divider | — | Flying leads, no mount |

Outer size: **120 × 142 × 62 mm**, 2.8 mm walls, 8 mm corner radius, chamfered front and back faces.
The 62 mm depth is set by the 2×2 cell block (42 mm) plus the front plate; nothing else needs it.
Split 16 mm (front plate) / 46 mm (body), joined by 4 × M3 × 20 self-tapping screws into 2.5 mm pilots.
The heads seat ~38 mm down a Ø7 bore, so you need a long PH1 or hex driver bit — check you have one
before you print.

Two separate mic ports are deliberate: `Hardware.md` calls out that the VC-02 capsule needs a clear,
unshared air path, and that occluding it is a known cause of "recognizes on the Kit, not once installed".

## The face

BMO-adjacent rather than BMO-literal. Four elements, nothing else:

- **A recessed panel, 96 × 40 mm**, spanning most of the plate width. The 1.3" glass is small; the
  panel carries the width so the face reads as a wide screen instead of a slab with a slot in it.
- **The window**, 31 × 17.5 mm with a 0.8 mm bevel, centred in the panel. It is wider than the
  29.42 × 14.7 active area so no pixels are clipped, and narrower than the glass outline so the plate
  covers the glass rim — **no separate bezel part needed**. `oled_soh` is set to the glass height
  above the PCB, which presses the glass flat against the inside of the plate: no gap, no light leak.
- **Two matching Ø34 grilles** low on the face — speaker right, fallback sound sensor left. Same
  pattern both sides, so the sensor's air path reads as deliberate rather than as a stray hole.
- **Two Ø3.2 mic ports** flanking the screen on its centreline.

The cosmetic D-pad is gone. If you want the glass to sit deeper or flusher, `oled_soh` is the single
parameter that moves it.

## Ports

| Port | Wall | For |
|---|---|---|
| USB-C | Left, top | **Charging.** 134N3P, reachable with the case closed |
| Micro-USB | Right, top | Pico reflash — `Hardware.md` insists USB reflash must always work |
| Slide switch | Right, lower | Power on/off, in the free strip beside the pack |

The VC-02's CH340 port is deliberately not exposed: training is a one-time bench step that happens
before assembly.

## Where the dimensions came from

| Part | Used | Source | Trust |
|---|---|---|---|
| Pico W | 51.0 × 21.0 × 1.0, holes Ø2.1 at 47 × 11.4 | Raspberry Pi Pico datasheet | **Exact** |
| VC-02-Kit | 42.2 × 35.6 ±0.2, DIP-19 | Ai-Thinker *VC-02-Kit Specification* v1.0.0 §2 | **Exact** |
| MAX9814 | 26 × 14 | Adafruit product 1713 | Good, if yours is an Adafruit-layout clone |
| 134N3P | 26 × 18 × 8 | Indian reseller spec sheet | Good |
| 1.3" SH1106 OLED | 35 × 33 | Vendor module manual | Fair — hole spacing is **not** published |
| Sound sensor | 36 × 16, Ø3 holes | KY-038 datasheets | Fair |
| 18650 cell | Ø18.4 × 65.2 (flat top) | Standard cell size | **Exact** |
| Single 18650 holder | 77 × 21 × 21 | Typical of the common part | Weak — vendors vary |
| MAX98357 | 20.3 × 17.8 | **Not found** — placeholder | **Weak, measure this** |

Note the earlier VC-02 estimate (52 × 32) was wrong in both axes; the real board is shorter and taller.
That single correction freed enough width to put the VC-02 and the Pico side by side in one row.

## Measure before you print

The module outlines above are typical for these exact parts, but cheap modules vary by vendor. Check
these against your actual hardware and edit the matching variable at the top of the `.scad`:

- [ ] `amp_pcb` — **the weakest number in the model.** No reliable published dimension for the MAX98357
      breakout; 20.3 × 17.8 is a placeholder.
- [ ] `oled_hole_dx/dy` and especially `oled_glass_dy` — on most 1.3" boards the glass is offset from
      the PCB centre because the 4-pin header sits along one edge. Measure the offset from PCB centre
      to glass centre; a wrong value shows as a misaligned window. The 35 × 33 outline is published,
      the hole spacing is not.
- [ ] `cell_holder` — single 18650 holders vary 75–78 long and 20–21.5 wide. `batt` is derived from it
      (2× wide, 2× tall), so correcting this one line fixes the whole tray.
- [ ] `vc02_stack_t` — the 42.2 × 35.6 outline is from the official spec, but how far the headers and
      CH340 side stand proud is not published.
- [ ] `vc_cap_d` / `vc_cap_h` — the bundled capsule is either a Ø9.7 or a Ø6 can.
- [ ] `pico_usb` / `boost_usbc` — connector shell heights.
- [ ] `spk_d` / `spk_t`.
- [ ] `oled_soh` (2.5) sets how far the glass sits behind the window — raise it toward flush once you
      know your module's glass-above-PCB height.

`build.ps1` runs three checks, and all must pass before you slice. It refuses to export if the first
one fails:

- `tools/check_layout.py` reads the parameters straight out of the `.scad` and checks every mount
  envelope — clip posts and standoffs included, not just the bare PCB — against every other mount, the
  four corner screw bosses and the walls. This caught the Pico and the VC-02 both colliding with
  corner bosses in the 4-cell revision, which no amount of staring at the model would have shown.

- OpenSCAD's CGAL **volume count must be 2** (the outside plus one solid body).
- `tools/stl_bodies.py` must report **1 body**. It welds vertices and runs a union-find over the
  triangles, so a detached mount shows up as its own bounding box — which is how the first few
  revisions of this model were caught printing the OLED standoffs, speaker ring and VC-02 pocket as
  loose parts rattling inside the case.

A mount that merely *touches* a wall on a coincident plane does not fuse in CGAL. Every mount sinks
`embed` (0.8 mm) into its wall for that reason; keep that in mind if you add one.

Don't scale-test — scaling breaks every fit. Instead print a shallow footprint test by setting
`D = 8; front_depth = 8;` and checking the mount, hole and port positions against the real boards
before committing to the full print.

## Print settings

- Material: PLA or PETG. PETG if it sits in sun or near the amp.
- 0.2 mm layers, 3 perimeters, 20 % infill (35 % if you want the screw bosses stiff).
- **No supports.** Both halves print on their flat outer face; every overhang is a ≤1.6 mm bridge
  (clip tabs, speaker tabs) or chamfered.
- Front shell: face down. Back shell: back down.
- Estimated ~7–9 h and ~130 g for the pair.

## Assembly order

1. Test-fit the two shells empty; the lip should slip in with light thumb pressure. If tight, raise
   `fit_gap` by 0.1 and reprint the back shell only.
2. **Configure the VC-02 over USB before it goes in the case** (`Hardware.md` step 4a) — the CH340 port
   is not exposed through the enclosure, by design, since training is a one-time bench operation.
3. Front plate: OLED (4 × M2 × 5), speaker into its ring, MAX9814 into its clips, VC-02 capsule
   press-fit into its pocket.
4. Back shell: battery holder into the tray, then Pico, VC-02-Kit, amp, boost module, sound sensor.
5. Wire per the pin map in `Hardware.md` §3.4 with the shells open and lying side by side — leave
   ~40 mm of slack on every front-to-back jumper so the halves can hinge open.
6. Measure the 134N3P output (4.9–5.1 V) before the Pico goes on the 5 V rail, as the doc insists.
7. Close and screw. Add self-adhesive rubber feet to the bottom wall.

## Four cells in parallel — what changes

Capacity doubles to ~10 Ah (≈36 h idle listening), but **output does not**: the 134N3P is still a
1 A, 5 V module, so peak current headroom is exactly what it was. Two consequences worth planning for:

- **Charging takes 10–12 h from empty** through the one USB-C port, since the same ~1 A charge circuit
  now fills four cells. Overnight charging is no longer a figure of speech.
- **Cell matching matters more.** Four parallel cells of mixed age or capacity circulate current
  between themselves on connection. Use four cells of the same batch, and check they're within ~0.05 V
  of each other *before* you join them.

The divider perfboard mount sits in the middle of the back shell with the two 100 kΩ resistors, and
the strip between the pack and the lower row of boards (full width, ~15 mm tall, 43 mm deep) is left
empty as wire-slack space.

## Known gaps

- The sound sensor ended up on the front plate: once the 2 × 18650 pack takes the bottom 40 mm of the
  back shell across its full width, there is no clear back-wall area left for a 42 × 16 board. It's a
  fallback the docs already call optional, so the D-pad doubles as its port. Its capsule may not sit at
  the board centre — check before you glue anything down, or leave it unwired as the docs allow.
- No cooling beyond passive back vents. Fine at the documented ~163 mA idle draw.
- No access hole for the VC-02 `IOB8` debug UART — tap it with the case open during bring-up.
- The D-pad on the face is cosmetic (engraved, not a button); the BOM has no input buttons.
