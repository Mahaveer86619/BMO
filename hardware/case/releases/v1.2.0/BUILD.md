# BMO case v1.2.0

Generated 2026-12-23 16:24 from `bmo_case.scad` (snapshot in `source/`).

## Verification

```
[front]
[back]

[connectors]
  ok Pico micro-USB: 5.5 mm to reach, 7.0 mm shell
  ok 134N3P USB-C: 4.5 mm to reach, 6.5 mm shell

OK - no clashes

  [front] Volumes:         2  |  releases\v1.2.0\stl\bmo_case_front.stl: 31032 triangles, 1 bodies
  [back] Volumes:         2  |  releases\v1.2.0\stl\bmo_case_back.stl: 9124 triangles, 1 bodies
  [bezel] Volumes:         2  |  releases\v1.2.0\stl\bmo_case_bezel.stl: 608 triangles, 1 bodies
  [dpad] Volumes:         2  |  releases\v1.2.0\stl\bmo_case_dpad.stl: 1084 triangles, 1 bodies
  [btn] Volumes:         2  |  releases\v1.2.0\stl\bmo_case_btn.stl: 1004 triangles, 1 bodies
  [tri] Volumes:         2  |  releases\v1.2.0\stl\bmo_case_tri.stl: 728 triangles, 1 bodies
  (btn is printed twice - BMO has two round buttons)
```

Both shells must report 2 CGAL volumes and 1 body. A higher count means a mount detached from the
shell or a sealed void was created, and the files must not be printed.

## Contents

| Folder | What |
|---|---|
| `source/` | Frozen copy of the `.scad` this release was built from |
| `stl/` | Binary STL, one per shell â€” import these if your slicer prefers STL |
| `3mf/` | 3MF, same geometry with units embedded â€” preferred for Bambu Studio |
| `gcode/` | Sliced output. Not generated automatically: needs your printer and filament profile |
| `logs/` | Raw OpenSCAD render logs |

## Printing

Front plate face down, back shell rotated 180Â° about X so the flat back wall is on the bed.
No supports. 0.2 mm layers, 3 walls, 20 % infill (35 % for stiffer screw bosses).
