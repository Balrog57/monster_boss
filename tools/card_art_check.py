"""Identify legacy generated faces so they cannot return to a release."""
from PIL import Image

W, H = 746, 1039
RIBBON_PAD, RIBBON_RED = 46, (150, 20, 20)


def is_placeholder(path: str) -> bool:
    """True if `path` is one of our generated faces (exact face size + the red ribbon), not real art."""
    try:
        im = Image.open(path).convert("RGB")
    except OSError:
        return False
    if im.size != (W, H):
        return False
    r, g, b = im.getpixel((100, H - RIBBON_PAD - 10))
    return abs(r - RIBBON_RED[0]) < 12 and g < 40 and b < 40
