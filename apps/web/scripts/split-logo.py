"""Splits public/brand/logo.png into its "Thread" and "loop" layers for the sign-in animation.

Both layers keep the full canvas size, so stacking them rebuilds the logo pixel for pixel.
Usage (from apps/web):  python -I scripts/split-logo.py
"""
from pathlib import Path

from PIL import Image, ImageChops

# The middle of the empty gap between the "d" and the "l".
CUT = 809

brand = Path(__file__).resolve().parent.parent / "public" / "brand"
logo = Image.open(brand / "logo.png").convert("RGBA")
w, h = logo.size
if logo.getchannel("A").crop((CUT, 0, CUT + 1, h)).getextrema()[1] > 8:
    raise SystemExit(f"The logo changed: column {CUT} is no longer empty.")

thread = Image.new("RGBA", (w, h), (0, 0, 0, 0))
loop = Image.new("RGBA", (w, h), (0, 0, 0, 0))
thread.paste(logo.crop((0, 0, CUT, h)), (0, 0))
loop.paste(logo.crop((CUT, 0, w, h)), (CUT, 0))
thread.save(brand / "logo-thread.png", optimize=True)
loop.save(brand / "logo-loop.png", optimize=True)

rebuilt = Image.alpha_composite(thread, loop)
off = ImageChops.difference(rebuilt.convert("RGBa"), logo.convert("RGBa")).getbbox()
print("size", logo.size, "thread box", thread.getbbox(), "loop box", loop.getbbox(), "differs from logo.png:", off or "nowhere")
