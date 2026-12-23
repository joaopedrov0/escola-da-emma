"""Gera as texturas de papel das cartas do jogo (godot/art/papel/*.jpg), sem imagens de fora.

Segue a receita de `createPaperTextureUrl` e `createNightTextureUrl` em public/js/letters-art.js, para
o jogo e o app dos pais mostrarem o mesmo papel: cor de base, manchas suaves, fibras finas e grão;
a noite tem nebulosas azuladas e estrelinhas. As texturas repetem sem emenda (384 px de lado).
Uso: python3 tools/gerar-texturas-de-papel.py  (precisa de numpy e Pillow)
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

SIZE = 384
OUT_DIR = Path(__file__).resolve().parent.parent / "godot" / "art" / "papel"
PAPERS = {
    "creme": {"base": "#f1e5c4", "grain": 14, "fibers": 260, "blotch": 0.07, "seed": 1},
    "caderno": {"base": "#f8f5ea", "grain": 9, "fibers": 140, "blotch": 0.035, "seed": 2},
    "pergaminho": {"base": "#ead8a8", "grain": 16, "fibers": 300, "blotch": 0.14, "seed": 3},
}
TILE_OFFSETS = [(0, 0), (SIZE, 0), (-SIZE, 0), (0, SIZE), (0, -SIZE)]


def hex_to_rgb(value):
    return np.array([int(value[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float64)


def radial_falloff(center, radius):
    ys, xs = np.mgrid[0:SIZE, 0:SIZE]
    total = np.zeros((SIZE, SIZE))
    for dx, dy in TILE_OFFSETS:
        distance = np.hypot(xs - center[0] - dx, ys - center[1] - dy) / radius
        total = np.maximum(total, np.clip(1 - distance, 0, 1))
    return total


def paint_blotches(pixels, rng, alpha, color=(120, 85, 40), count=14, radius_range=(30, 120)):
    for _ in range(count):
        falloff = radial_falloff(rng.random(2) * SIZE, rng.uniform(*radius_range)) * alpha
        pixels += (np.array(color) - pixels) * falloff[..., None]


def paint_fibers(image, rng, count):
    draw = ImageDraw.Draw(image, "RGBA")
    for _ in range(count):
        x, y = rng.random(2) * SIZE
        length, angle = 6 + rng.random() * 22, rng.random() * np.pi
        color = (255, 255, 255, 56) if rng.random() > 0.5 else (110, 80, 40, 41)
        end = (x + np.cos(angle) * length, y + np.sin(angle) * length)
        middle = (x + np.cos(angle) * length * 0.5 + 3, y + np.sin(angle) * length * 0.5 - 3)
        draw.line([(x, y), middle, end], fill=color, width=1)


def make_paper(base, grain, fibers, blotch, seed):
    rng = np.random.default_rng(seed)
    pixels = np.tile(hex_to_rgb(base), (SIZE, SIZE, 1))
    paint_blotches(pixels, rng, blotch)
    image = Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8))
    paint_fibers(image, rng, fibers)
    noisy = np.asarray(image, dtype=np.float64) + (rng.random((SIZE, SIZE, 1)) - 0.5) * grain
    return Image.fromarray(np.clip(noisy, 0, 255).astype(np.uint8))


def make_night():
    rng = np.random.default_rng(4)
    pixels = np.tile(hex_to_rgb("#16233f"), (SIZE, SIZE, 1))
    paint_blotches(pixels, rng, 0.16, color=(70, 90, 160), count=9, radius_range=(120, 120))
    image = Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8))
    draw = ImageDraw.Draw(image, "RGBA")
    for _ in range(90):
        x, y = rng.random(2) * SIZE
        radius = 0.4 + rng.random() * 1.3
        draw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=(255, 244, 200, int(255 * (0.25 + rng.random() * 0.7))))
    return image


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for name, recipe in PAPERS.items():
        make_paper(**recipe).save(OUT_DIR / f"{name}.jpg", quality=90)
    make_night().save(OUT_DIR / "noite.jpg", quality=90)


if __name__ == "__main__":
    main()
