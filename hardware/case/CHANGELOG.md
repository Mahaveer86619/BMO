# BMO case changelog

Each release is a folder under `releases/`, holding the `.scad` it was built from alongside its
exported geometry. `bmo_case.scad` at the top of this directory is the working copy — always the
newest, possibly ahead of the last tagged release.

Versioning: **major** = a change that invalidates a printed shell (outer size, split line, screw
pattern). **minor** = internal layout or mounts move, shells still mate. **patch** = tolerance and
cosmetic tweaks only.

## v1.2.0 — 2026-12-23

BMO-inspired body, scaled up for working room, and everything that can't take a screw now
press-fits. Full placement table in `LAYOUT.md`.

- **Case grows to 150 × 175 × 72 mm** (from 120 × 142 × 62). Interior is 144 × 169 × 51 —
  generous on purpose, so estimated component sizes have somewhere to be wrong.
- **BMO face**: wide recessed screen surround, D-pad lower left, two round buttons and a
  triangle lower right, speaker grille and a matching smaller sensor grille along the bottom.
- **Five press-fit parts** added as separate prints: screen bezel, D-pad, round button (×2),
  triangle. All plugs are oriented cap-down for printing — cap-up would leave a 12 mm
  unsupported overhang on the D-pad.
- **One interference parameter**, `press_int` (0.12 mm), governs every press fit.
- **Screen retention reworked**: plate window is now *smaller* than the glass outline so the
  plate retains the glass from inside, and the bezel covers the rim from outside.
- Layout checker extended to cover the control sockets and the screen surround, with an
  explicit allowance for the screen nesting inside its surround. It caught the triangle
  crowding button B.
- `build.ps1` now exports all six parts.
- **Wall openings fixed — they accepted no cable.** Both USB openings had been cut to the
  *receptacle* size (9 × 4 and 10 × 5), which looks correct on screen but is smaller than a
  cable's overmoulded housing. Worse, both boards sat far enough back that no plug could
  reach the socket at all: 9.5 mm for the Pico against a 7 mm micro-USB shell, 14 mm for the
  134N3P against a 6.5 mm USB-C shell. Openings are now 13 × 8 and 14 × 8, centred on the
  connector, and both boards moved to the wall. `board_clips` gained an `open_x` option so
  the 134N3P's connector edge can sit 1.5 mm off the wall with no clip in the way.
- Layout checker gained a connector-reach rule covering plug shell length and housing size.
  Run it against `releases/v1.2.0/source/` to see it reproduce the four failures.

**Not carried over:** legs and arms. Both straddle the shell split and would need support.

## v1.1.0 — 2026-12-23

Four-cell power revision and the first verified component dimensions.

- **4 × 18650** in a 2×2 block of single holders, replacing the 2-cell pack. Case grows from
  120 × 130 × 50 to **120 × 142 × 62 mm**; the depth is set entirely by the 42 mm cell block.
- **VC-02-Kit corrected to 42.2 × 35.6 mm** from Ai-Thinker's *VC-02-Kit Specification* v1.0.0. The
  previous 52 × 32 was an estimate and wrong in both axes. The real board is narrower, which is what
  made room for the extra cells.
- Confirmed from vendor sources: 134N3P 26 × 18 × **8** (taller than assumed), MAX9814 26 × 14,
  OLED 35 × 33, sound sensor 36 × 16.
- **Added a 20 × 20 mm perfboard mount** for the 100 kΩ/100 kΩ battery divider, with spare area.
- Back shell relaid out: VC-02 centre-left, Pico top right, boost top left, amp and divider mid-right.
- `tools/check_layout.py` added, and wired in as a gate before export. Its first run found the Pico
  and the VC-02 both colliding with corner screw bosses, and the battery tray punching through the
  bottom wall.
- Switch moved to the right wall; vents moved over the VC-02.
- **Face restyled.** Recessed 96 × 40 screen panel so the face reads as a wide screen rather than a
  slab with a slot; bevelled window; matching Ø34 grilles for speaker and sound sensor; mic ports
  moved to flank the screen on its centreline. Cosmetic D-pad removed. The glass now presses against
  the inside of the plate, which covers its rim — no separate bezel part.
- Releases are now versioned folders with STL, 3MF and a verification manifest.

## v1.0.0 — 2026-12-23 (not archived)

First working enclosure: 120 × 130 × 50, two cells, verified as single solids. Superseded within the
same day by v1.1.0, so no artifacts were kept. Its geometry is recoverable from git history if ever
needed.

Fixed during its development, all caught by the export checks rather than by eye:

- OLED standoffs, speaker ring and VC-02 capsule pocket were detaching into loose parts — a mount
  that only touches a wall on a coincident plane does not fuse in CGAL. Every mount now sinks 0.8 mm.
- Speaker ring and capsule pocket were sealed shut instead of open.
- Corner bosses overlapped the wall by 0.3 mm, a sliver join that would have snapped.
- Battery tray walls were offset into the cells.
