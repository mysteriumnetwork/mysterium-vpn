"""Builds the Android 12+ splash icon: the logo fitted into the 192 dp clip circle of the 288 dp icon.

Usage: python3 scripts/make_android12_splash_icon.py \
    assets/logo/native_splash_logo.png assets/logo/native_splash_logo_android12.png
"""

import math
import sys

from PIL import Image

ICON = 1152
CIRCLE_RADIUS = ICON / 3  # 192 dp of 288 dp
SAFETY = 0.98  # anti-aliased edges stay clear of the mask

src = Image.open(sys.argv[1]).convert("RGBA")
w, h = src.size
alpha = src.getchannel("A").load()

# Row extremes (pixel corners) bound every visible pixel.
points = []
for y in range(h):
    xs = [x for x in range(w) if alpha[x, y] > 0]
    if xs:
        for px in (xs[0], xs[-1] + 1):
            points += [(px, y), (px, y + 1)]


def reach(cx: float, cy: float) -> float:
    return max(math.hypot(px - cx, py - cy) for px, py in points)


# Max distance is convex in the centre, so a shrinking pattern search finds the optimum.
cx = sum(p[0] for p in points) / len(points)
cy = sum(p[1] for p in points) / len(points)
best, step = reach(cx, cy), 64.0
while step > 0.05:
    moved = False
    for dx, dy in ((step, 0), (-step, 0), (0, step), (0, -step)):
        r = reach(cx + dx, cy + dy)
        if r < best:
            best, cx, cy, moved = r, cx + dx, cy + dy, True
    if not moved:
        step /= 2

scale = CIRCLE_RADIUS * SAFETY / best
sw, sh = round(w * scale), round(h * scale)
scaled = src.resize((sw, sh), Image.LANCZOS)
out = Image.new("RGBA", (ICON, ICON), (0, 0, 0, 0))
out.alpha_composite(scaled, (round(ICON / 2 - cx * scale), round(ICON / 2 - cy * scale)))
out.save(sys.argv[2], optimize=True)
print(f"circle centre=({cx:.1f}, {cy:.1f}) radius={best:.1f}px scale={scale:.4f}")
