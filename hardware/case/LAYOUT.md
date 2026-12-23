# v1.2.0 part placement and retention

Case **150 × 175 × 72 mm**, 3 mm walls. Split 18 mm (front plate) / 54 mm (body).
Interior **144 × 169 × 51 mm** behind the plate — deliberately roomy, so nothing is a
tight fit and there is slack for wiring and for parts that measure differently than estimated.

Coordinates are millimetres from the centre of the face. +X right, +Y up, Z into the case.

## How each part is held

Nothing relies on a module having mounting holes, because most of these don't.

| Method | Parts | How it works |
|---|---|---|
| **M2 screws** | Pico W, OLED | The only two with usable hole patterns. Standoffs with 1.7 mm pilots. |
| **Press-fit clips** | VC-02-Kit, MAX98357, 134N3P, sound sensor, divider perfboard | Four corner posts capture the board on all four sides; a 1.5 mm tab bridges over each corner so the board snaps under it. No screws, no glue, still removable. |
| **Press-fit pocket** | VC-02 electret capsule | Round pocket sized to the capsule, open at the back. The Ø3.2 port is its front stop. |
| **Press-fit ring** | Speaker | Ring the cone drops into, with three retaining tabs above it. |
| **Press-fit plug** | D-pad, 2 × round button, triangle | Shaft pressed into a plain round hole in the plate; decorative cap sits proud outside. Printable in a second colour. |
| **Press-fit frame** | Screen bezel | Drops into the screen recess and covers the glass rim. |
| **Captured by walls** | Battery block | Three-sided tray; the closed front plate is the fourth side. |

Press interference is one parameter, `press_int` (0.12 mm). Everything press-fit uses it.
Print the bezel and one button first and tune it before committing to the rest.

## Front plate

| Element | Position | Size | Note |
|---|---|---|---|
| Screen surround | (0, 42) | 76 × 44, 1.6 deep | Recess takes the printed bezel, or a 1.5 mm acrylic offcut |
| Screen window | (0, 43.5) | 31 × 20 | Smaller than the ~33.5 × 23 glass, so the plate retains it from inside |
| Bezel aperture | — | 30.5 × 16.5 | Just over the 29.42 × 14.7 active area; no pixels clipped |
| OLED standoffs | (0, 42) | 30.5 × 27.5 pattern | `oled_soh` = glass height above PCB, so the glass presses flat on the plate |
| VC-02 mic port | (−56, 42) | Ø3.2 | Its own unshared air path |
| MAX9814 mic port | (56, 42) | Ø3.2 | Separate path; board rotated 90° behind it |
| D-pad | (−45, −12) | 34 across | Press-fit plug |
| Round button A | (30, −12) | Ø16 | Press-fit plug |
| Round button B | (52, −12) | Ø16 | Press-fit plug |
| Triangle | (48, 8) | 20 across | Press-fit plug |
| Speaker grille | (−32, −56) | Ø34 of Ø2.2 holes | Speaker ring behind it |
| Sensor grille | (36, −56) | Ø24 of Ø2.2 holes | Sound sensor behind it |

## Back shell

| Element | Position | Envelope | Note |
|---|---|---|---|
| VC-02-Kit | (−45, 20) | 49.8 × 43.2 | Vents in the wall directly above it |
| Pico W | (40, 20) | 57 × 27 | Micro-USB to the right wall |
| MAX98357 | (40, −15) | 27.9 × 25.4 | Short run to the speaker |
| 134N3P | (−48, 56) | 33.6 × 25.6 | **USB-C to the left wall — this is the charge port** |
| Divider perfboard | (0, −15) | 32.6 × 32.6 | 100 kΩ/100 kΩ, plus spare area |
| Battery block | (0, −63) | 77 × 42 × 42 | 4 × 18650, 2×2, all parallel |

Free space left on purpose: the full-width strip between the pack and the board row
(~144 × 20 × 51 mm) for wire slack, and the gap between the VC-02 and the Pico.

## Ports

| Port | Wall | Opening | For |
|---|---|---|---|
| USB-C | Left, upper (y 56) | 14 × 8 | **Charging**, 134N3P. Board edge 1.5 mm off the wall |
| Micro-USB | Right, upper (y 20) | 13 × 8 | Pico reflash. Board edge 2.5 mm off the wall |
| Slide switch | Right, lower (y −58) | 8.2 × 4.2 | Power, in the strip beside the pack |

Openings are sized for the **cable plug's housing**, not the receptacle — ~11 × 6.5 for
micro-USB and ~12 × 7 for USB-C — and both boards sit close enough to the wall that the plug's
metal shell (7 mm and 6.5 mm) reaches the socket. `check_layout.py` enforces both conditions.

The VC-02's CH340 port is deliberately not exposed — training happens on the bench before assembly.

## Print list

| File | Qty | Note |
|---|---|---|
| `bmo_case_front` | 1 | Face down |
| `bmo_case_back` | 1 | Rotate 180° about X, flat back on the bed |
| `bmo_case_bezel` | 1 | Flat. Print in black if you want the screen to disappear into the panel |
| `bmo_case_dpad` | 1 | Already oriented cap down |
| `bmo_case_btn` | **2** | BMO has two round buttons |
| `bmo_case_tri` | 1 | Already oriented cap down |

## Deliberate omissions

- **No legs.** BMO's stubby legs would straddle the shell split line and need support to print.
  Easier as a separate press-fit pair later, or adhesive feet. Say if you want them.
- **No arms.** Same reason.
- The controls are cosmetic. There are no switches in the BOM, and `Hardware.md` locks the hardware.
  The plug shafts are Ø9, so a 12 mm tactile switch could be retrofitted behind one later.
