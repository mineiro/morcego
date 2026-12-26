#!/usr/bin/env python3
"""Makes native/earth.c, the map under the aircraft, from Natural Earth (public domain).

Get these from https://github.com/nvkelso/natural-earth-vector/tree/master/geojson, put them in a
folder, and run `tools/earth.py that-folder`. `earth.blood` says what the bytes mean.
"""
import base64
import json
import pathlib
import struct
import sys

# How far each may be simplified, in steps.
LINES = {"ne_10m_coastline": 0.9, "ne_10m_admin_0_boundary_lines_land": 0.9, "ne_10m_admin_1_states_provinces_lines": 1.6}
STEP = 100  # to a degree, about 1.1 km each


def simplified(points, off):
    """Leaves out points that are closer than `off` to the line without them."""
    keep = {0, len(points) - 1}
    todo = [(0, len(points) - 1)]
    while todo:
        a, b = todo.pop()
        (ax, ay), (bx, by) = points[a], points[b]
        dx, dy = bx - ax, by - ay
        long = dx * dx + dy * dy
        worst, at = off * off, None
        for i in range(a + 1, b):
            px, py = points[i][0] - ax, points[i][1] - ay
            t = max(0, min(1, (px * dx + py * dy) / long)) if long else 0
            gap = (px - t * dx) ** 2 + (py - t * dy) ** 2
            if gap > worst:
                worst, at = gap, i
        if at is not None:
            keep.add(at)
            todo += [(a, at), (at, b)]
    return [points[i] for i in sorted(keep)]


def lines(features, off):
    out = b""
    for f in features:
        g = f["geometry"]
        if not g:
            continue
        for part in [g["coordinates"]] if g["type"] == "LineString" else g["coordinates"]:
            points = simplified([(x * STEP, y * STEP) for x, y, *_ in part], off)
            points = [(round(x), round(y)) for x, y in points]
            points = [p for i, p in enumerate(points) if i == 0 or p != points[i - 1]]
            if len(points) < 2:
                continue
            out += struct.pack("<Hhh", len(points), *points[0])
            for (ax, ay), (bx, by) in zip(points, points[1:]):
                dx, dy = bx - ax, by - ay
                out += struct.pack("<bb", dx, dy) if max(abs(dx), abs(dy)) <= 127 else struct.pack("<bhh", -128, bx, by)
    return out


def places(rows):
    out = b""
    for x, y, rank, name in rows:
        name = name.encode()
        out += struct.pack("<hhBB", round(x * STEP), round(y * STEP), rank, len(name)) + name
    return out


def main(folder):
    def load(name):
        return json.loads((folder / f"{name}.json").read_text())["features"]

    parts = [lines(load(n), off) for n, off in LINES.items()]
    towns = sorted((f["properties"]["scalerank"], -f["properties"]["pop_max"], *f["geometry"]["coordinates"], f["properties"]["name"]) for f in load("ne_10m_populated_places_simple"))
    parts.append(places((x, y, rank, name) for rank, _, x, y, name in towns))
    fields = sorted((f["properties"]["scalerank"], *f["geometry"]["coordinates"][:2], f["properties"]["iata_code"]) for f in load("ne_10m_airports") if f["properties"]["iata_code"])
    parts.append(places((x, y, rank, name) for rank, x, y, name in fields))
    print([len(p) for p in parts], file=sys.stderr)
    text = "/* The map under the aircraft. Made by tools/earth.py from Natural Earth, which is in the public domain. */\n\n"
    text += "static const char *const parts[] = {\n"
    for p in parts:
        b = base64.b64encode(p).decode()
        text += "".join(f'"{b[i:i + 160]}"\n' for i in range(0, len(b), 160)) + ",\n"
    text += "};\n\nconst char *morcego_earth(unsigned part) { return part < sizeof parts / sizeof *parts ? parts[part] : \"\"; }\n"
    pathlib.Path(__file__).parent.parent.joinpath("native/earth.c").write_text(text)


main(pathlib.Path(sys.argv[1]))
