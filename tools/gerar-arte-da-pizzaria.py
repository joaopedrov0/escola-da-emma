"""Desenha a pixel art da pizzaria do Diego (godot/art/pizzaria/*.png), sem imagens de fora.

Cada arquivo sai em tamanho real (1 ponto = 1 pixel); o jogo amplia 3x, como as folhas da Kenney.
Os móveis da sala têm o tamanho deles; as máquinas da mesa têm 32 de largura e 48 de altura (as 32
linhas de baixo são o quadrado da mesa); a massa e a pizza têm 24 x 17.
Uso: python3 tools/gerar-arte-da-pizzaria.py  (precisa de Pillow)
"""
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


def draw_dough_ball(sauced=False, baked=False):
    canvas = PixelCanvas(24, 17)
    canvas.round_box(5, 3, 14, 12, CRUST if baked else DOUGH)
    canvas.rect(8, 5, 4, 2, DOUGH_LIGHT if not baked else "f0c680")
    if sauced:
        canvas.ellipse(6, 4, 12, 6, SAUCE)
        for x, height in ((7, 4), (11, 6), (15, 3)):
            canvas.rect(x, 7, 2, height, SAUCE)
        canvas.rect(9, 5, 3, 1, SAUCE_LIGHT)
    return canvas


def draw_pizza(sauced=False, baked=False):
    canvas = PixelCanvas(24, 17)
    canvas.round_box(0, 1, 24, 16, CRUST_EDGE if baked else DOUGH_EDGE)
    canvas.ellipse(2, 2, 20, 12, CRUST if baked else DOUGH)
    if sauced:
        canvas.ellipse(3, 3, 18, 10, SAUCE)
        canvas.rect(7, 5, 3, 1, SAUCE_LIGHT)
        canvas.rect(14, 9, 3, 1, SAUCE_LIGHT)
    return canvas


def draw_splashed_pizza(baked=False):
    """A prensa desceu por cima do molho: disco torto, quase sem molho no meio e respingos em volta."""
    canvas = draw_pizza(False, baked)
    for x, y, width, height in ((0, 0, 4, 3), (19, 1, 5, 3), (1, 13, 5, 4), (18, 13, 5, 3), (9, 0, 3, 2), (11, 15, 4, 2)):
        canvas.ellipse(x, y, width, height, SAUCE)
    canvas.ellipse(8, 6, 5, 3, SAUCE)
    canvas.rect(15, 5, 2, 2, SAUCE)
    canvas.rect(5, 9, 2, 1, SAUCE)
    return canvas


def draw_sauce_splash():
    canvas = PixelCanvas(48, 32)
    for x, y, size in ((3, 10, 5), (9, 3, 4), (17, 0, 3), (27, 1, 4), (36, 4, 5), (42, 12, 4), (6, 20, 4), (38, 21, 5), (13, 9, 3), (33, 11, 3)):
        canvas.round_box(x, y, size + 1, size, SAUCE, "8a2414")
    return canvas


def draw_belt():
    canvas = PixelCanvas(32, 32)
    for y, height, color in ((9, 1, LINE), (10, 2, BELT_EDGE), (12, 14, RUBBER), (26, 2, BELT_EDGE), (28, 3, BELT_SIDE), (31, 1, LINE)):
        canvas.rect(0, y, 32, height, color)
    for x in range(4, 32, 8):
        canvas.rect(x - 1, 29, 2, 1, STEEL)
    return canvas


def draw_belt_marks():
    """Riscos e seta da borracha, numa folha só deles: o jogo os faz andar quando a esteira anda."""
    canvas = PixelCanvas(32, 14)
    for x in range(0, 32, 8):
        canvas.rect(x, 0, 1, 14, RUBBER_LINE)
    for step in range(4):
        canvas.rect(13 + step, 3 + step, 3, 1, BELT_ARROW)
        canvas.rect(13 + step, 10 - step, 3, 1, BELT_ARROW)
    return canvas


def draw_press_frame():
    canvas = PixelCanvas(32, 48)
    for x, foot_x in ((1, 0), (26, 26)):
        canvas.box(x, 12, 5, 34, BRASS)
        canvas.rect(x + 1, 13, 1, 32, BRASS_LIGHT)
        canvas.box(foot_x, 43, 6, 4, BRASS_DARK)
    canvas.box(0, 5, 32, 10, BRASS)
    canvas.rect(1, 6, 30, 1, BRASS_LIGHT)
    canvas.rect(1, 13, 30, 1, BRASS_DARK)
    canvas.gem(14, 8)
    for x in (4, 26):
        canvas.dot(x, 9, LINE)
        canvas.dot(x + 1, 9, BRASS_LIGHT)
    return canvas


def draw_press_plate():
    """O pistão e a chapa da prensa, que descem: o topo do pistão fica escondido na trave."""
    canvas = PixelCanvas(32, 28)
    canvas.box(13, 0, 6, 24, STEEL)
    canvas.rect(14, 1, 1, 22, STEEL_LIGHT)
    canvas.box(6, 22, 20, 6, COPPER)
    canvas.rect(7, 23, 18, 1, COPPER_LIGHT)
    canvas.rect(7, 26, 18, 1, COPPER_DARK)
    return canvas


def draw_sauce_arm():
    canvas = PixelCanvas(32, 48)
    canvas.box(9, 16, 14, 10, COPPER)
    canvas.rect(10, 17, 12, 1, COPPER_LIGHT)
    canvas.rect(10, 24, 12, 1, COPPER_DARK)
    canvas.box(6, 1, 20, 9, BRASS)
    for y, height, color in ((2, 3, SAUCE), (5, 1, BRASS_DARK), (6, 1, BRASS_LIGHT)):
        canvas.rect(7, y, 18, height, color)
    canvas.box(9, 9, 14, 4, BRASS_DARK)
    canvas.box(12, 12, 8, 5, BRASS)
    canvas.box(13, 24, 6, 6, STEEL)
    canvas.rect(14, 25, 1, 4, STEEL_LIGHT)
    canvas.box(14, 29, 4, 4, STEEL_DARK)
    canvas.gem(24, 18)
    draw_tomato_card(canvas, 1, 15)
    return canvas


def draw_tomato_card(canvas, x, y):
    canvas.box(x, y, 13, 13, PAPER)
    canvas.ellipse(x + 2, y + 3, 9, 8, "d1402b")
    canvas.rect(x + 5, y + 2, 3, 2, "4f8f4a")
    canvas.rect(x + 4, y + 5, 2, 1, "f08a74")


def draw_machine_oven():
    canvas = PixelCanvas(32, 48)
    canvas.box(12, 0, 8, 9, "8c8078")
    canvas.rect(13, 1, 6, 2, "a89c92")
    canvas.box(0, 14, 32, 33, BRICK)
    canvas.round_box(0, 4, 32, 26, BRICK)
    canvas.rect(1, 17, 30, 14, BRICK)
    for row, y in enumerate(range(10, 46, 4)):
        inset = 0 if y >= 16 else 17 - y
        canvas.rect(1 + inset, y, 30 - 2 * inset, 1, BRICK_JOINT)
        for x in range(3 + (row % 2) * 4, 30, 8):
            if inset + 1 < x < 30 - inset:
                canvas.rect(x, y - 3, 1, 3, BRICK_JOINT)
    draw_oven_mouth(canvas, 6, 16, 20, 24)
    canvas.gem(14, 10)
    return canvas


def draw_oven_mouth(canvas, x, y, width, height):
    canvas.round_box(x, y, width, width - 2, STONE, "5d4c42")
    canvas.box(x, y + 9, width, height - 9, STONE, "5d4c42")
    canvas.rect(x + 1, y + 9, width - 2, 2, STONE)
    canvas.ellipse(x + 2, y + 2, width - 4, width - 4, OVEN_INSIDE)
    canvas.rect(x + 2, y + 10, width - 4, height - 11, OVEN_INSIDE)
    canvas.flames(x + 4, y + height - 14, width - 8, 12)


def draw_crate():
    canvas = PixelCanvas(32, 48)
    for x, y in ((5, 15), (13, 13), (20, 16), (9, 19), (17, 20)):
        canvas.round_box(x, y, 9, 8, DOUGH)
        canvas.rect(x + 2, y + 2, 2, 1, DOUGH_LIGHT)
    canvas.box(2, 24, 28, 22, "b98a58")
    for y in (25, 32, 39):
        canvas.rect(3, y, 26, 1, "d3a873")
        canvas.rect(3, y + 5, 26, 1, "8c6240")
    for x in (2, 25):
        canvas.box(x, 23, 5, 24, "d3a873")
    return canvas


def draw_awning(canvas, x, y, stripes, stripe_width, height):
    canvas.rect(x, y, stripes * stripe_width + 2, height + 1, LINE)
    for stripe in range(stripes):
        color = "d1402b" if stripe % 2 == 0 else "fdf3dc"
        canvas.rect(x + 1 + stripe * stripe_width, y + 1, stripe_width, height - 1, color)
        canvas.rect(x + 2 + stripe * stripe_width, y + height, stripe_width - 2, 1, color)


def draw_delivery_window():
    canvas = PixelCanvas(32, 48)
    canvas.box(1, 12, 30, 35, "8b5a2b")
    canvas.box(5, 20, 22, 18, "2b1a0e")
    canvas.rect(6, 30, 20, 7, "5b3a1e")
    canvas.box(2, 38, 28, 5, "c8a27c")
    canvas.rect(3, 39, 26, 1, "e6c9a0")
    draw_awning(canvas, 0, 4, 6, 5, 9)
    canvas.round_box(20, 33, 7, 6, "e0b347")
    return canvas


def draw_lever(pulled):
    canvas = PixelCanvas(26, 34)
    canvas.box(2, 24, 22, 9, BRASS)
    canvas.rect(3, 25, 20, 1, BRASS_LIGHT)
    canvas.rect(9, 23, 8, 2, LINE)
    for step in range(17):
        x, y = (12 + step // 2, 23 - step // 3) if pulled else (12 - step // 4, 23 - step)
        canvas.rect(x, y, 3, 1, STEEL)
        canvas.dot(x, y, STEEL_LIGHT)
        if pulled:
            canvas.rect(x, y + 1, 3, 1, STEEL_DARK)
    knob_x, knob_y = (17, 12) if pulled else (4, 0)
    canvas.round_box(knob_x, knob_y, 9, 9, "d1402b")
    canvas.rect(knob_x + 2, knob_y + 2, 2, 2, "f08a74")
    return canvas


def draw_big_oven():
    canvas = PixelCanvas(60, 46)
    canvas.box(23, 0, 14, 14, "9b6a50", WOOD_LINE)
    canvas.rect(24, 1, 12, 2, "b98468")
    canvas.round_box(2, 6, 56, 50, BRICK, "6e2f22")
    canvas.rect(2, 30, 56, 15, "6e2f22")
    canvas.rect(3, 30, 54, 14, BRICK)
    for row, y in enumerate(range(10, 46, 4)):
        height = (y + 0.5 - 31) / 25
        half = int(28 * max(0, 1 - height * height) ** 0.5) - 1 if y < 31 else 27
        canvas.rect(30 - half, y, 2 * half, 1, "84382a")
        for x in range(4 + (row % 2) * 4, 58, 8):
            if abs(x - 30) < half - 1:
                canvas.rect(x, y - 3, 1, 3, "84382a")
    draw_oven_mouth(canvas, 17, 14, 26, 25)
    canvas.box(12, 38, 36, 5, "c8a27c", WOOD_LINE)
    canvas.rect(13, 39, 34, 1, "e2c39c")
    canvas.rect(2, 45, 56, 1, "6e2f22")
    return canvas


def draw_order_line():
    canvas = PixelCanvas(76, 14)
    canvas.rect(0, 2, 76, 1, "d9c3a0")
    for ticket, x in enumerate(range(3, 72, 9)):
        height = (9, 8, 10, 8, 9, 10, 8, 9)[ticket]
        canvas.rect(x, 2, 7, height, PAPER)
        canvas.rect(x + 2, 1, 2, 2, PIN)
        canvas.rect(x + 1, 5, 5, 1, INK_LINE)
        canvas.rect(x + 1, 7, 3, 1, INK_LINE)
        canvas.rect(x, 2 + height, 7, 1, "c9b79a")
    return canvas


def draw_machine_table():
    canvas = PixelCanvas(84, 36)
    for x in (3, 75):
        canvas.box(x, 27, 6, 9, "a87f5a", WOOD_LINE)
    canvas.box(0, 0, 84, 30, "c8a27c", WOOD_LINE)
    canvas.rect(1, 1, 82, 1, "ddbd96")
    canvas.rect(1, 24, 82, 1, WOOD_LINE)
    canvas.rect(1, 25, 82, 4, "a87f5a")
    for y, height, color in ((11, 1, LINE), (12, 5, RUBBER), (17, 1, BELT_EDGE), (18, 1, LINE)):
        canvas.rect(9, y, 66, height, color)
    for x in range(12, 74, 4):
        canvas.rect(x, 12, 1, 5, RUBBER_LINE)
    draw_small_machines(canvas)
    canvas.rect(34, 20, 14, 8, "c9a45c")
    canvas.rect(34, 19, 14, 8, "fff3c9")
    canvas.rect(36, 21, 10, 1, INK_LINE)
    canvas.rect(36, 23, 7, 1, INK_LINE)
    canvas.rect(40, 18, 2, 2, PIN)
    return canvas


def draw_small_machines(canvas):
    canvas.box(4, 8, 9, 11, "b98a58")
    canvas.ellipse(5, 6, 4, 4, DOUGH)
    canvas.ellipse(8, 5, 4, 4, DOUGH)
    canvas.box(22, 3, 11, 5, BRASS)
    canvas.rect(22, 8, 2, 10, LINE)
    canvas.rect(31, 8, 2, 10, LINE)
    canvas.rect(26, 8, 3, 3, STEEL)
    canvas.rect(24, 11, 7, 2, COPPER)
    canvas.box(40, 4, 8, 5, BRASS)
    canvas.rect(41, 5, 6, 2, SAUCE)
    canvas.rect(43, 9, 2, 3, LINE)
    canvas.round_box(55, 2, 12, 9, BRICK)
    canvas.box(55, 6, 12, 13, BRICK)
    canvas.rect(56, 6, 10, 2, BRICK)
    canvas.box(58, 11, 6, 7, OVEN_INSIDE)
    canvas.rect(60, 14, 2, 3, FLAMES[1])
    canvas.box(71, 6, 10, 13, "8b5a2b")
    for stripe in range(4):
        canvas.rect(72 + stripe * 2, 7, 2, 3, "d1402b" if stripe % 2 == 0 else "fdf3dc")
    canvas.rect(73, 12, 6, 5, "2b1a0e")


def draw_pizza_boxes():
    canvas = PixelCanvas(16, 17)
    for layer, y in enumerate((11, 7, 3)):
        canvas.box(layer % 2, y, 15, 6, "e6cfa6", WOOD_LINE)
        canvas.rect(6 + layer % 2, y + 2, 3, 2, PIN)
    return canvas


def draw_counter_bell():
    canvas = PixelCanvas(9, 8)
    canvas.round_box(0, 1, 9, 9, "e0b347")
    canvas.rect(0, 6, 9, 2, LINE)
    canvas.rect(4, 0, 1, 2, LINE)
    canvas.rect(2, 3, 2, 1, "ffe9a8")
    return canvas


def draw_door_mat():
    canvas = PixelCanvas(24, 9)
    canvas.box(0, 0, 24, 9, "7a4a24", "4e3526")
    for row in range(4):
        canvas.rect(11 - row, 1 + row, 2 + 2 * row, 1, "e6dabf")
    canvas.rect(9, 5, 6, 3, "e6dabf")
    canvas.rect(11, 6, 2, 2, "7a4a24")
    return canvas


def draw_whole_press():
    """A prensa inteira, com a chapa levantada: o ícone dela na bandeja da mesa."""
    frame, plate = draw_press_frame(), draw_press_plate()
    whole = PixelCanvas(*frame.image.size)
    whole.image.alpha_composite(plate.image, (0, 8))
    whole.image.alpha_composite(frame.image)
    return whole


DRAWINGS = {
    "forno-grande": draw_big_oven, "varal-de-pedidos": draw_order_line, "mesa-de-maquinas": draw_machine_table,
    "caixas-de-pizza": draw_pizza_boxes, "campainha": draw_counter_bell, "capacho": draw_door_mat,
    "esteira": draw_belt, "esteira-riscos": draw_belt_marks,
    "maquina-caixote": draw_crate, "maquina-prensa": draw_press_frame, "maquina-prensa-chapa": draw_press_plate,
    "maquina-prensa-inteira": draw_whole_press,
    "maquina-molho": draw_sauce_arm, "maquina-forno": draw_machine_oven, "maquina-entrega": draw_delivery_window,
    "alavanca": lambda: draw_lever(False), "alavanca-puxada": lambda: draw_lever(True), "respingo": draw_sauce_splash,
    "massa-bola": draw_dough_ball, "massa-bola-molho": lambda: draw_dough_ball(True),
    "massa-bola-assada": lambda: draw_dough_ball(False, True), "massa-bola-molho-assada": lambda: draw_dough_ball(True, True),
    "massa-disco": draw_pizza, "massa-disco-molho": lambda: draw_pizza(True),
    "massa-disco-assada": lambda: draw_pizza(False, True), "massa-disco-molho-assada": lambda: draw_pizza(True, True),
    "massa-disco-respingo": draw_splashed_pizza, "massa-disco-respingo-assada": lambda: draw_splashed_pizza(True),
}

if __name__ == "__main__":
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for file_name, draw in DRAWINGS.items():
        draw().save(file_name)
    print(f"{len(DRAWINGS)} desenhos em {OUT_DIR}")
