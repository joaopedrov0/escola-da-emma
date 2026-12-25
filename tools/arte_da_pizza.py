"""A folha de pontos, as cores e a comida da pizzaria, usadas por gerar-arte-da-pizzaria.py."""
from pathlib import Path

from PIL import Image

OUT_DIR = Path(__file__).resolve().parent.parent / "godot" / "art" / "pizzaria"
LINE = "3b2a1d"
WOOD_LINE = "8a5c38"
BRASS, BRASS_LIGHT, BRASS_DARK = "d9a441", "f2cc74", "a87426"
COPPER, COPPER_LIGHT, COPPER_DARK = "b8683a", "d98d5c", "8a4726"
STEEL, STEEL_LIGHT, STEEL_DARK = "8f9aa3", "bcc6cc", "66717a"
GEM, GEM_LIGHT, GEM_DARK = "53c7c0", "c9f7f0", "2b8d8c"
BRICK, BRICK_LIGHT, BRICK_JOINT = "b5553a", "c96d4e", "7f3524"
STONE, OVEN_INSIDE = "a39488", "2a1512"
FLAMES = ("e8641e", "ffb52e", "fff0a0")
DOUGH, DOUGH_LIGHT, DOUGH_EDGE = "f3dfb5", "fff3d6", "d6b57c"
CRUST, CRUST_EDGE = "e2ad5c", "b97a33"
# Massa por ponto do forno: miolo, borda e brilho.
DOUGH_LOOKS = {
    "crua": (DOUGH, DOUGH_EDGE, DOUGH_LIGHT), "clara": ("f0cf92", "d3a562", "f9e2b4"),
    "dourada": (CRUST, CRUST_EDGE, "f0c680"), "queimada": ("6a4128", "3a2114", "85563a"),
}
CHEESE, CHEESE_EDGE, CHEESE_LIGHT = "f6cf5a", "c98f2a", "fff0a8"
MUSHROOM, MUSHROOM_EDGE, MUSHROOM_LIGHT = "e9dcc4", "8f7350", "fffaf0"
HAM, HAM_EDGE, HAM_LIGHT = "f29a9a", "b85a66", "ffd0cc"
VIOLET, VIOLET_LIGHT, VIOLET_DARK = "7a5aa6", "a78bd0", "55397d"
SAUCE, SAUCE_LIGHT = "c23b22", "e0604a"
RUBBER, RUBBER_LINE, BELT_EDGE, BELT_SIDE, BELT_ARROW = "5d5a5e", "4b484c", "8b6b4a", "4a3322", "c9b48c"
PAPER, INK_LINE, PIN = "fffaf0", "b0a090", "c0392b"


class PixelCanvas:
    """Folha transparente em que se pinta ponto a ponto, com retângulos e elipses sem suavizar."""

    def __init__(self, width, height):
        self.image = Image.new("RGBA", (width, height), (0, 0, 0, 0))

    def dot(self, x, y, color):
        if 0 <= x < self.image.width and 0 <= y < self.image.height:
            self.image.putpixel((x, y), tuple(int(color[i:i + 2], 16) for i in (0, 2, 4)) + (255,))

    def rect(self, x, y, width, height, color):
        for row in range(y, y + height):
            for column in range(x, x + width):
                self.dot(column, row, color)

    def box(self, x, y, width, height, color, line=LINE):
        self.rect(x, y, width, height, line)
        self.rect(x + 1, y + 1, width - 2, height - 2, color)

    def ellipse(self, x, y, width, height, color):
        for row in range(height):
            for column in range(width):
                across = ((column + 0.5) / width - 0.5) * 2
                down = ((row + 0.5) / height - 0.5) * 2
                if across * across + down * down <= 1.02:
                    self.dot(x + column, y + row, color)

    def round_box(self, x, y, width, height, color, line=LINE):
        self.ellipse(x, y, width, height, line)
        self.ellipse(x + 1, y + 1, width - 2, height - 2, color)

    def gem(self, x, y):
        """A pedra mágica da Emma, em toda máquina."""
        self.rect(x + 1, y, 2, 4, GEM)
        self.rect(x, y + 1, 4, 2, GEM)
        self.dot(x + 1, y + 1, GEM_LIGHT)
        self.dot(x + 2, y + 2, GEM_DARK)

    def flames(self, x, y, width, height):
        for step, color in enumerate(FLAMES):
            self.ellipse(x + step * 2, y + step * 3, width - step * 4, height - step * 3, color)

    def save(self, name):
        self.image.save(OUT_DIR / f"{name}.png")


def draw_dough_ball(look):
    dough, edge, light = DOUGH_LOOKS[look]
    canvas = PixelCanvas(24, 20)
    canvas.round_box(5, 6, 14, 12, dough)
    canvas.rect(8, 8, 4, 2, light)
    canvas.rect(9, 15, 6, 1, edge)
    return canvas


def draw_dough_disc(look, top, height):
    """Disco visto de cima, meio de lado; `height` é a altura da borda (massa fina ou grossa)."""
    dough, edge, light = DOUGH_LOOKS[look]
    canvas = PixelCanvas(24, 20)
    for row in range(top, top + height + 1):
        canvas.round_box(0, row, 24, 16, edge)
    canvas.ellipse(1, top + 1, 22, 13, edge)
    canvas.ellipse(2, top + 1, 20, 12, dough)
    canvas.rect(8, top + 2, 5, 1, light)
    if look == "queimada":
        for x, y in ((5, 5), (12, 9), (17, 6), (9, 11)):
            canvas.rect(x, top + y - 1, 2, 1, "2a1510")
    return canvas


def draw_ball_sauce():
    canvas = PixelCanvas(24, 20)
    canvas.ellipse(6, 7, 12, 6, SAUCE)
    for x, height in ((7, 4), (11, 6), (15, 3)):
        canvas.rect(x, 10, 2, height, SAUCE)
    canvas.rect(9, 8, 3, 1, SAUCE_LIGHT)
    return canvas


def draw_disc_sauce():
    canvas = PixelCanvas(24, 20)
    canvas.ellipse(3, 4, 18, 10, SAUCE)
    canvas.rect(7, 6, 3, 1, SAUCE_LIGHT)
    canvas.rect(14, 10, 3, 1, SAUCE_LIGHT)
    return canvas


def draw_mess():
    """A prensa desceu por cima do que já estava na massa: respingos em volta do disco."""
    canvas = PixelCanvas(24, 20)
    for x, y, width, height in ((0, 3, 4, 3), (19, 4, 5, 3), (1, 15, 5, 4), (18, 15, 5, 3), (9, 2, 3, 2), (11, 17, 4, 2)):
        canvas.ellipse(x, y, width, height, SAUCE)
    canvas.ellipse(8, 8, 5, 3, SAUCE)
    canvas.rect(15, 7, 2, 2, SAUCE)
    canvas.rect(5, 11, 2, 1, SAUCE)
    return canvas


def draw_cheese(melted):
    """Uma porção de queijo: tirinhas soltas; derretida, uma mancha só."""
    canvas = PixelCanvas(8, 6)
    if melted:
        canvas.ellipse(0, 0, 8, 6, CHEESE_EDGE)
        canvas.ellipse(1, 0, 6, 5, CHEESE)
        canvas.rect(2, 1, 2, 1, CHEESE_LIGHT)
        return canvas
    for x, y, width in ((1, 0, 4), (4, 1, 4), (0, 2, 4), (3, 3, 5), (1, 4, 4)):
        canvas.rect(x, y, width, 1, CHEESE)
        canvas.dot(x, y, CHEESE_LIGHT)
        canvas.dot(x + width - 1, y + 1, CHEESE_EDGE)
    return canvas


def draw_mushroom_slice():
    canvas = PixelCanvas(6, 6)
    canvas.ellipse(0, 0, 6, 5, MUSHROOM_EDGE)
    canvas.rect(1, 1, 4, 2, MUSHROOM)
    canvas.rect(2, 1, 2, 1, MUSHROOM_LIGHT)
    canvas.rect(2, 3, 2, 3, MUSHROOM_EDGE)
    canvas.rect(2, 3, 2, 2, MUSHROOM_LIGHT)
    return canvas


def draw_ham_piece():
    canvas = PixelCanvas(7, 5)
    canvas.rect(0, 0, 7, 5, HAM_EDGE)
    canvas.rect(1, 1, 5, 3, HAM)
    canvas.rect(2, 1, 2, 1, HAM_LIGHT)
    return canvas


def draw_tomato_icon(canvas, x, y):
    canvas.ellipse(x + 1, y + 2, 9, 8, "d1402b")
    canvas.rect(x + 4, y + 1, 3, 2, "4f8f4a")
    canvas.rect(x + 3, y + 4, 2, 1, "f08a74")


def draw_cheese_icon(canvas, x, y):
    for step in range(5):
        canvas.rect(x + 1 + step * 2, y + 6 - step, 10 - step * 2, 1, CHEESE_LIGHT)
    canvas.rect(x + 1, y + 6, 9, 4, CHEESE_EDGE)
    canvas.rect(x + 1, y + 6, 9, 3, CHEESE)
    canvas.rect(x + 3, y + 7, 2, 1, CHEESE_EDGE)
    canvas.rect(x + 7, y + 6, 1, 1, CHEESE_EDGE)


def draw_mushroom_icon(canvas, x, y):
    canvas.ellipse(x + 1, y + 1, 9, 7, MUSHROOM_EDGE)
    canvas.rect(x + 1, y + 5, 9, 3, PAPER)
    canvas.rect(x + 1, y + 4, 9, 1, MUSHROOM_EDGE)
    canvas.rect(x + 3, y + 2, 3, 1, "c9a878")
    canvas.rect(x + 4, y + 5, 3, 5, MUSHROOM_EDGE)
    canvas.rect(x + 4, y + 5, 2, 4, MUSHROOM)


def draw_ham_icon(canvas, x, y):
    canvas.ellipse(x + 1, y + 2, 9, 7, HAM_EDGE)
    canvas.ellipse(x + 2, y + 3, 7, 5, HAM)
    canvas.rect(x + 3, y + 4, 2, 1, HAM_LIGHT)
    canvas.rect(x + 6, y + 5, 2, 2, PAPER)


def draw_dough_icon(look):
    def draw_card(canvas, x, y):
        dough, edge, light = DOUGH_LOOKS[look]
        canvas.round_box(x, y + 2, 11, 7, edge)
        canvas.ellipse(x + 1, y + 3, 9, 4, dough)
        canvas.rect(x + 3, y + 3, 3, 1, light)
    return draw_card
