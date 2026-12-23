"""Report disjoint bodies in a binary STL, so a detached mount shows up as its own
bounding box instead of as an unexplained CGAL volume count."""

import struct
import sys


def load(path):
    with open(path, "rb") as fh:
        data = fh.read()

    if data[:5] == b"solid" and len(data) >= 84:
        (n,) = struct.unpack_from("<I", data, 80)
        if 84 + n * 50 != len(data):
            return load_ascii(data)
    elif data[:5] == b"solid":
        return load_ascii(data)

    (n,) = struct.unpack_from("<I", data, 80)
    tris = []
    for i in range(n):
        off = 84 + i * 50 + 12
        v = struct.unpack_from("<9f", data, off)
        tris.append((v[0:3], v[3:6], v[6:9]))
    return tris


def load_ascii(data):
    tris, cur = [], []
    for line in data.decode("ascii", "replace").splitlines():
        line = line.strip()
        if line.startswith("vertex "):
            cur.append(tuple(float(x) for x in line.split()[1:4]))
            if len(cur) == 3:
                tris.append(tuple(cur))
                cur = []
    return tris


def main(path):
    tris = load(path)
    key = lambda p: (round(p[0], 3), round(p[1], 3), round(p[2], 3))

    parent = list(range(len(tris)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    def union(a, b):
        ra, rb = find(a), find(b)
        if ra != rb:
            parent[rb] = ra

    seen = {}
    for i, tri in enumerate(tris):
        for p in tri:
            k = key(p)
            if k in seen:
                union(seen[k], i)
            else:
                seen[k] = i

    groups = {}
    for i in range(len(tris)):
        groups.setdefault(find(i), []).append(i)

    print(f"{path}: {len(tris)} triangles, {len(groups)} bodies")
    rows = []
    for idxs in groups.values():
        pts = [p for i in idxs for p in tris[i]]
        lo = [min(p[a] for p in pts) for a in range(3)]
        hi = [max(p[a] for p in pts) for a in range(3)]
        vol = (hi[0] - lo[0]) * (hi[1] - lo[1]) * (hi[2] - lo[2])
        rows.append((vol, len(idxs), lo, hi))
    for vol, n, lo, hi in sorted(rows, reverse=True):
        f = lambda v: "[" + ", ".join(f"{x:7.2f}" for x in v) + "]"
        print(f"  {n:6d} tris  bbox {f(lo)} .. {f(hi)}")


if __name__ == "__main__":
    main(sys.argv[1])
