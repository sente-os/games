#!/usr/bin/env python3
"""The player's icons, package/src/Icons.h: Gravity UI's, the set
solidtype uses, as paths a BShape draws at any size. Fetches @gravity-ui/icons
from npm, checks it, and turns each SVG's path into moves, lines and cubic
Béziers in its 16 by 16 box. Writes the set's licence beside the player's data,
data/icons.txt. Run on the Mac when an icon changes: python3 scripts/icons.py
"""
import hashlib
import io
import math
import os
import re
import tarfile
import urllib.request

VERSION = "2.22.0"
URL = f"https://registry.npmjs.org/@gravity-ui/icons/-/icons-{VERSION}.tgz"
SHA256 = "ecdedf6a817b551cf0aba8f6cb3dffe1bf712c076c81ea081d6dc9e31260ff2a"

# The player's name for each, and Gravity's.
ICONS = [
    ("Power", "power"), ("Pause", "pause-fill"), ("Play", "play-fill"),
    ("Reset", "arrow-rotate-left"), ("States", "floppy-disk"),
    ("Settings", "gear"), ("VolumeLow", "volume-low"), ("Volume", "volume"),
    ("FullScreen", "chevrons-expand-up-right"),
    ("Window", "chevrons-collapse-up-right"), ("Menu", "caret-down"),
]

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..",
                    "package", "src")


def tokens(d):
    for match in re.finditer(r"[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?", d):
        yield match.group()


def arc(x1, y1, rx, ry, phi, large, sweep, x2, y2):
    """SVG's arc from (x1, y1) to (x2, y2) as cubic Béziers, a quarter
    turn or less each: (c1, c2, end) triples."""
    if rx == 0 or ry == 0:
        return [((x1, y1), (x2, y2), (x2, y2))]
    rx, ry = abs(rx), abs(ry)
    cos, sin = math.cos(math.radians(phi)), math.sin(math.radians(phi))
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    x1p, y1p = cos * dx + sin * dy, -sin * dx + cos * dy
    scale = x1p ** 2 / rx ** 2 + y1p ** 2 / ry ** 2
    if scale > 1:
        rx, ry = rx * math.sqrt(scale), ry * math.sqrt(scale)
    num = rx ** 2 * ry ** 2 - rx ** 2 * y1p ** 2 - ry ** 2 * x1p ** 2
    den = rx ** 2 * y1p ** 2 + ry ** 2 * x1p ** 2
    k = math.sqrt(max(0, num / den)) * (-1 if large == sweep else 1)
    cxp, cyp = k * rx * y1p / ry, -k * ry * x1p / rx
    cx = cos * cxp - sin * cyp + (x1 + x2) / 2
    cy = sin * cxp + cos * cyp + (y1 + y2) / 2

    def angle(ux, uy, vx, vy):
        return math.atan2(ux * vy - uy * vx, ux * vx + uy * vy)

    start = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
    delta = angle((x1p - cxp) / rx, (y1p - cyp) / ry,
                  (-x1p - cxp) / rx, (-y1p - cyp) / ry)
    if not sweep and delta > 0:
        delta -= 2 * math.pi
    elif sweep and delta < 0:
        delta += 2 * math.pi
    count = max(1, math.ceil(abs(delta) / (math.pi / 2) - 1e-9))
    step = delta / count
    t = 4 / 3 * math.tan(step / 4)

    def point(a, along=0):
        ex = math.cos(a) * rx - along * math.sin(a) * rx
        ey = math.sin(a) * ry + along * math.cos(a) * ry
        return (cx + cos * ex - sin * ey, cy + sin * ex + cos * ey)

    curves = []
    for i in range(count):
        a1, a2 = start + i * step, start + (i + 1) * step
        p1 = point(a1)
        c1 = (p1[0] + t * (-math.sin(a1) * rx * cos - math.cos(a1) * ry * sin),
              p1[1] + t * (-math.sin(a1) * rx * sin + math.cos(a1) * ry * cos))
        p2 = point(a2)
        c2 = (p2[0] - t * (-math.sin(a2) * rx * cos - math.cos(a2) * ry * sin),
              p2[1] - t * (-math.sin(a2) * rx * sin + math.cos(a2) * ry * cos))
        curves.append((c1, c2, p2))
    curves[-1] = (curves[-1][0], curves[-1][1], (x2, y2))
    return curves


def ops(d):
    """An SVG path as ('M', x, y), ('L', x, y), ('C', 6 numbers), ('Z',)."""
    out = []
    items = list(tokens(d))
    i, command = 0, None
    x = y = sx = sy = 0.0
    last_control = None  # the last curve's second control point, for S

    def number():
        nonlocal i
        i += 1
        return float(items[i - 1])

    while i < len(items):
        if items[i].isalpha():
            command = items[i]
            i += 1
            if command in "Zz":
                out.append(("Z",))
                x, y = sx, sy
                last_control = None
                continue
        relative = command.islower()
        c = command.upper()
        ox, oy = (x, y) if relative else (0, 0)
        if c == "M":
            x, y = ox + number(), oy + number()
            sx, sy = x, y
            out.append(("M", x, y))
            command = "l" if relative else "L"
            last_control = None
        elif c == "L":
            x, y = ox + number(), oy + number()
            out.append(("L", x, y))
            last_control = None
        elif c == "H":
            x = ox + number()
            out.append(("L", x, y))
            last_control = None
        elif c == "V":
            y = oy + number()
            out.append(("L", x, y))
            last_control = None
        elif c in "CS":
            if c == "C":
                c1 = (ox + number(), oy + number())
            else:
                c1 = ((2 * x - last_control[0], 2 * y - last_control[1])
                      if last_control else (x, y))
            c2 = (ox + number(), oy + number())
            x, y = ox + number(), oy + number()
            out.append(("C", *c1, *c2, x, y))
            last_control = c2
        elif c == "Q":
            q = (ox + number(), oy + number())
            ex, ey = ox + number(), oy + number()
            out.append(("C", x + 2 / 3 * (q[0] - x), y + 2 / 3 * (q[1] - y),
                        ex + 2 / 3 * (q[0] - ex), ey + 2 / 3 * (q[1] - ey),
                        ex, ey))
            x, y = ex, ey
            last_control = None
        elif c == "A":
            rx, ry, phi = number(), number(), number()
            large, sweep = number(), number()
            ex, ey = ox + number(), oy + number()
            for c1, c2, end in arc(x, y, rx, ry, phi, large, sweep, ex, ey):
                out.append(("C", *c1, *c2, *end))
            x, y = ex, ey
            last_control = None
        else:
            raise ValueError(f"path command {command}")
    return out


def main():
    data = urllib.request.urlopen(URL).read()
    if hashlib.sha256(data).hexdigest() != SHA256:
        raise SystemExit(f"{URL}: not the SHA-256 expected")
    archive = tarfile.open(fileobj=io.BytesIO(data))

    def read(name):
        return archive.extractfile(f"package/{name}").read().decode()

    header = [
        f"// Gravity UI's icons, from @gravity-ui/icons {VERSION}, MIT,",
        "// Copyright (c) 2022 YANDEX LLC: each a path in a 16 by 16 box.",
        "// Generated by scripts/icons.py; never edited by hand.",
        "#pragma once",
        "",
        "struct IconOp {",
        "\tchar op;  // M, L, C or Z",
        "\tfloat p[6];",
        "};",
        "",
        "struct Icon {",
        "\tconst IconOp* ops;",
        "\tint count;",
        "\tbool evenOdd;  // its fill rule; else non-zero",
        "};",
    ]
    for name, gravity in ICONS:
        svg = read(f"svgs/{gravity}.svg")
        # The icon's own paths: not a clipPath's in its defs.
        body = re.sub(r"<defs>.*?</defs>", "", svg, flags=re.S)
        paths = re.findall(r"<path([^>]*)/>", body)
        even = all('fill-rule="evenodd"' in p for p in paths)
        lines = []
        for attributes in paths:
            d = re.search(r'\sd="([^"]*)"', attributes).group(1)
            for op in ops(d):
                numbers = ", ".join(f"{v:.3f}f" for v in op[1:])
                lines.append(f"\t{{ '{op[0]}', {{ {numbers} }} }},")
        header += ["", f"// {gravity}.svg",
                   f"static const IconOp k{name}Ops[] = {{", *lines, "};",
                   f"static const Icon kIcon{name} = {{ k{name}Ops,",
                   f"\tsizeof(k{name}Ops) / sizeof(IconOp), "
                   f"{'true' if even else 'false'} }};"]
    with open(os.path.join(ROOT, "Icons.h"), "w") as out:
        out.write("\n".join(header) + "\n")
    with open(os.path.join(ROOT, "data", "icons.txt"), "w") as out:
        out.write(f"The player's icons are Gravity UI's, @gravity-ui/icons "
                  f"{VERSION}, under its licence:\n\n" + read("LICENSE"))
    print("src/Icons.h", "src/data/icons.txt")


main()
