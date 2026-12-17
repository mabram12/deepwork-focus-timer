"""Generates the 1024x1024 app icon (no alpha) used by the asset catalog."""
import math, sys
from PIL import Image, ImageDraw, ImageFilter

S = 1024
out = sys.argv[1]
img = Image.new("RGB", (S, S))
top, bottom = (24, 22, 52), (66, 44, 120)
px = img.load()
for y in range(S):
    t = y / (S - 1)
    c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
    for x in range(S):
        px[x, y] = c

glow = Image.new("RGB", (S, S), (0, 0, 0))
g = ImageDraw.Draw(glow)
g.ellipse((212, 212, 812, 812), fill=(90, 110, 255))
glow = glow.filter(ImageFilter.GaussianBlur(120))
img = Image.blend(img, Image.composite(glow, img, glow.convert("L")), 0.45)

d = ImageDraw.Draw(img)
box = (232, 232, 792, 792)
d.arc(box, 0, 360, fill=(255, 255, 255, 40), width=56)
track = Image.new("RGB", (S, S), (0, 0, 0))
ImageDraw.Draw(track).arc(box, 0, 360, fill=(255, 255, 255), width=56)
img = Image.composite(Image.new("RGB", (S, S), (120, 110, 170)), img, track.convert("L"))
d = ImageDraw.Draw(img)
d.arc(box, -90, 180, fill=(124, 148, 255), width=56)
# rounded caps
r = 252
cx = cy = 512
for ang in (-90, 180):
    a = math.radians(ang)
    x, y = cx + r * math.cos(a), cy + r * math.sin(a)
    d.ellipse((x - 28, y - 28, x + 28, y + 28), fill=(124, 148, 255))
# centre dot
d.ellipse((472, 472, 552, 552), fill=(255, 255, 255))
img.save(out, "PNG")
