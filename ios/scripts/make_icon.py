#!/usr/bin/env python3
"""Generate the 1024x1024 app icon (sunset-gradient eye) with PIL."""
import math
import os

from PIL import Image, ImageDraw

SIZE = 1024
img = Image.new("RGB", (SIZE, SIZE))
px = img.load()
top = (43, 16, 85)
mid = (190, 60, 110)
bottom = (255, 150, 60)
for y in range(SIZE):
    t = y / (SIZE - 1)
    if t < 0.5:
        u = t / 0.5
        c = tuple(int(top[i] + (mid[i] - top[i]) * u) for i in range(3))
    else:
        u = (t - 0.5) / 0.5
        c = tuple(int(mid[i] + (bottom[i] - mid[i]) * u) for i in range(3))
    for x in range(SIZE):
        px[x, y] = c

d = ImageDraw.Draw(img, "RGBA")
cx, cy = SIZE // 2, SIZE // 2
# Eye outline (almond shape via two arcs approximated with polygon)
points = []
for i in range(181):
    a = math.pi * i / 180
    points.append((cx - 380 * math.cos(a), cy - 210 * math.sin(a)))
for i in range(181):
    a = math.pi * i / 180
    points.append((cx + 380 * math.cos(a), cy + 210 * math.sin(a)))
d.polygon(points, fill=(255, 255, 255, 235))
# Iris and pupil
d.ellipse([cx - 150, cy - 150, cx + 150, cy + 150], fill=(30, 90, 160, 255))
d.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(15, 15, 25, 255))
d.ellipse([cx + 25, cy - 95, cx + 85, cy - 35], fill=(255, 255, 255, 255))

out = os.path.join(
    os.path.dirname(__file__),
    "..",
    "AsISawIt",
    "Assets.xcassets",
    "AppIcon.appiconset",
    "AppIcon-1024.png",
)
os.makedirs(os.path.dirname(out), exist_ok=True)
img.save(out)
print("Wrote", os.path.normpath(out))
