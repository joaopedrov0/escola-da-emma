"""Desenha a pixel art da sala da oficina de montar (godot/art/oficina/*.png), sem imagens de fora.

Cada arquivo sai em tamanho real (1 ponto = 1 pixel); o jogo amplia 3x, como as folhas da Kenney.
Os blocos têm as cores da mesa aberta (`godot/scripts/workshop_table_art.gd`).
Uso: python3 tools/gerar-arte-da-oficina.py  (precisa de Pillow)
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parent.parent / "godot" / "art" / "oficina"
LINE, WOOD, WOOD_LIGHT, WOOD_DARK = "#3b2a1d", "#b98a58", "#d3a873", "#8c6240"
BLUE, BLUE_LIGHT, YELLOW, ORANGE = "#4f8fc0", "#7ab0d8", "#f0c65a", "#cf6a45"
MAT, MAT_LINE, PAPER, PAPER_LINE, PIN = "#4c8a6a", "#86b897", "#fffaf0", "#d9c3a0", "#c0392b"
IRON, IRON_LIGHT, IRON_DARK, GOLD = "#8f9aa3", "#c4ced4", "#59636b", "#e0b347"
CUBE = 6


def new_picture(width, height):
    picture = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    return picture, ImageDraw.Draw(picture)


def fill(pen, x, y, width, height, color):
    pen.rectangle((x, y, x + width - 1, y + height - 1), fill=color)


def box(pen, x, y, width, height, color):
    pen.rectangle((x, y, x + width - 1, y + height - 1), fill=color, outline=LINE)


def draw_cube(pen, x, y, face=BLUE):
    """Um cubo visto como os móveis da casa: a frente e, em cima dela, o topo. `y` é a base."""
    box(pen, x, y - CUBE - 3, CUBE + 1, 4, YELLOW)
    box(pen, x, y - CUBE, CUBE + 1, CUBE + 1, face)
    fill(pen, x + 1, y - CUBE + 1, CUBE - 1, 1, BLUE_LIGHT if face == BLUE else "#e39a7c")


def draw_workbench():
    """A bancada: tampo claro, a base verde com uma escada de blocos e alguns blocos soltos."""
    picture, pen = new_picture(80, 46)
    for x in (4, 69):
        box(pen, x, 30, 7, 15, WOOD_DARK)
    box(pen, 0, 10, 80, 24, WOOD_LIGHT)
    fill(pen, 1, 28, 78, 5, WOOD)
    fill(pen, 1, 27, 78, 1, WOOD_DARK)
    for y in (15, 21):
        fill(pen, 1, y, 78, 1, "#c79a66")
    box(pen, 24, 13, 32, 13, MAT)
    for x in (34, 45):
        fill(pen, x, 14, 1, 11, MAT_LINE)
    fill(pen, 25, 19, 30, 1, MAT_LINE)
    for column, height in enumerate((1, 2, 3)):
        for level in range(height):
            draw_cube(pen, 30 + column * CUBE, 22 - level * CUBE)
    draw_cube(pen, 8, 24, ORANGE)
    draw_cube(pen, 65, 20, ORANGE)
    draw_cube(pen, 68, 25)
    box(pen, 9, 13, 10, 7, PAPER)
    fill(pen, 11, 15, 6, 1, PAPER_LINE)
    fill(pen, 11, 17, 4, 1, PAPER_LINE)
    return picture


def draw_pinned_drawings():
    """Os três desenhos na parede: de frente, de lado e de cima."""
    picture, pen = new_picture(58, 15)
    shapes = ((BLUE, ((0, 2), (1, 1), (1, 2), (2, 0), (2, 1), (2, 2))), (ORANGE, ((1, 0), (1, 1), (1, 2))), (YELLOW, ((0, 1), (1, 1), (2, 1))))
    for index, (color, squares) in enumerate(shapes):
        left = index * 20
        box(pen, left, 1, 17, 14, PAPER)
        for column, line in squares:
            fill(pen, left + 4 + column * 3, 4 + line * 3, 3, 3, LINE)
            fill(pen, left + 4 + column * 3, 4 + line * 3, 2, 2, color)
        fill(pen, left + 8, 0, 2, 2, PIN)
    return picture


def draw_block_crate():
    picture, pen = new_picture(26, 24)
    for x, y, face in ((3, 11, BLUE), (10, 9, ORANGE), (16, 11, BLUE), (7, 14, BLUE), (13, 14, ORANGE)):
        draw_cube(pen, x, y, face)
    box(pen, 0, 11, 26, 13, WOOD)
    for y in (12, 18):
        fill(pen, 1, y, 24, 1, WOOD_LIGHT)
        fill(pen, 1, y + 4, 24, 1, WOOD_DARK)
    return picture


def draw_block_shelf():
    """Estante baixa com blocos e uma régua."""
    picture, pen = new_picture(38, 26)
    box(pen, 0, 2, 38, 24, WOOD)
    fill(pen, 1, 3, 36, 2, WOOD_LIGHT)
    for y in (6, 16):
        box(pen, 2, y, 34, 9, WOOD_DARK)
    for x, y, face in ((4, 13, BLUE), (11, 13, ORANGE), (25, 13, BLUE), (7, 23, ORANGE), (20, 23, BLUE), (27, 23, ORANGE)):
        box(pen, x, y - 5, 7, 6, face)
    fill(pen, 19, 9, 3, 5, YELLOW)
    return picture


def draw_door_frame(pen):
    for x in (0, 14):
        fill(pen, x, 0, 2, 32, WOOD_DARK)
    fill(pen, 0, 0, 16, 2, WOOD_DARK)


def draw_locked_door():
    """A porta fechada: tábuas, faixas de ferro, corrente cruzada e cadeado, com luz passando por baixo."""
    picture, pen = new_picture(16, 34)
    draw_door_frame(pen)
    box(pen, 1, 1, 14, 31, WOOD)
    for x in (5, 10):
        fill(pen, x, 2, 1, 29, WOOD_DARK)
    fill(pen, 2, 2, 12, 1, WOOD_LIGHT)
    for y in (5, 25):
        fill(pen, 1, y, 14, 3, IRON_DARK)
        fill(pen, 1, y, 14, 1, IRON)
    for step in range(12):
        for y in (9 + step, 21 - step):
            fill(pen, 2 + step, y, 1, 2, IRON_LIGHT if step % 2 else IRON_DARK)
    pen.rectangle((5, 10, 10, 15), outline=IRON_DARK)
    pen.rectangle((6, 11, 9, 15), outline=IRON_LIGHT)
    box(pen, 3, 14, 10, 9, GOLD)
    fill(pen, 4, 15, 8, 1, "#f6dc8c")
    fill(pen, 7, 17, 2, 2, LINE)
    fill(pen, 7, 18, 1, 3, LINE)
    fill(pen, 2, 32, 12, 1, "#ffe9a0")
    fill(pen, 3, 33, 10, 1, "#f0c65a")
    return picture


def draw_open_door():
    """A porta aberta para dentro: sobra o batente e a folha encostada no fundo do vão."""
    picture, pen = new_picture(16, 34)
    fill(pen, 0, 0, 16, 1, WOOD_DARK)
    box(pen, 1, 1, 15, 5, WOOD)
    fill(pen, 2, 2, 13, 1, WOOD_LIGHT)
    for x in (4, 12):
        fill(pen, x, 2, 2, 3, IRON_DARK)
    return picture


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for name, draw_picture in (("bancada", draw_workbench), ("desenhos-na-parede", draw_pinned_drawings), ("caixa-de-blocos", draw_block_crate), ("estante-de-blocos", draw_block_shelf),
                               ("porta-trancada", draw_locked_door), ("porta-aberta", draw_open_door)):
        draw_picture().save(OUT_DIR / f"{name}.png")


if __name__ == "__main__":
    main()
