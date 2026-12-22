#!/usr/bin/env python3
"""Draws placeholder art for every image the catalog needs, as vector PDFs in an asset catalog.

Usage:
  python3 scripts/make-placeholder-art.py <catalog.json> <Art.xcassets>            (or `make placeholder-art`)
  python3 scripts/make-placeholder-art.py <catalog.json> <Art.xcassets> --check    also check region coverage
  python3 scripts/make-placeholder-art.py <catalog.json> <Art.xcassets> --preview <folder>
                                                                                    also write PNG previews

Standard library only; `--check` and `--preview` also need `pdftoppm` (poppler). The output is byte-for-byte
the same on every run.

What it draws (SPEC-rendering §2.7, ADR 0011):
- For each part: line art, shading and one mask per region, on the shared square artboard, with the regions
  tiling the silhouette exactly and the line art tracing the silhouette and every region border. Bodies get
  one set per pose. Parts the script doesn't know get a generic shape, so new catalog entries always have art.
- Thumbnails, color pots, pattern tiles, stickers, scenes and their thumbnails, shine icons and avatars.

The parts it knows are designed together with the geometry in the app's catalog.json (anchors, attach points,
pose transforms). `check_catalog_geometry` fails if the catalog's numbers differ from the ones below.

It never touches an image set it didn't make: every set it writes says "make-placeholder-art" as its author in
Contents.json, and a set without that mark is final art and is left alone.
"""

import json
import math
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

AUTHOR = "make-placeholder-art"
ARTBOARD = 1024          # PDF units of a part's artboard (PDF §6: 1024 × 1024)
LINE_WIDTH = 0.014       # outline width, fraction of the artboard
LINE_COLOR = (0.10, 0.09, 0.16)
MASK_COLOR = (0, 0, 0)
SHADING_GRAY = 0.45
K = 0.5522847498         # Bézier handle length for quarter circles

# ---------------------------------------------------------------------------------------------------------------
# Geometry: shapes are lists of subpaths; a subpath is a list of commands in artboard fractions, y down.
#   ("M", x, y), ("L", x, y), ("C", x1, y1, x2, y2, x, y), ("Z",)
# All closed shapes are built counterclockwise on screen, so unions fill correctly with the nonzero rule.
# ---------------------------------------------------------------------------------------------------------------


class Affine:
    """x' = a·x + c·y + tx, y' = b·x + d·y + ty (the same convention as AlebrijeCore's Affine2D)."""

    def __init__(self, a=1.0, b=0.0, c=0.0, d=1.0, tx=0.0, ty=0.0):
        self.a, self.b, self.c, self.d, self.tx, self.ty = a, b, c, d, tx, ty

    def apply(self, x, y):
        return (self.a * x + self.c * y + self.tx, self.b * x + self.d * y + self.ty)

    def then(self, other):
        """This transform followed by `other` (Affine2D.concatenating)."""
        return Affine(
            self.a * other.a + self.b * other.c,
            self.a * other.b + self.b * other.d,
            self.c * other.a + self.d * other.c,
            self.c * other.b + self.d * other.d,
            self.tx * other.a + self.ty * other.c + other.tx,
            self.tx * other.b + self.ty * other.d + other.ty,
        )

    @staticmethod
    def rotation(angle, around=(0.0, 0.0)):
        cos, sin = math.cos(angle), math.sin(angle)
        px, py = around
        return (Affine(tx=-px, ty=-py)
                .then(Affine(cos, sin, -sin, cos))
                .then(Affine(tx=px, ty=py)))

    @staticmethod
    def translation(x, y):
        return Affine(tx=x, ty=y)

    def as_list(self):
        return [round(v, 4) for v in (self.a, self.b, self.c, self.d, self.tx, self.ty)]


IDENTITY = Affine()


def transform_shape(shape, t):
    result = []
    for sub in shape:
        new = []
        for cmd in sub:
            if cmd[0] in ("M", "L"):
                new.append((cmd[0],) + t.apply(cmd[1], cmd[2]))
            elif cmd[0] == "C":
                new.append(("C",) + t.apply(cmd[1], cmd[2]) + t.apply(cmd[3], cmd[4]) + t.apply(cmd[5], cmd[6]))
            else:
                new.append(cmd)
        result.append(new)
    return result


def ellipse(cx, cy, rx, ry, angle=0.0):
    # Four Bézier quarters, counterclockwise on screen (y down): right → top → left → bottom.
    pts = [(cx + rx, cy), (cx, cy - ry), (cx - rx, cy), (cx, cy + ry)]
    handles = [
        ((cx + rx, cy - K * ry), (cx + K * rx, cy - ry)),
        ((cx - K * rx, cy - ry), (cx - rx, cy - K * ry)),
        ((cx - rx, cy + K * ry), (cx - K * rx, cy + ry)),
        ((cx + K * rx, cy + ry), (cx + rx, cy + K * ry)),
    ]
    sub = [("M",) + pts[0]]
    for i in range(4):
        (h1, h2), end = handles[i], pts[(i + 1) % 4]
        sub.append(("C",) + h1 + h2 + end)
    sub.append(("Z",))
    shape = [sub]
    return transform_shape(shape, Affine.rotation(angle, (cx, cy))) if angle else shape


def circle(cx, cy, r):
    return ellipse(cx, cy, r, r)


def polygon(points):
    # Shoelace area with y down: negative means counterclockwise on screen.
    area = sum(x1 * y2 - x2 * y1 for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]))
    if area > 0:
        points = list(reversed(points))
    return [[("M",) + points[0]] + [("L",) + p for p in points[1:]] + [("Z",)]]


def capsule(x1, y1, x2, y2, width):
    """A stick with round ends from (x1, y1) to (x2, y2)."""
    angle = math.atan2(y2 - y1, x2 - x1)
    length = math.hypot(x2 - x1, y2 - y1)
    r = width / 2
    # Built along +x from the origin, then turned and moved.
    sub = [
        ("M", 0.0, r), ("L", length, r),
        ("C", length + K * r, r, length + r, K * r, length + r, 0.0),
        ("C", length + r, -K * r, length + K * r, -r, length, -r),
        ("L", 0.0, -r),
        ("C", -K * r, -r, -r, -K * r, -r, 0.0),
        ("C", -r, K * r, -K * r, r, 0.0, r),
        ("Z",),
    ]
    t = Affine.rotation(angle).then(Affine.translation(x1, y1))
    shape = transform_shape([sub], t)
    return shape


def tapered(centerline, widths):
    """A polygon around a centerline whose half-width changes along it."""
    left, right = [], []
    for i, ((x, y), w) in enumerate(zip(centerline, widths)):
        x0, y0 = centerline[max(i - 1, 0)]
        x1, y1 = centerline[min(i + 1, len(centerline) - 1)]
        dx, dy = x1 - x0, y1 - y0
        n = math.hypot(dx, dy) or 1
        nx, ny = -dy / n, dx / n
        left.append((x + nx * w / 2, y + ny * w / 2))
        right.append((x - nx * w / 2, y - ny * w / 2))
    return polygon(left + list(reversed(right)))


def union(*shapes):
    return [sub for shape in shapes for sub in shape]


def star(cx, cy, outer, inner, points=5, angle=-math.pi / 2):
    pts = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = angle - i * math.pi / points
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return polygon(pts)


# ---------------------------------------------------------------------------------------------------------------
# PDF writing
# ---------------------------------------------------------------------------------------------------------------


def num(v):
    text = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if text in ("-0", "") else text


class Canvas:
    """Collects PDF drawing operators for one page of `width` × `height` units, with fractions y-down."""

    def __init__(self, width=ARTBOARD, height=ARTBOARD):
        self.width, self.height = width, height
        self.ops = []

    def point(self, x, y):
        return f"{num(x * self.width)} {num((1 - y) * self.height)}"

    def path(self, shape):
        for sub in shape:
            for cmd in sub:
                if cmd[0] == "M":
                    self.ops.append(f"{self.point(cmd[1], cmd[2])} m")
                elif cmd[0] == "L":
                    self.ops.append(f"{self.point(cmd[1], cmd[2])} l")
                elif cmd[0] == "C":
                    self.ops.append(
                        f"{self.point(cmd[1], cmd[2])} {self.point(cmd[3], cmd[4])} {self.point(cmd[5], cmd[6])} c")
                else:
                    self.ops.append("h")

    def color(self, rgb):
        self.ops.append(f"{num(rgb[0])} {num(rgb[1])} {num(rgb[2])} rg {num(rgb[0])} {num(rgb[1])} {num(rgb[2])} RG")

    def fill(self, shape, rgb):
        self.color(rgb)
        self.path(shape)
        self.ops.append("f")

    def region(self, fill, rgb, within=(), minus=()):
        """Fills `fill`, clipped to the inside of each shape in `within` and the outside of each in `minus`."""
        self.ops.append("q")
        for shape in within:
            self.path(shape)
            self.ops.append("W n")
        for shape in minus:
            self.outside(shape)
        self.fill(fill, rgb)
        self.ops.append("Q")

    def outside(self, shape):
        # A rectangle much larger than the page plus the shape, clipped even-odd: everything but the shape.
        big = polygon([(-2, -2), (3, -2), (3, 3), (-2, 3)])
        self.path(big)
        self.path(shape)
        self.ops.append("W* n")

    def stroke(self, shape, rgb, width=LINE_WIDTH, within=(), minus=()):
        self.ops.append("q")
        for clip in within:
            self.path(clip)
            self.ops.append("W n")
        for clip in minus:
            self.outside(clip)
        self.color(rgb)
        self.ops.append(f"{num(width * min(self.width, self.height))} w 1 J 1 j")
        self.path(shape)
        self.ops.append("S Q")

    def outline(self, shapes, rgb, width=LINE_WIDTH):
        """Strokes only the outer border of the union of `shapes`."""
        for i, shape in enumerate(shapes):
            others = [s for j, s in enumerate(shapes) if j != i]
            self.stroke(shape, rgb, width, minus=others)

    def pdf(self):
        content = "\n".join(self.ops).encode("ascii")
        objects = [
            b"<< /Type /Catalog /Pages 2 0 R >>",
            b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            (f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {num(self.width)} {num(self.height)}] "
             f"/Contents 4 0 R /Resources << >> >>").encode("ascii"),
            b"<< /Length " + str(len(content)).encode("ascii") + b" >>\nstream\n" + content + b"\nendstream",
        ]
        out = bytearray(b"%PDF-1.4\n")
        offsets = []
        for i, body in enumerate(objects, start=1):
            offsets.append(len(out))
            out += f"{i} 0 obj\n".encode("ascii") + body + b"\nendobj\n"
        xref = len(out)
        out += f"xref\n0 {len(objects) + 1}\n0000000000 65535 f \n".encode("ascii")
        for offset in offsets:
            out += f"{offset:010d} 00000 n \n".encode("ascii")
        out += f"trailer\n<< /Size {len(objects) + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n".encode("ascii")
        return bytes(out)


# ---------------------------------------------------------------------------------------------------------------
# Parts. Each part is described by:
#   regions:    {name: (fill shapes, within, minus)} — tile the silhouette exactly
#   silhouette: [shapes] whose union is the part
#   borders:    [(shape, within)] inner lines between regions
#   details:    [shapes] filled with the line color (eyes, nose)
#   shade:      (shape, minus) the shadow, inside the silhouette
# ---------------------------------------------------------------------------------------------------------------


class Part:
    def __init__(self, regions, silhouette, borders=(), details=(), shade=None):
        self.regions, self.silhouette = regions, silhouette
        self.borders, self.details, self.shade = list(borders), list(details), shade

    def transformed(self, t):
        def tx(shapes):
            return [transform_shape(s, t) for s in shapes]
        return Part(
            {name: (transform_shape(f, t), tx(w), tx(m)) for name, (f, w, m) in self.regions.items()},
            tx(self.silhouette),
            [(transform_shape(s, t), tx(w)) for s, w in self.borders],
            tx(self.details),
            (transform_shape(self.shade[0], t), tx(self.shade[1])) if self.shade else None,
        )

    def merged(self, other):
        regions = dict(self.regions)
        for name, value in other.regions.items():
            regions[name] = value
        return Part(regions, self.silhouette + other.silhouette, self.borders + other.borders,
                    self.details + other.details, self.shade or other.shade)


# Geometry shared with catalog.json. Keep the two in sync; the script checks it.
GEOMETRY = {
    "head_jaguar": {"attach": [0.5, 0.84]},
    "head_xolo": {"attach": [0.5, 0.84]},
    "wings_monarca": {"attach": [0.5, 0.72], "pivot": [0.5, 0.72]},
    "tail_dragon": {"attach": [0.88, 0.5], "pivot": [0.88, 0.5]},
}

FELINO_ANCHORS = {"head": (0.70, 0.43), "wings": (0.42, 0.47), "tail": (0.22, 0.58)}
AVE_ANCHORS = {"head": (0.60, 0.42), "wings": (0.44, 0.47), "tail": (0.30, 0.55)}

FELINO_POSES = {
    "standing": IDENTITY,
    "sitting": Affine.rotation(-0.2, (0.30, 0.66)).then(Affine.translation(0.03, 0.06)),
    "flying": Affine.rotation(-0.08, (0.45, 0.58)),
}
AVE_POSES = {
    "standing": IDENTITY,
    "sitting": Affine.translation(0.0, 0.05),
    "flying": Affine.rotation(-0.12, (0.46, 0.56)),
}
POSE_ATTACHMENTS = {
    ("body_felino", "sitting"): {"tail": {"rotation": -0.4}},
}


def head_jaguar():
    head = circle(0.5, 0.67, 0.19)
    ears = union(polygon([(0.36, 0.56), (0.34, 0.45), (0.45, 0.50)]),
                 polygon([(0.55, 0.50), (0.66, 0.45), (0.64, 0.56)]))
    muzzle = ellipse(0.6, 0.75, 0.1, 0.065)
    return Part(
        regions={
            "base": (head, [], [muzzle]),
            "muzzle": (muzzle, [head], []),
            "ears": (ears, [], [head]),
        },
        silhouette=[head, ears],
        borders=[(muzzle, [head]), (head, [ears])],
        details=[circle(0.52, 0.62, 0.022), circle(0.64, 0.62, 0.022),
                 polygon([(0.64, 0.70), (0.70, 0.70), (0.67, 0.735)])],
        shade=(head, [circle(0.47, 0.63, 0.19)]),
    )


def head_xolo():
    head = ellipse(0.5, 0.68, 0.16, 0.18)
    ears = union(polygon([(0.39, 0.58), (0.24, 0.45), (0.45, 0.52)]),
                 polygon([(0.55, 0.52), (0.76, 0.45), (0.61, 0.58)]))
    return Part(
        regions={"base": (head, [], []), "ears": (ears, [], [head])},
        silhouette=[head, ears],
        borders=[(head, [ears])],
        details=[circle(0.53, 0.64, 0.02), circle(0.63, 0.64, 0.02), circle(0.64, 0.74, 0.03)],
        shade=(head, [ellipse(0.47, 0.64, 0.16, 0.18)]),
    )


def wings_monarca():
    upper = ellipse(0.40, 0.48, 0.14, 0.17, -0.5)
    lower = ellipse(0.58, 0.58, 0.09, 0.11, 0.4)
    root = capsule(0.46, 0.55, 0.5, 0.74, 0.05)
    spots = union(circle(0.38, 0.45, 0.04), circle(0.60, 0.57, 0.03))
    wings = union(upper, lower, root)
    return Part(
        regions={"base": (wings, [], [spots]), "spots": (spots, [], [])},
        silhouette=[upper, lower, root],
        borders=[(spots, [])],
        shade=(wings, [ellipse(0.38, 0.45, 0.14, 0.17, -0.5), ellipse(0.56, 0.55, 0.09, 0.11, 0.4)]),
    )


def tail_dragon():
    body = tapered([(0.93, 0.50), (0.84, 0.51), (0.77, 0.48), (0.72, 0.43)], [0.09, 0.075, 0.055, 0.03])
    spade = polygon([(0.745, 0.445), (0.66, 0.40), (0.70, 0.33), (0.725, 0.41)])
    return Part(
        regions={"base": (body, [], [spade]), "tip": (spade, [], [])},
        silhouette=[body, spade],
        borders=[(spade, [body])],
        shade=(body, [tapered([(0.93, 0.48), (0.84, 0.49), (0.77, 0.46), (0.72, 0.41)],
                              [0.09, 0.075, 0.055, 0.03])]),
    )


def felino_torso():
    torso = ellipse(0.45, 0.58, 0.25, 0.14)
    neck = polygon([(0.58, 0.50), (0.69, 0.39), (0.76, 0.45), (0.67, 0.57)])
    belly = ellipse(0.47, 0.67, 0.15, 0.06)
    spots = union(circle(0.33, 0.53, 0.03), circle(0.43, 0.50, 0.025), circle(0.56, 0.54, 0.028))
    trunk = union(torso, neck)
    return Part(
        regions={
            "base": (trunk, [], [belly, spots]),
            "belly": (belly, [torso], []),
            "spots": (spots, [], []),
        },
        silhouette=[torso, neck],
        borders=[(belly, [torso]), (spots, [])],
        shade=(torso, [ellipse(0.43, 0.54, 0.25, 0.14)]),
    )


def legs_part(legs, trunk_shapes):
    """Legs are what sticks out of the trunk; the trunk's edge over them is drawn as a border."""
    return Part(
        regions={"legs": (union(*legs), [], trunk_shapes)},
        silhouette=list(legs),
        borders=[(shape, [union(*legs)]) for shape in trunk_shapes],
    )


def body_felino(pose):
    t = FELINO_POSES[pose]
    torso = felino_torso().transformed(t)
    trunk = torso.silhouette
    if pose == "standing":
        legs = [capsule(x, 0.64, x, 0.85, 0.07) for x in (0.30, 0.38, 0.54, 0.62)]
    elif pose == "sitting":
        haunch = ellipse(0.31, 0.75, 0.11, 0.08)
        fronts = []
        for x in (0.55, 0.63):
            top = t.apply(x, 0.66)
            fronts.append(capsule(top[0], top[1], top[0] + 0.01, 0.85, 0.07))
        legs = [haunch] + fronts
    else:
        legs = []
        for x in (0.30, 0.38, 0.54, 0.62):
            top = t.apply(x, 0.66)
            legs.append(capsule(top[0], top[1], top[0] - 0.12, top[1] + 0.11, 0.065))
    return torso.merged(legs_part(legs, trunk))


def ave_torso():
    torso = ellipse(0.46, 0.56, 0.2, 0.17)
    belly = ellipse(0.51, 0.63, 0.12, 0.08)
    return Part(
        regions={"base": (torso, [], [belly]), "belly": (belly, [torso], [])},
        silhouette=[torso],
        borders=[(belly, [torso])],
        shade=(torso, [ellipse(0.44, 0.53, 0.2, 0.17)]),
    )


def body_ave(pose):
    t = AVE_POSES[pose]
    torso = ave_torso().transformed(t)
    if pose == "standing":
        legs = [capsule(x, 0.70, x, 0.86, 0.035) for x in (0.42, 0.52)] + \
               [capsule(x, 0.86, x + 0.05, 0.86, 0.035) for x in (0.42, 0.52)]
    elif pose == "sitting":
        legs = [capsule(x, 0.74, x + 0.05, 0.80, 0.04) for x in (0.42, 0.52)]
    else:
        legs = []
        for x in (0.42, 0.52):
            top = t.apply(x, 0.70)
            legs.append(capsule(top[0], top[1], top[0] - 0.12, top[1] + 0.06, 0.035))
    return torso.merged(legs_part(legs, torso.silhouette))


def generic_part(slot, regions):
    """A plain shape cut into horizontal bands, for parts this script doesn't know."""
    shapes = {
        "head": circle(0.5, 0.68, 0.17),
        "body": ellipse(0.45, 0.6, 0.22, 0.15),
        "wings": ellipse(0.45, 0.5, 0.13, 0.2),
        "tail": tapered([(0.92, 0.5), (0.75, 0.45)], [0.08, 0.03]),
    }
    shape = shapes[slot]
    n = len(regions)
    bands = {}
    for i, name in enumerate(regions):
        top = -1 if i == 0 else i / n
        bottom = 2 if i == n - 1 else (i + 1) / n
        bands[name] = (polygon([(-1, top), (2, top), (2, bottom), (-1, bottom)]), [shape], [])
    return Part(bands, [shape])


KNOWN_PARTS = {
    "head_jaguar": lambda pose: head_jaguar(),
    "head_xolo": lambda pose: head_xolo(),
    "wings_monarca": lambda pose: wings_monarca(),
    "tail_dragon": lambda pose: tail_dragon(),
    "body_felino": body_felino,
    "body_ave": body_ave,
}


def build_part(part_json, pose):
    known = KNOWN_PARTS.get(part_json["id"])
    part = known(pose) if known else generic_part(part_json["category"], part_json["regions"])
    missing = set(part_json["regions"]) - set(part.regions)
    if missing:
        sys.exit(f"make-placeholder-art: {part_json['id']} has no shape for regions {sorted(missing)}")
    return part


def draw_line_art(part):
    canvas = Canvas()
    canvas.outline(part.silhouette, LINE_COLOR)
    for shape, within in part.borders:
        canvas.stroke(shape, LINE_COLOR, within=within)
    for shape in part.details:
        canvas.fill(shape, LINE_COLOR)
    return canvas


def draw_shading(part):
    canvas = Canvas()
    if part.shade:
        shape, minus = part.shade
        gray = (SHADING_GRAY,) * 3
        canvas.ops.append("q")
        canvas.path(union(*part.silhouette))
        canvas.ops.append("W n")
        canvas.region(shape, gray, minus=minus)
        canvas.ops.append("Q")
    return canvas


def draw_region(part, name):
    canvas = Canvas()
    fill, within, minus = part.regions[name]
    canvas.region(fill, MASK_COLOR, within, minus)
    return canvas


PREVIEW_COLORS = [(0.96, 0.55, 0.10), (0.90, 0.11, 0.48), (0.25, 0.73, 0.71), (0.98, 0.84, 0.25),
                  (0.50, 0.31, 0.75)]


def draw_colored(canvas, part, regions, colors=PREVIEW_COLORS):
    for i, name in enumerate(regions):
        fill, within, minus = part.regions[name]
        canvas.region(fill, colors[i % len(colors)], within, minus)
    for shape, within in part.borders:
        canvas.stroke(shape, LINE_COLOR, within=within)
    canvas.outline(part.silhouette, LINE_COLOR)
    for shape in part.details:
        canvas.fill(shape, LINE_COLOR)


# ---------------------------------------------------------------------------------------------------------------
# Other images
# ---------------------------------------------------------------------------------------------------------------


def hex_rgb(text):
    text = text.lstrip("#")
    return tuple(int(text[i:i + 2], 16) / 255 for i in (0, 2, 4))


def draw_color_pot(rgb):
    canvas = Canvas(512, 512)
    canvas.fill(polygon([(0.22, 0.38), (0.78, 0.38), (0.72, 0.88), (0.28, 0.88)]), (0.75, 0.75, 0.78))
    canvas.fill(ellipse(0.5, 0.38, 0.30, 0.09), (0.55, 0.55, 0.6))
    canvas.fill(ellipse(0.5, 0.38, 0.26, 0.065), rgb)
    canvas.fill(polygon([(0.28, 0.40), (0.40, 0.40), (0.38, 0.62), (0.30, 0.60)]), rgb)
    canvas.stroke(polygon([(0.22, 0.38), (0.78, 0.38), (0.72, 0.88), (0.28, 0.88)]), LINE_COLOR, 0.02)
    return canvas


def draw_pattern(pattern_id):
    canvas = Canvas(512, 512)
    black = (0, 0, 0)
    if "raya" in pattern_id or "stripe" in pattern_id:
        # Diagonal stripes that continue across the tile's edges.
        for i in range(-4, 5):
            o = i / 4
            canvas.fill(polygon([(o, 0), (o + 0.125, 0), (o + 1.125, 1), (o + 1, 1)]), black)
    else:
        # Dots on a grid whose edge dots are cut in halves and quarters, so tiles join seamlessly.
        for gx in range(0, 5):
            for gy in range(0, 5):
                canvas.fill(circle(gx / 4, gy / 4, 0.06), black)
        for gx in range(0, 4):
            for gy in range(0, 4):
                canvas.fill(circle(gx / 4 + 0.125, gy / 4 + 0.125, 0.04), black)
    return canvas


def draw_sticker(sticker_id):
    canvas = Canvas(512, 512)
    if "calaver" in sticker_id:
        skull = union(circle(0.5, 0.44, 0.3), capsule(0.38, 0.72, 0.62, 0.72, 0.16))
        canvas.fill(skull, (0.98, 0.97, 0.93))
        canvas.outline([circle(0.5, 0.44, 0.3), capsule(0.38, 0.72, 0.62, 0.72, 0.16)], LINE_COLOR, 0.025)
        canvas.fill(circle(0.39, 0.46, 0.08), (0.90, 0.11, 0.48))
        canvas.fill(circle(0.61, 0.46, 0.08), (0.25, 0.73, 0.71))
        canvas.fill(polygon([(0.5, 0.56), (0.46, 0.63), (0.54, 0.63)]), LINE_COLOR)
    else:
        petals = [circle(0.5 + 0.24 * math.cos(i * math.pi / 4), 0.5 + 0.24 * math.sin(i * math.pi / 4), 0.16)
                  for i in range(8)]
        canvas.fill(union(*petals), (0.96, 0.55, 0.10))
        canvas.outline(petals, LINE_COLOR, 0.02)
        canvas.fill(circle(0.5, 0.5, 0.15), (0.98, 0.78, 0.15))
    return canvas


def draw_scene(scene_id, width=1613, height=2796):
    canvas = Canvas(width, height)

    def round_dot(x, y, r):  # a circle on a page that isn't square
        return ellipse(x, y, r, r * width / height)

    canvas.fill(polygon([(0, 0), (1, 0), (1, 1), (0, 1)]), (0.10, 0.12, 0.36))
    canvas.fill(round_dot(0.78, 0.12, 0.07), (0.99, 0.93, 0.70))
    for i, (x, y) in enumerate([(0.1, 0.08), (0.3, 0.15), (0.5, 0.05), (0.62, 0.22), (0.9, 0.3), (0.2, 0.3)]):
        canvas.fill(star(x, y, 0.015, 0.006), (0.99, 0.93, 0.70))
    if "panteon" in scene_id:
        canvas.fill(polygon([(0, 0.72), (1, 0.66), (1, 1), (0, 1)]), (0.16, 0.30, 0.22))
        for x in (0.15, 0.45, 0.75):
            canvas.fill(union(polygon([(x, 0.62), (x + 0.14, 0.62), (x + 0.14, 0.8), (x, 0.8)]),
                              round_dot(x + 0.07, 0.62, 0.07)), (0.62, 0.62, 0.66))
    else:
        canvas.fill(polygon([(0, 0.70), (1, 0.70), (1, 1), (0, 1)]), (0.45, 0.22, 0.12))
        canvas.fill(polygon([(0.1, 0.62), (0.9, 0.62), (0.9, 0.70), (0.1, 0.70)]), (0.90, 0.11, 0.48))
        for x in (0.2, 0.4, 0.6, 0.8):
            canvas.fill(round_dot(x, 0.58, 0.05), (0.96, 0.55, 0.10))
            canvas.fill(polygon([(x - 0.012, 0.47), (x + 0.012, 0.47), (x + 0.012, 0.55), (x - 0.012, 0.55)]),
                        (0.98, 0.97, 0.93))
            canvas.fill(ellipse(x, 0.455, 0.012, 0.012), (0.99, 0.78, 0.15))
    return canvas


def draw_avatar(avatar_id):
    canvas = Canvas(512, 512)
    canvas.fill(circle(0.5, 0.5, 0.48), (0.15, 0.17, 0.45))
    if "xolo" in avatar_id:
        part = head_xolo().transformed(Affine(1.6, 0, 0, 1.6, -0.3, -0.62))
        draw_colored(canvas, part, ["base", "ears"], [(0.42, 0.40, 0.46), (0.30, 0.28, 0.34)])
    elif "cempa" in avatar_id:
        sticker = draw_sticker("flor")
        canvas.ops += sticker.ops
    else:
        sticker = draw_sticker("calaverita")
        canvas.ops += sticker.ops
    return canvas


def draw_shine_thumb(shine_id):
    canvas = Canvas(256, 256)
    if shine_id == "gold":
        canvas.fill(circle(0.5, 0.5, 0.4), (0.72, 0.53, 0.04))
        canvas.fill(circle(0.45, 0.45, 0.3), (0.95, 0.76, 0.31))
    elif shine_id == "rainbow":
        for i, rgb in enumerate([(0.90, 0.11, 0.48), (0.96, 0.55, 0.10), (0.98, 0.84, 0.25),
                                 (0.25, 0.73, 0.71), (0.50, 0.31, 0.75)]):
            canvas.fill(circle(0.5, 0.5, 0.45 - i * 0.07), rgb)
    else:
        canvas.fill(star(0.5, 0.5, 0.42, 0.17), (0.99, 0.93, 0.70))
        canvas.stroke(star(0.5, 0.5, 0.42, 0.17), LINE_COLOR, 0.02)
    return canvas


def draw_scene_thumb(scene_id):
    return draw_scene(scene_id, 480, 640)


# ---------------------------------------------------------------------------------------------------------------
# Asset catalog
# ---------------------------------------------------------------------------------------------------------------

FOLDERS = {"head": "heads", "body": "bodies", "wings": "wings", "tail": "tails"}


def contents_json(filename):
    return json.dumps({
        "images": [{"filename": filename, "idiom": "universal"}],
        "info": {"author": AUTHOR, "version": 1},
        "properties": {"preserves-vector-representation": True},
    }, indent=2, sort_keys=True) + "\n"


def folder_contents():
    return json.dumps({"info": {"author": AUTHOR, "version": 1}}, indent=2) + "\n"


class Writer:
    def __init__(self, root):
        self.root = root
        self.written = set()
        self.kept_final = []
        self.changed = 0

    def is_placeholder(self, imageset):
        contents = imageset / "Contents.json"
        if not contents.exists():
            return True
        try:
            return json.loads(contents.read_text())["info"]["author"] == AUTHOR
        except (KeyError, ValueError):
            return False

    def write(self, folder, name, canvas):
        self.written.add(name)
        existing = list(self.root.glob(f"**/{name}.imageset"))
        if existing and not self.is_placeholder(existing[0]):
            self.kept_final.append(name)
            return
        imageset = self.root / folder / f"{name}.imageset"
        for other in existing:
            if other != imageset:
                shutil.rmtree(other)
        imageset.mkdir(parents=True, exist_ok=True)
        folder_json = self.root / folder / "Contents.json"
        if not folder_json.exists():
            folder_json.write_text(folder_contents())
        self.put(imageset / f"{name}.pdf", canvas.pdf())
        self.put(imageset / "Contents.json", contents_json(f"{name}.pdf").encode("utf-8"))

    def put(self, path, data):
        if path.exists() and path.read_bytes() == data:
            return
        path.write_bytes(data)
        self.changed += 1

    def remove_stale(self):
        """Deletes placeholder sets whose name the catalog no longer needs."""
        for imageset in sorted(self.root.glob("**/*.imageset")):
            if imageset.stem not in self.written and self.is_placeholder(imageset):
                shutil.rmtree(imageset)
                self.changed += 1


def pose_asset(part_json, pose):
    if part_json["category"] == "body":
        return part_json["variants"][pose]["asset"]
    return part_json["id"]


def generate(catalog, root):
    root.mkdir(parents=True, exist_ok=True)
    top = root / "Contents.json"
    if not top.exists():
        top.write_text(json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
    writer = Writer(root)
    for part_json in catalog["parts"]:
        folder = FOLDERS[part_json["category"]]
        poses = ["standing", "sitting", "flying"] if part_json["category"] == "body" else ["standing"]
        for pose in poses:
            part = build_part(part_json, pose)
            asset = pose_asset(part_json, pose)
            writer.write(folder, f"{asset}_line", draw_line_art(part))
            writer.write(folder, f"{asset}_shading", draw_shading(part))
            for region in part_json["regions"]:
                writer.write(folder, f"{asset}_{region}", draw_region(part, region))
        thumb = Canvas()
        draw_colored(thumb, build_part(part_json, "standing"), part_json["regions"])
        writer.write("thumbnails", f"thumb_{part_json['id']}", thumb)
    for color in catalog["colors"]:
        writer.write("colors", color["id"], draw_color_pot(hex_rgb(color["hex"])))
    for pattern in catalog["patterns"]:
        writer.write("patterns", pattern["id"], draw_pattern(pattern["id"]))
    for sticker in catalog["stickers"]:
        writer.write("stickers", sticker["id"], draw_sticker(sticker["id"]))
    for scene in catalog["scenes"]:
        writer.write("scenes", scene["id"], draw_scene(scene["id"]))
        writer.write("thumbnails", f"thumb_{scene['id']}", draw_scene_thumb(scene["id"]))
    for shine in catalog["shines"]:
        writer.write("thumbnails", f"thumb_{shine['id']}", draw_shine_thumb(shine["id"]))
    for avatar in catalog["avatars"]:
        writer.write("avatars", avatar["id"], draw_avatar(avatar["id"]))
    writer.remove_stale()
    return writer


# ---------------------------------------------------------------------------------------------------------------
# Checks
# ---------------------------------------------------------------------------------------------------------------


def close(a, b):
    return all(abs(x - y) <= 1e-3 for x, y in zip(a, b)) and len(a) == len(b)


def has_final_art(root, part_json):
    """Whether the part's line art is a final image set (one this script didn't write)."""
    if not part_json:
        return False
    asset = pose_asset(part_json, "standing")
    found = list(root.glob(f"**/{asset}_line.imageset"))
    return bool(found) and not Writer(root).is_placeholder(found[0])


def check_catalog_geometry(catalog, root):
    """The catalog's anchors, attach points and pose transforms must match the art drawn here. Parts that already
    have final art are skipped: their numbers come from the illustrator."""
    problems = []
    parts = {p["id"]: p for p in catalog["parts"]}
    for part_id, expected in GEOMETRY.items():
        part = parts.get(part_id)
        if not part or has_final_art(root, part):
            continue
        for key, value in expected.items():
            if not close(part.get(key, []), value):
                problems.append(f"{part_id}.{key} should be {value}")
    for body_id, anchors, poses in (("body_felino", FELINO_ANCHORS, FELINO_POSES), ("body_ave", AVE_ANCHORS, AVE_POSES)):
        body = parts.get(body_id)
        if not body or has_final_art(root, body):
            continue
        for pose, t in poses.items():
            variant = body["variants"][pose]
            for slot, point in anchors.items():
                want = [round(v, 3) for v in t.apply(*point)]
                if not close(variant["anchors"][slot], want):
                    problems.append(f"{body_id}.variants.{pose}.anchors.{slot} should be {want}")
            decal = variant.get("decalTransform", [1, 0, 0, 1, 0, 0])
            if not close(decal, t.as_list()):
                problems.append(f"{body_id}.variants.{pose}.decalTransform should be {t.as_list()}")
            want_attach = POSE_ATTACHMENTS.get((body_id, pose), {})
            if variant.get("attachments", {}) != want_attach:
                problems.append(f"{body_id}.variants.{pose}.attachments should be {want_attach}")
    return problems


def render(pdf_bytes, size, workdir, name):
    """Draws a PDF with pdftoppm into a grayscale bitmap: a list of rows of 0–255."""
    pdf = workdir / f"{name}.pdf"
    pdf.write_bytes(pdf_bytes)
    subprocess.run(["pdftoppm", "-gray", "-scale-to", str(size), "-singlefile", str(pdf), str(workdir / name)],
                   check=True)
    data = (workdir / f"{name}.pgm").read_bytes()
    parts = data.split(maxsplit=4)
    width, height = int(parts[1]), int(parts[2])
    pixels = parts[4]
    return [list(pixels[r * width:(r + 1) * width]) for r in range(height)]


def check_coverage(catalog, size=256):
    """Every silhouette pixel belongs to exactly one region; no region spills outside."""
    if not shutil.which("pdftoppm"):
        print("make-placeholder-art: --check skipped, pdftoppm isn't installed")
        return []
    problems = []
    with tempfile.TemporaryDirectory() as tmp:
        workdir = Path(tmp)
        for part_json in catalog["parts"]:
            poses = ["standing", "sitting", "flying"] if part_json["category"] == "body" else ["standing"]
            for pose in poses:
                part = build_part(part_json, pose)
                label = pose_asset(part_json, pose)
                sil = Canvas()
                sil.fill(union(*part.silhouette), MASK_COLOR)
                silhouette = render(sil.pdf(), size, workdir, "silhouette")
                masks = [render(draw_region(part, r).pdf(), size, workdir, f"r{i}")
                         for i, r in enumerate(part_json["regions"])]
                inside = total = gaps = overlaps = spills = 0
                for y in range(1, size - 1):
                    for x in range(1, size - 1):
                        count = sum(1 for m in masks if m[y][x] < 128)
                        deep = all(silhouette[y + dy][x + dx] < 64 for dx in (-1, 0, 1) for dy in (-1, 0, 1))
                        far = all(silhouette[y + dy][x + dx] > 250 for dx in (-1, 0, 1) for dy in (-1, 0, 1))
                        if deep:
                            inside += 1
                            if count == 0:
                                gaps += 1
                            elif count > 1:
                                overlaps += 1
                        elif far and count:
                            spills += 1
                        total += 1
                limit = max(3, inside // 200)
                if gaps > limit or overlaps > limit or spills:
                    problems.append(f"{label}: {gaps} gap, {overlaps} overlap, {spills} spill pixels "
                                    f"(of {inside}; at most {limit} edge pixels allowed)")
                print(f"  {label}: {inside} px inside, gaps {gaps}, overlaps {overlaps}, spills {spills}")
    return problems


def write_previews(catalog, folder):
    """Draws each body in each pose with every part attached, colored, as PNGs for a person to look at."""
    if not shutil.which("pdftoppm"):
        print("make-placeholder-art: --preview skipped, pdftoppm isn't installed")
        return
    folder.mkdir(parents=True, exist_ok=True)
    parts = {p["id"]: p for p in catalog["parts"]}
    defaults = catalog["defaults"]
    for body_id in [p["id"] for p in catalog["parts"] if p["category"] == "body"]:
        body_json = parts[body_id]
        order = body_json.get("zOrder", ["wings", "body", "head", "tail"])
        for head_id in [p["id"] for p in catalog["parts"] if p["category"] == "head"]:
            for pose in ["standing", "sitting", "flying"]:
                canvas = Canvas()
                canvas.fill(polygon([(0, 0), (1, 0), (1, 1), (0, 1)]), (0.10, 0.12, 0.36))
                variant = body_json["variants"][pose]
                for slot in order:
                    part_id = body_id if slot == "body" else (head_id if slot == "head" else defaults[slot])
                    part_json = parts[part_id]
                    part = build_part(part_json, pose)
                    if slot != "body":
                        attach = part_json["attach"]
                        anchor = variant["anchors"][slot]
                        adjust = variant.get("attachments", {}).get(slot, {})
                        offset = adjust.get("offset", [0, 0])
                        t = (Affine.translation(anchor[0] - attach[0], anchor[1] - attach[1])
                             .then(Affine.rotation(adjust.get("rotation", 0), tuple(anchor)))
                             .then(Affine.translation(*offset)))
                        part = part.transformed(t)
                    draw_colored(canvas, part, part_json["regions"])
                name = f"{body_id}-{head_id}-{pose}"
                pdf = folder / f"{name}.pdf"
                pdf.write_bytes(canvas.pdf())
                subprocess.run(["pdftoppm", "-png", "-scale-to", "512", "-singlefile", str(pdf), str(folder / name)],
                               check=True)
                pdf.unlink()
    print(f"make-placeholder-art: previews in {folder}")


def main(argv):
    if len(argv) < 3:
        sys.exit(__doc__)
    catalog = json.loads(Path(argv[1]).read_text())
    root = Path(argv[2])
    problems = check_catalog_geometry(catalog, root)
    if problems:
        sys.exit("make-placeholder-art: catalog.json doesn't match the placeholder art:\n  " + "\n  ".join(problems))
    writer = generate(catalog, root)
    print(f"make-placeholder-art: {len(writer.written)} images, {writer.changed} files changed"
          + (f", final art kept: {', '.join(writer.kept_final)}" if writer.kept_final else ""))
    if "--check" in argv:
        problems = check_coverage(catalog)
        if problems:
            sys.exit("make-placeholder-art: regions don't tile their parts:\n  " + "\n  ".join(problems))
    if "--preview" in argv:
        write_previews(catalog, Path(argv[argv.index("--preview") + 1]))


if __name__ == "__main__":
    main(sys.argv)
