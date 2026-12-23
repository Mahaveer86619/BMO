// BMO desk bot enclosure.
// Two-piece shell (front face plate + back body), M3 screws, no supports needed.
// Every module in docs/design/Hardware.md lives inside this; nothing is left hanging.
//
// part: "both" | "front" | "back" | "fit"
//   "fit" draws the shells translucent with component blocks in place, for collision checking.

part = "both";

$fn = $preview ? 32 : 72;

/* ---------- outer shell ---------- */
W            = 120;   // width  (X)
H            = 142;   // height (Y, stands upright)
D            = 62;    // depth  (Z, face at z=0) — set by the 42 mm deep 2x2 cell block
wall         = 2.8;
face_t       = 2.4;
corner_r     = 8;
edge_chamf   = 3;
front_depth  = 16;    // depth of the face-plate half
lip_h        = 5;
lip_t        = 1.8;
fit_gap      = 0.35;  // per-side clearance on the mating lip
embed        = 0.8;   // how far every mount sinks into its wall; a coincident plane
                      // alone does not fuse in CGAL and prints as a loose part
explode      = (part == "both") ? 26 : 0;

/* ---------- fasteners ---------- */
boss_od      = 13;    // must exceed 2*(corner_r - wall) so the boss merges into the corner wall
boss_pilot   = 2.5;   // self-tapping M3
screw_clear  = 3.4;
screw_cbore  = 7.0;   // driver access; the head seats ~38 mm down, so you need a long bit
boss_x       = W/2 - corner_r;
boss_y       = H/2 - corner_r;

/* ---------- component sizes -------------------------------------------------
   MEASURE YOUR OWN PARTS BEFORE PRINTING. These are typical dimensions for the
   exact modules in the BOM, but cheap module outlines vary between vendors.
   See README.md for the measurement checklist.                               */

// 1.3" SH1106 I2C OLED
oled_pcb      = [35.0, 33.0];
oled_pcb_t    = 1.6;
oled_hole_dx  = 30.5;
oled_hole_dy  = 27.5;
oled_glass    = [31.0, 17.5];  // window opening: over the 29.42 x 14.7 active area, under the
                               // glass outline, so the plate itself hides the glass rim
oled_glass_dy = 1.5;           // glass centre offset from PCB centre, +Y = toward the top
oled_stack_t  = 5.0;           // PCB + glass + ribbon
oled_soh      = 2.5;           // set equal to the glass height above the PCB: the glass then
                               // presses flat against the inside of the face plate, no gap, no bezel part
oled_pos      = [0, 36];
win_chamf     = 0.8;           // bevel around the window opening

// Recessed face panel the screen sits in, spanning most of the plate width
panel         = [96, 40];
panel_r       = 6;
panel_depth   = 0.8;

// 8R 2W cavity speaker
spk_d         = 40;
spk_t         = 6;
spk_pos       = [32, -18];
grille_d      = 34;
grille_hole   = 2.2;
grille_pitch  = 4.4;

// MAX9814 content mic (front-mounted, capsule points at its own port)
mic9814_pcb   = [26.0, 14.0];
mic9814_cap_h = 5.0;           // capsule height above the PCB
mic9814_pos   = [44, 37.5];
mic9814_rot   = 90;            // long axis vertical, to clear the corner screw boss

// VC-02 bundled electret capsule (loose, on a JST lead)
vc_cap_d      = 9.8;
vc_cap_h      = 7.0;
vc_cap_pos    = [-44, 37.5];
mic_port_d    = 3.2;

// Raspberry Pi Pico W — micro-USB faces the right wall
pico_pcb     = [51, 21];
pico_hole_dx = 47;
pico_hole_dy = 11.4;
pico_soh     = 4;
pico_pos     = [29, 44];

// Ai-Thinker VC-02-Kit — 42.2 x 35.6 (±0.2), DIP-19, per VC-02-Kit Specification v1.0.0
vc02_pcb     = [42.2, 35.6];
vc02_soh     = 4;
vc02_stack_t = 12;             // headers + CH340 side
vc02_pos     = [-28, 5];

// MAX98357 I2S amp
amp_pcb      = [20.3, 17.8];
amp_soh      = 4;
amp_pos      = [12, 15];

// 134N3P boost/charger — USB-C faces the left wall
boost_pcb    = [26, 18];
boost_stack_t = 8;             // USB-C shell and LED display are the tall parts
boost_soh    = 4;
boost_pos    = [-40, 43];

// Sound sensor (fallback trigger) — front-mounted behind the cosmetic D-pad, which
// doubles as its acoustic port. The back shell has no room left once the pack is in.
snd_pcb      = [36, 16];
snd_cap_h    = 5.0;
snd_pos      = [-32, -18];

// 4x 18650 in parallel: four single-cell holders in a 2x2 block against the back wall
// (two side by side, two stacked). The closed front shell is the block's front stop.
cell_holder  = [77, 21, 21];   // one holder; measure yours, vendors vary 75-78 x 20-21.5
batt         = [cell_holder[0], cell_holder[1] * 2, cell_holder[2] * 2];
batt_pos     = [0, -47];

// Perfboard for the 100k/100k battery divider, with room to spare for future parts
div_pcb      = [20, 20];
div_soh      = 4;
div_pos      = [42, 15];

// SS12D00 slide switch, through the right wall in the strip beside the pack — the
// bottom wall is blocked by the pack across its whole width
sw_slot      = [8.2, 4.2];
sw_pos_y     = -45;

/* ---------- wall openings ---------- */
pico_usb     = [9.0, 4.0];     // micro-USB shell + clearance
boost_usbc   = [10.0, 5.0];
vent_slot    = [3.0, 26];
pcb_t        = 1.6;

/* -------------------------------------------------------------------------- */

module rrect(w, h, d, r) {
  linear_extrude(d) offset(r) square([w - 2*r, h - 2*r], center = true);
}

// Shell body with the outer face chamfered so the print starts on a smaller footprint.
module chamfered_box(z0, z1, flip) {
  d = z1 - z0;
  translate([0, 0, z0])
    if (flip)
      hull() {
        rrect(W, H, d - edge_chamf, corner_r);
        translate([0, 0, d - 0.01])
          rrect(W - 2*edge_chamf, H - 2*edge_chamf, 0.01, max(0.5, corner_r - edge_chamf));
      }
    else
      hull() {
        translate([0, 0, edge_chamf]) rrect(W, H, d - edge_chamf, corner_r);
        rrect(W - 2*edge_chamf, H - 2*edge_chamf, 0.01, max(0.5, corner_r - edge_chamf));
      }
}

module cavity(z0, z1) {
  translate([0, 0, z0]) rrect(W - 2*wall, H - 2*wall, z1 - z0, max(0.5, corner_r - wall));
}

module boss_positions() {
  for (x = [-boss_x, boss_x], y = [-boss_y, boss_y]) translate([x, y, 0]) children();
}

// Four corner posts that capture a board laterally and clamp it under a tab.
module board_clips(size, soh, stack_t, post = 3.4, tab = 1.6, gap = 0.4, sink = embed) {
  bw = size[0] + 2*gap;
  bh = size[1] + 2*gap;
  ph = sink + soh + pcb_t + tab;
  for (sx = [-1, 1], sy = [-1, 1])
    translate([sx * bw/2, sy * bh/2, 0]) {
      union() {
        translate([sx*post/2, 0, ph/2 - sink])
          cube([post, post + 6, ph], center = true);
        translate([0, sy*post/2, ph/2 - sink])
          cube([post + 6, post, ph], center = true);
        // retaining tab, a 1.5 mm bridge off the post — prints without support
        translate([-sx*0.75, -sy*0.75, soh + pcb_t + tab/2])
          cube([post + 1.5, post + 1.5, tab], center = true);
      }
    }
}

module standoff(h, od = 6, pilot = 1.7, sink = embed) {
  difference() {
    translate([0, 0, -sink]) cylinder(d = od, h = h + sink);
    translate([0, 0, 1]) cylinder(d = pilot, h = h + sink);
  }
}

module grille(d_out, hole_d, pitch) {
  n = ceil(d_out / pitch) + 1;
  for (i = [-n:n], j = [-n:n]) {
    x = i*pitch + (abs(j) % 2) * pitch/2;
    y = j * pitch * 0.866;
    if (sqrt(x*x + y*y) <= (d_out - hole_d)/2)
      translate([x, y, 0]) cylinder(d = hole_d, h = 40, center = true);
  }
}

/* ---------- front shell ---------- */

module front_mounts() {
  // OLED
  translate([oled_pos[0], oled_pos[1], face_t])
    for (x = [-oled_hole_dx/2, oled_hole_dx/2], y = [-oled_hole_dy/2, oled_hole_dy/2])
      translate([x, y, 0]) standoff(oled_soh);

  // speaker ring, open at the back so the cone can breathe
  translate([spk_pos[0], spk_pos[1], face_t]) {
    difference() {
      translate([0, 0, -embed]) cylinder(d = spk_d + 5, h = spk_t + 1.6 + embed);
      translate([0, 0, -embed - 1]) cylinder(d = spk_d + 0.6, h = spk_t + 14);
    }
    for (a = [0:120:359])
      rotate([0, 0, a]) translate([spk_d/2 - 1, 0, spk_t + 0.8])
        cube([4, 7, 1.6], center = true);
  }

  // MAX9814: board stands off by the capsule height so the capsule meets its port
  translate([mic9814_pos[0], mic9814_pos[1], face_t])
    rotate([0, 0, mic9814_rot])
      board_clips(mic9814_pcb, mic9814_cap_h, 0);

  translate([snd_pos[0], snd_pos[1], face_t])
    board_clips(snd_pcb, snd_cap_h, 0);

  // VC-02 capsule pocket, open at the back — the Ø3.2 port is the capsule's front stop
  translate([vc_cap_pos[0], vc_cap_pos[1], face_t])
    difference() {
      translate([0, 0, -embed]) cylinder(d = vc_cap_d + 4, h = vc_cap_h + 1.2 + embed);
      translate([0, 0, -embed - 1]) cylinder(d = vc_cap_d + 0.3, h = vc_cap_h + 7);
    }
}

module front_shell() {
  difference() {
    union() {
      difference() {
        chamfered_box(0, front_depth, false);
        cavity(face_t, front_depth + 1);
      }
      boss_positions() cylinder(d = boss_od, h = front_depth);
      front_mounts();
    }
    boss_positions() translate([0, 0, face_t]) cylinder(d = boss_pilot, h = front_depth);

    // Recessed screen panel: the 1.3" glass is small, so the panel carries the width
    // and the window sits in the middle of it.
    translate([0, oled_pos[1] + oled_glass_dy, -0.01])
      rrect(panel[0], panel[1], panel_depth + 0.01, panel_r);

    // OLED window, bevelled into the panel floor
    translate([oled_pos[0], oled_pos[1] + oled_glass_dy, -1]) {
      rrect(oled_glass[0], oled_glass[1], face_t + 2, 1.5);
      translate([0, 0, 1 + panel_depth])
        hull() {
          rrect(oled_glass[0] + 2*win_chamf, oled_glass[1] + 2*win_chamf, 0.01, 1.5 + win_chamf);
          translate([0, 0, win_chamf]) rrect(oled_glass[0], oled_glass[1], 0.01, 1.5);
        }
    }

    // Matching grilles: speaker on the right, fallback sound sensor on the left
    translate([spk_pos[0], spk_pos[1], 0]) grille(grille_d, grille_hole, grille_pitch);
    translate([snd_pos[0], snd_pos[1], 0]) grille(grille_d, grille_hole, grille_pitch);

    // two independent mic ports — the docs are explicit that the VC-02 capsule
    // needs its own clear air path, not a shared one with the MAX9814
    translate([mic9814_pos[0], mic9814_pos[1], -1]) cylinder(d = mic_port_d, h = face_t + 2);
    translate([vc_cap_pos[0], vc_cap_pos[1], -1]) cylinder(d = mic_port_d, h = face_t + 2);


  }
}

/* ---------- back shell ---------- */

module back_mounts() {
  z = D - wall;

  translate([pico_pos[0], pico_pos[1], z])
    mirror([0, 0, 1])
      for (x = [-pico_hole_dx/2, pico_hole_dx/2], y = [-pico_hole_dy/2, pico_hole_dy/2])
        translate([x, y, 0]) standoff(pico_soh);

  translate([vc02_pos[0],  vc02_pos[1],  z]) mirror([0,0,1]) board_clips(vc02_pcb,  vc02_soh,  0);
  translate([amp_pos[0],   amp_pos[1],   z]) mirror([0,0,1]) board_clips(amp_pcb,   amp_soh,   0);
  translate([boost_pos[0], boost_pos[1], z]) mirror([0,0,1]) board_clips(boost_pcb, boost_soh, 0);
  translate([div_pos[0],   div_pos[1],   z]) mirror([0,0,1]) board_clips(div_pcb,   div_soh,   0);

  // Battery tray: two side walls and a top wall. No bottom wall — the pack sits
  // against the case's own bottom wall, and a fourth wall would punch through it.
  translate([batt_pos[0], batt_pos[1], z]) mirror([0, 0, 1]) {
    th = batt[2] + embed;
    for (sx = [-1, 1])
      translate([sx * (batt[0]/2 + 3.7), 0, th/2 - embed])
        cube([5, batt[1], th], center = true);
    translate([0, batt[1]/2 + 3.7, th/2 - embed])
      cube([batt[0] + 12, 5, th], center = true);
  }
}

module back_shell() {
  back_z = D - front_depth;
  difference() {
    union() {
      difference() {
        chamfered_box(front_depth, D, true);
        cavity(front_depth - lip_h - 1, D - wall);
      }
      // mating lip
      translate([0, 0, front_depth - lip_h])
        difference() {
          rrect(W - 2*wall - 2*fit_gap, H - 2*wall - 2*fit_gap, lip_h, max(0.5, corner_r - wall));
          translate([0, 0, -1])
            rrect(W - 2*wall - 2*fit_gap - 2*lip_t, H - 2*wall - 2*fit_gap - 2*lip_t,
                  lip_h + 2, max(0.5, corner_r - wall - lip_t));
        }
      boss_positions() translate([0, 0, front_depth]) cylinder(d = boss_od, h = back_z);
      back_mounts();
    }

    // screw: clearance through the column, driver access bored from the back
    boss_positions() {
      translate([0, 0, front_depth - 1]) cylinder(d = screw_clear, h = back_z + 2);
      translate([0, 0, front_depth + 8]) cylinder(d = screw_cbore, h = back_z);
    }

    // Pico micro-USB, right wall — USB reflash must stay possible with the case shut
    translate([W/2 - wall/2 - 0.5, pico_pos[1],
               D - wall - pico_soh - pcb_t - pico_usb[1]/2])
      cube([wall + 4, pico_usb[0], pico_usb[1]], center = true);

    // 134N3P USB-C charge port, left wall
    translate([-W/2 + wall/2 + 0.5, boost_pos[1],
               D - wall - boost_soh - pcb_t - boost_usbc[1]/2])
      cube([wall + 4, boost_usbc[0], boost_usbc[1]], center = true);

    // slide switch, right wall
    translate([W/2 - wall/2 + 0.5, sw_pos_y, D - wall - 8])
      cube([wall + 4, sw_slot[0], sw_slot[1]], center = true);

    // back vents over the VC-02, the largest continuous draw after the Pico
    for (i = [0:2])
      translate([-34 + i*6, 5, D - wall - 1])
        rrect(vent_slot[0], vent_slot[1], wall + 2, 1.4);
  }
}

/* ---------- fit check ---------- */

module block(size, pos, z, col) {
  color(col, 0.75)
    translate([pos[0], pos[1], z]) cube([size[0], size[1], size[2]], center = true);
}

module fit_check() {
  %front_shell();
  %back_shell();
  block([oled_pcb[0], oled_pcb[1], oled_stack_t], oled_pos, face_t + oled_stack_t/2, "SteelBlue");
  color("DimGray", 0.75)
    translate([spk_pos[0], spk_pos[1], face_t + spk_t/2]) cylinder(d = spk_d, h = spk_t, center = true);
  mic_xy = (mic9814_rot % 180 == 0) ? mic9814_pcb : [mic9814_pcb[1], mic9814_pcb[0]];
  block([mic_xy[0], mic_xy[1], pcb_t], mic9814_pos, face_t + mic9814_cap_h + pcb_t/2, "Green");
  block([snd_pcb[0], snd_pcb[1], 8], snd_pos, face_t + snd_cap_h + 4, "Gray");
  color("Olive", 0.75)
    translate([vc_cap_pos[0], vc_cap_pos[1], face_t + vc_cap_h/2]) cylinder(d = vc_cap_d, h = vc_cap_h, center = true);

  block([pico_pcb[0],  pico_pcb[1],  pcb_t], pico_pos,  D - wall - pico_soh  - pcb_t/2, "DarkGreen");
  block([vc02_pcb[0],  vc02_pcb[1],  vc02_stack_t], vc02_pos, D - wall - vc02_soh - vc02_stack_t/2, "Purple");
  block([amp_pcb[0],   amp_pcb[1],   4], amp_pos,   D - wall - amp_soh   - 2, "Teal");
  block([boost_pcb[0], boost_pcb[1], boost_stack_t], boost_pos,
        D - wall - boost_soh - boost_stack_t/2, "Maroon");
  block([div_pcb[0], div_pcb[1], pcb_t], div_pos, D - wall - div_soh - pcb_t/2, "Silver");

  block(batt, batt_pos, D - wall - batt[2]/2, "Orange");
}

/* ---------- output ---------- */

if (part == "front") front_shell();
else if (part == "back") translate([0, 0, -front_depth]) back_shell();
else if (part == "fit") fit_check();
else {
  front_shell();
  translate([0, 0, explode]) back_shell();
}
