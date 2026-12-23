"""Check the component layout in bmo_case.scad for mounts that overlap each other,
the corner screw bosses, or the shell walls. Body count in the STL cannot catch any of
these: two clashing mounts union into one perfectly valid solid.

Envelopes include the clip posts and standoffs, not just the bare PCB outline.
"""

import math
import re
import sys


def parse(path):
    src = open(path, encoding="utf-8").read()
    src = re.sub(r"//[^\n]*", "", src)
    vals = {}
    num = r"-?\d+(?:\.\d+)?"
    for m in re.finditer(rf"^\s*(\w+)\s*=\s*({num})\s*;", src, re.M):
        vals[m.group(1)] = float(m.group(2))
    for m in re.finditer(rf"^\s*(\w+)\s*=\s*\[([^\]]+)\]\s*;", src, re.M):
        parts = [p.strip() for p in m.group(2).split(",")]
        if all(re.fullmatch(num, p) for p in parts):
            vals[m.group(1)] = [float(p) for p in parts]

    # batt is derived from cell_holder in the .scad, so it is not a literal
    if "batt" not in vals and "cell_holder" in vals:
        ch = vals["cell_holder"]
        vals["batt"] = [ch[0], ch[1] * 2, ch[2] * 2]
    return vals


CLIP = 3.8   # post reach beyond the board edge
STAND = 3.0  # standoff reach beyond its hole centre


def main(path):
    v = parse(path)
    W, H, wall, cr = v["W"], v["H"], v["wall"], v["corner_r"]
    boss_r = v["boss_od"] / 2

    def rect(name, pos, size, pad):
        return (name, pos[0], pos[1], size[0] / 2 + pad, size[1] / 2 + pad)

    def span(name, x0, x1, cy, hy):
        return (name, (x0 + x1) / 2, cy, (x1 - x0) / 2, hy)

    front = [
        rect("OLED", v["oled_pos"],
             [max(v["oled_pcb"][0], v["oled_hole_dx"] + 2 * STAND),
              max(v["oled_pcb"][1], v["oled_hole_dy"] + 2 * STAND)], 0),
        rect("speaker", v["spk_pos"], [v["spk_d"] + 5, v["spk_d"] + 5], 0),
        rect("MAX9814", v["mic9814_pos"],
             v["mic9814_pcb"][::-1] if v["mic9814_rot"] % 180 else v["mic9814_pcb"], CLIP),
        rect("VC02 capsule", v["vc_cap_pos"], [v["vc_cap_d"] + 4] * 2, 0),
        rect("sound sensor", v["snd_pos"], v["snd_pcb"], CLIP),
        # press-fit control sockets: the cap sets the visible footprint, which is
        # what must stay clear of the screen panel and the grilles
        rect("D-pad", v["dpad_pos"], [v["dpad_span"]] * 2, 0),
        rect("button A", v["btn_a_pos"], [v["btn_d"]] * 2, 0),
        rect("button B", v["btn_b_pos"], [v["btn_d"]] * 2, 0),
        rect("triangle", v["tri_pos"], [v["tri_span"] * 2 / 3**0.5] * 2, 0),
        rect("screen panel", [0, v["oled_pos"][1]], v["panel"], 0),
    ]
    back = [
        rect("Pico", v["pico_pos"],
             [max(v["pico_pcb"][0], v["pico_hole_dx"] + 2 * STAND),
              max(v["pico_pcb"][1], v["pico_hole_dy"] + 2 * STAND)], 0),
        rect("VC-02-Kit", v["vc02_pos"], v["vc02_pcb"], CLIP),
        rect("MAX98357", v["amp_pos"], v["amp_pcb"], CLIP),
        # no clip on the USB-C edge, so that side reaches only to the board edge
        span("134N3P", v["boost_pos"][0] - v["boost_pcb"][0] / 2,
             v["boost_pos"][0] + v["boost_pcb"][0] / 2 + CLIP,
             v["boost_pos"][1], v["boost_pcb"][1] / 2 + CLIP),
        rect("divider pcb", v["div_pos"], v["div_pcb"], CLIP),
        # tray walls are on +Y and both sides only; the case's bottom wall is the fourth
        ("battery tray", v["batt_pos"][0], v["batt_pos"][1] + 3.1,
         v["batt"][0] / 2 + 6.2, v["batt"][1] / 2 + 3.1),
    ]

    bosses = [(sx * (W / 2 - cr), sy * (H / 2 - cr)) for sx in (-1, 1) for sy in (-1, 1)]
    # the screen sits inside its surround by design
    allowed = {frozenset(("OLED", "screen panel"))}
    bad = 0

    def report(msg):
        nonlocal bad
        bad += 1
        print("  FAIL " + msg)

    for shell, items in (("front", front), ("back", back)):
        print(f"[{shell}]")
        for i, a in enumerate(items):
            for b in items[i + 1:]:
                ox = (a[3] + b[3]) - abs(a[1] - b[1])
                oy = (a[4] + b[4]) - abs(a[2] - b[2])
                if ox > 0 and oy > 0 and frozenset((a[0], b[0])) not in allowed:
                    report(f"{a[0]} overlaps {b[0]} by {min(ox, oy):.1f} mm")

        for a in items:
            if abs(a[1]) + a[3] > W / 2 - wall + 0.01:
                report(f"{a[0]} exceeds the side wall by "
                       f"{abs(a[1]) + a[3] - (W / 2 - wall):.1f} mm")
            if abs(a[2]) + a[4] > H / 2 - wall + 0.01:
                report(f"{a[0]} exceeds the top/bottom wall by "
                       f"{abs(a[2]) + a[4] - (H / 2 - wall):.1f} mm")

            for bx, by in bosses:
                dx = max(abs(a[1] - bx) - a[3], 0)
                dy = max(abs(a[2] - by) - a[4], 0)
                if math.hypot(dx, dy) < boss_r:
                    report(f"{a[0]} clashes with the screw boss at "
                           f"({bx:.0f}, {by:.0f}) by {boss_r - math.hypot(dx, dy):.1f} mm")

    # A plug only mates if its metal shell spans the wall and the gap behind it.
    # Shell lengths: micro-USB ~7.0, USB-C ~6.5. Opening must also pass the plug's
    # overmoulded housing (~11 x 6.5 micro, ~12 x 7 USB-C).
    print("\n[connectors]")
    for name, pos, board_w, shell, housing, opening, edge in (
        ("Pico micro-USB", v["pico_pos"], v["pico_pcb"][0], 7.0, (11.0, 6.5),
         v["pico_usb"], W / 2),
        ("134N3P USB-C", v["boost_pos"], v["boost_pcb"][0], 6.5, (12.0, 7.0),
         v["boost_usbc"], -W / 2),
    ):
        board_edge = abs(pos[0]) + board_w / 2
        reach = (abs(edge) - board_edge)          # outer wall surface to board edge
        if reach > shell:
            report(f"{name}: socket sits {reach:.1f} mm behind the outer wall but the "
                   f"plug shell is only {shell} mm - a cable cannot reach")
        else:
            print(f"  ok {name}: {reach:.1f} mm to reach, {shell} mm shell")
        if opening[0] < housing[0] or opening[1] < housing[1]:
            report(f"{name}: opening {opening[0]} x {opening[1]} is smaller than the "
                   f"plug housing {housing[0]} x {housing[1]}")

    print("\nOK - no clashes" if not bad else f"\n{bad} problem(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "bmo_case.scad"))
