"""Remove the background from the supplied ThreadLoop logo, keeping its shapes and colours exactly.

Usage (from apps/web):  python scripts/process-logo.py "../../Threadloop Logo on Charcoal Background.png"
Writes:
  public/brand/logo.png     the logo, transparent background, trimmed
  public/brand/favicon.png  the infinity "oo" from the same artwork on a dark square
"""
import sys
from pathlib import Path
from PIL import Image

src = Path(sys.argv[1])
out = Path(__file__).resolve().parent.parent / "public" / "brand"
out.mkdir(parents=True, exist_ok=True)

im = Image.open(src).convert("RGB")
w, h = im.size
px = im.load()

# The background colour (sampled from the corners) and the two flat logo colours (sampled from solid pixels).
corners = [px[x, y] for x in (2, w - 3) for y in (2, h - 3)]
BG = tuple(sum(c[i] for c in corners) // len(corners) for i in range(3))


def average(pred):
    pts = [px[x, y] for y in range(0, h, 3) for x in range(0, w, 3) if pred(px[x, y])]
    return tuple(sum(p[i] for p in pts) // len(pts) for i in range(3))


WHITE = average(lambda p: min(p) > 235)
LIME = average(lambda p: p[1] > 200 and p[2] < 90 and p[0] > 100)


def coverage(p, fg):
    """How much of this pixel is the foreground colour, and how far it is from that bg→fg line."""
    d = [fg[i] - BG[i] for i in range(3)]
    v = [p[i] - BG[i] for i in range(3)]
    t = sum(v[i] * d[i] for i in range(3)) / sum(c * c for c in d)
    residual = sum((v[i] - t * d[i]) ** 2 for i in range(3))
    return t, residual


result = Image.new("RGBA", im.size)
pr = result.load()
for y in range(h):
    for x in range(w):
        p = px[x, y]
        if max(abs(p[i] - BG[i]) for i in range(3)) < 14:
            continue  # background (and compression noise)
        (tw, rw), (tl, rl) = coverage(p, WHITE), coverage(p, LIME)
        t, fg = (tw, WHITE) if rw <= rl else (tl, LIME)
        if t >= 0.97:
            pr[x, y] = (*p, 255)  # solid pixels stay exactly as drawn
        elif t > 0.04:
            pr[x, y] = (*fg, int(round(min(1.0, t) * 255)))  # smooth edge without a dark fringe

box = result.getbbox()
pad = 6
logo = result.crop((max(0, box[0] - pad), max(0, box[1] - pad), min(w, box[2] + pad), min(h, box[3] + pad)))
logo.save(out / "logo.png", optimize=True)

# Favicon: the infinity loop cut from the same artwork (columns between the "l" and the "p").
inf = result.crop((1092, 345, 1398, 498))


def drop_slivers(img, keep_over=1500):
    """Removes small separate blobs (bits of the neighbouring letters) from the crop."""
    a = img.load()
    W, H = img.size
    seen = set()
    for sx in range(W):
        for sy in range(H):
            if (sx, sy) in seen or a[sx, sy][3] == 0:
                continue
            blob, stack = [], [(sx, sy)]
            seen.add((sx, sy))
            while stack:
                x, y = stack.pop()
                blob.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in seen and a[nx, ny][3] > 0:
                        seen.add((nx, ny))
                        stack.append((nx, ny))
            if len(blob) < keep_over:
                for x, y in blob:
                    a[x, y] = (0, 0, 0, 0)
    return img


inf = drop_slivers(inf)
inf = inf.crop(inf.getbbox())
size = 256
canvas = Image.new("RGBA", (size, size), (11, 61, 42, 255))
scale = (size * 0.86) / inf.width
small = inf.resize((int(inf.width * scale), int(inf.height * scale)), Image.LANCZOS)
canvas.alpha_composite(small, ((size - small.width) // 2, (size - small.height) // 2))
canvas.save(out / "favicon.png", optimize=True)

print("background", BG, "white", WHITE, "lime", LIME)
print("wrote logo.png", logo.size, "and favicon.png")
