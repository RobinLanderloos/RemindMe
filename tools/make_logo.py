"""Draws RemindMe's project logo (a brass pocket watch with a note tag
hanging from its ring) to media/logo.png. Original artwork, no game assets.

    python tools/make_logo.py
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

S = 4  # supersampling
W = 400 * S

img = Image.new("RGB", (W, W), (20, 24, 36))
glow = Image.new("L", (W, W), 0)
ImageDraw.Draw(glow).ellipse((W * 0.08, W * 0.08, W * 0.92, W * 0.96), fill=255)
glow = glow.filter(ImageFilter.GaussianBlur(70 * S))
img.paste(Image.new("RGB", (W, W), (58, 70, 104)), (0, 0), glow)
d = ImageDraw.Draw(img)


def p(x, y):
    return (x * S, y * S)


cx, cy, r = 180, 220, 120

# Chain ring and crown on top of the watch.
d.ellipse([p(cx - 26, 52), p(cx + 26, 104)], outline=(196, 156, 70), width=10 * S)
d.rounded_rectangle([p(cx - 20, 92), p(cx + 20, 116)], radius=6 * S, fill=(176, 136, 56))

# Case, bezel and face.
d.ellipse([p(cx - r, cy - r), p(cx + r, cy + r)], fill=(150, 110, 40))
d.ellipse([p(cx - r + 8, cy - r + 8), p(cx + r - 8, cy + r - 8)], fill=(214, 172, 80))
d.ellipse([p(cx - r + 22, cy - r + 22), p(cx + r - 22, cy + r - 22)], fill=(244, 236, 214))
d.arc([p(cx - r + 14, cy - r + 14), p(cx + r - 14, cy + r - 14)], 200, 250, fill=(250, 226, 150), width=4 * S)  # glint

# Hour marks.
for i in range(12):
    a = math.radians(i * 30)
    r1, r2 = r - 32, r - (48 if i % 3 == 0 else 40)
    d.line([p(cx + r1 * math.sin(a), cy - r1 * math.cos(a)), p(cx + r2 * math.sin(a), cy - r2 * math.cos(a))],
           fill=(70, 60, 50), width=(6 if i % 3 == 0 else 3) * S)

# Hands at ten past ten, and the pin.
for ang, length, width in ((-60, 52, 9), (60, 74, 6)):
    a = math.radians(ang)
    d.line([p(cx, cy), p(cx + length * math.sin(a), cy - length * math.cos(a))], fill=(40, 40, 52), width=width * S)
d.ellipse([p(cx - 9, cy - 9), p(cx + 9, cy + 9)], fill=(176, 50, 44))

# A parchment note on a string from the ring, with an exclamation mark.
d.line([p(cx + 22, 78), p(300, 150)], fill=(200, 190, 160), width=4 * S)
tag = [p(282, 140), p(356, 166), p(340, 262), p(262, 238)]
d.polygon([(x + 6 * S, y + 8 * S) for x, y in tag], fill=(12, 14, 20))  # shadow
d.polygon(tag, fill=(236, 214, 160))
d.ellipse([p(294, 150), p(306, 162)], fill=(150, 120, 70))
d.line([p(314, 178), p(306, 220)], fill=(176, 50, 44), width=11 * S)
d.ellipse([p(296, 228), p(310, 242)], fill=(176, 50, 44))

vig = Image.new("L", (W, W), 0)
ImageDraw.Draw(vig).ellipse((-W * 0.15, -W * 0.15, W * 1.15, W * 1.15), fill=255)
vig = vig.filter(ImageFilter.GaussianBlur(50 * S))
img = Image.composite(img, Image.new("RGB", (W, W), (8, 10, 14)), vig)

out = os.path.join(os.path.dirname(__file__), "..", "media", "logo.png")
os.makedirs(os.path.dirname(out), exist_ok=True)
img.resize((400, 400), Image.LANCZOS).save(out)
print(out)
