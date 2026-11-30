"""Ajoute un halo lumineux (bloom) au rendu de l'arène.

    python3 art/blender/postfx.py art/blender/out/arena.png

Écrit arena-halo.png à côté de l'image d'origine. Nécessite Pillow.
"""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageEnhance, ImageFilter


def bloom(src: Path) -> Path:
    image = Image.open(src).convert("RGB")
    bright = image.point(lambda v: min(255, max(0, v - 140) * 2))
    near = bright.filter(ImageFilter.GaussianBlur(radius=max(4, image.width // 240)))
    far = bright.filter(ImageFilter.GaussianBlur(radius=max(12, image.width // 60)))
    glow = ImageChops.add(near, ImageEnhance.Brightness(far).enhance(0.7))
    result = ImageChops.screen(image, ImageEnhance.Brightness(glow).enhance(0.8))
    dst = src.with_name(f"{src.stem}-halo{src.suffix}")
    result.save(dst)
    return dst


if __name__ == "__main__":
    print(bloom(Path(sys.argv[1] if len(sys.argv) > 1 else "art/blender/out/arena.png")))
