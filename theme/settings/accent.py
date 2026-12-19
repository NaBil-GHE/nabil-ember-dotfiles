"""Pick a saturated midtone from a small wallpaper sample, or a saved override."""
import colorsys
from pathlib import Path
import re
import sys

image = Path(sys.argv[1]).resolve()
profiles = Path(sys.argv[2])
override = profiles / (image.name + ".accent")
if override.exists():
    color = override.read_text().strip()
    if not re.fullmatch("#[0-9a-fA-F]{6}", color):
        sys.exit(f"Invalid accent in {override}")
    print(color)
else:
    try:
        from PIL import Image
    except ImportError:
        sys.exit("Automatic accents require python3-pil (Ubuntu) or python-pillow (Arch).")
    with Image.open(image) as source:
        source.thumbnail((128, 128))
        sample = source.convert("RGB").quantize(colors=16).convert("RGB")
    candidates = []
    for count, rgb in sample.getcolors():
        hue, saturation, value = colorsys.rgb_to_hsv(*(channel / 255 for channel in rgb))
        if saturation > .24 and value > .2:
            candidates.append((count ** .5 * saturation * value, hue, saturation))
    if candidates:
        _, hue, saturation = max(candidates)
        rgb = colorsys.hsv_to_rgb(hue, min(.82, max(.56, saturation)), .96)
        print("#%02X%02X%02X" % tuple(round(c * 255) for c in rgb))
    else:
        print("#FF3547")
