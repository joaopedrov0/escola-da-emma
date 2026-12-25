"""Desenha a pixel art da pizzaria do Diego (godot/art/pizzaria/*.png), sem imagens de fora.

Cada arquivo sai em tamanho real (1 ponto = 1 pixel); o jogo amplia 3x, como as folhas da Kenney.
Os móveis da sala têm o tamanho deles; as máquinas da mesa têm 32 de largura e 48 de altura (as 32
linhas de baixo são o quadrado da mesa). A massa e a pizza são camadas de 24 x 20 (massa, molho,
respingo) e pedacinhos (queijo, cogumelo, presunto), que o jogo empilha em `pizza_picture.gd`.
Uso: python3 tools/gerar-arte-da-pizzaria.py  (precisa de Pillow)
"""
from arte_da_pizza import *  # noqa: F403 (a folha de pontos, as cores e a comida)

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


def draw_belt_junction(canvas, x, openings):
    """Um quadrado da esteira aberto nos lados pedidos: cantos, subidas, descidas e encontros."""
    canvas.rect(x + 5, 9, 22, 23, LINE)
    canvas.rect(x + 6, 10, 20, 18, BELT_EDGE)
    canvas.rect(x + 6, 28, 20, 3, BELT_SIDE)
    canvas.rect(x + 8, 12, 16, 14, RUBBER)
    for side, edge_x, rubber_x in (("left", 0, 0), ("right", 24, 24)):
        if side in openings:
            for y, height, color in ((9, 1, LINE), (10, 2, BELT_EDGE), (26, 2, BELT_EDGE), (28, 3, BELT_SIDE), (31, 1, LINE)):
                canvas.rect(x + edge_x, y, 8, height, color)
            canvas.rect(x + rubber_x, 12, 8, 14, RUBBER)
    if "up" in openings:
        for column, width, color in ((5, 1, LINE), (26, 1, LINE), (6, 2, BELT_EDGE), (24, 2, BELT_EDGE), (8, 16, RUBBER)):
            canvas.rect(x + column, 0, width, 12, color)
    if "down" in openings:
        for column, width, color in ((5, 1, LINE), (26, 1, LINE), (6, 2, BELT_EDGE), (24, 2, BELT_EDGE), (8, 16, RUBBER)):
            canvas.rect(x + column, 26, width, 6, color)


def draw_belt_junctions():
    """Todas as aberturas numa folha: a coluna é a soma de esquerda 1, direita 2, cima 4 e baixo 8."""
    canvas = PixelCanvas(32 * 16, 32)
    for mask in range(16):
        openings = [side for bit, side in enumerate(("left", "right", "up", "down")) if mask & (1 << bit)]
        draw_belt_junction(canvas, 32 * mask, openings)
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


def draw_arm(tint, draw_card):
    """O braço que põe uma coisa na pizza; o cartão mostra o quê."""
    canvas = PixelCanvas(32, 48)
    canvas.box(9, 16, 14, 10, COPPER)
    canvas.rect(10, 17, 12, 1, COPPER_LIGHT)
    canvas.rect(10, 24, 12, 1, COPPER_DARK)
    canvas.box(6, 1, 20, 9, BRASS)
    for y, height, color in ((2, 3, tint), (5, 1, BRASS_DARK), (6, 1, BRASS_LIGHT)):
        canvas.rect(7, y, 18, height, color)
    canvas.box(9, 9, 14, 4, BRASS_DARK)
    canvas.box(12, 12, 8, 5, BRASS)
    canvas.box(13, 24, 6, 6, STEEL)
    canvas.rect(14, 25, 1, 4, STEEL_LIGHT)
    canvas.box(14, 29, 4, 4, STEEL_DARK)
    canvas.gem(24, 18)
    canvas.box(1, 15, 13, 13, PAPER)
    draw_card(canvas, 2, 16)
    return canvas


def draw_card_picture(draw_icon):
    """O cartão que se encaixa no portão: a pergunta que ele faz."""
    canvas = PixelCanvas(15, 15)
    canvas.box(0, 0, 15, 15, PAPER)
    draw_icon(canvas, 2, 2)
    return canvas


def draw_gate():
    canvas = PixelCanvas(32, 48)
    for x in (1, 26):
        canvas.box(x, 18, 5, 29, VIOLET)
        canvas.rect(x + 1, 19, 1, 27, VIOLET_LIGHT)
    canvas.box(0, 13, 32, 8, VIOLET)
    canvas.rect(1, 14, 30, 1, VIOLET_LIGHT)
    canvas.rect(1, 19, 30, 1, VIOLET_DARK)
    canvas.gem(2, 15)
    canvas.gem(26, 15)
    return canvas


def draw_chute():
    """A descida: desvia a esteira de volta para baixo."""
    canvas = PixelCanvas(32, 48)
    for x in (1, 26):
        canvas.box(x, 18, 5, 29, VIOLET)
        canvas.rect(x + 1, 19, 1, 27, VIOLET_LIGHT)
    canvas.box(0, 13, 32, 8, VIOLET)
    canvas.rect(1, 14, 30, 1, VIOLET_LIGHT)
    canvas.gem(3, 15)
    canvas.gem(25, 15)
    canvas.rect(13, 23, 6, 9, "fdf3dc")
    for step in range(7):
        canvas.rect(9 + step, 32 + step, 14 - 2 * step, 1, "fdf3dc")
    return canvas


def draw_recipe_box():
    canvas = PixelCanvas(32, 48)
    canvas.box(1, 14, 30, 33, VIOLET)
    canvas.rect(2, 15, 28, 1, VIOLET_LIGHT)
    canvas.box(0, 8, 32, 10, VIOLET_LIGHT)
    canvas.rect(1, 15, 30, 2, VIOLET)
    canvas.rect(1, 9, 30, 1, "cdb8ea")
    for x in (1, 27):
        canvas.box(x, 18, 4, 29, BRASS)
        canvas.rect(x + 1, 19, 1, 27, BRASS_LIGHT)
    canvas.box(7, 21, 18, 17, PAPER)
    canvas.round_box(9, 25, 14, 10, CRUST_EDGE)
    canvas.ellipse(11, 26, 10, 6, SAUCE)
    canvas.rect(13, 27, 3, 2, CHEESE)
    canvas.rect(17, 28, 2, 2, CHEESE)
    canvas.gem(14, 10)
    canvas.rect(8, 41, 16, 5, "2b1a0e")
    return canvas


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


DRAWINGS = {
    "forno-grande": draw_big_oven, "varal-de-pedidos": draw_order_line, "mesa-de-maquinas": draw_machine_table,
    "caixas-de-pizza": draw_pizza_boxes, "campainha": draw_counter_bell, "capacho": draw_door_mat,
    "esteira": draw_belt, "esteira-riscos": draw_belt_marks,
    "maquina-caixote": draw_crate, "maquina-prensa": draw_press_frame, "maquina-prensa-chapa": draw_press_plate,
    "maquina-molho": lambda: draw_arm(SAUCE, draw_tomato_icon), "maquina-queijo": lambda: draw_arm(CHEESE, draw_cheese_icon),
    "maquina-cogumelo": lambda: draw_arm(MUSHROOM_EDGE, draw_mushroom_icon), "maquina-presunto": lambda: draw_arm(HAM, draw_ham_icon),
    "portao": draw_gate, "maquina-descida": draw_chute, "maquina-caixa": draw_recipe_box, "esteira-cantos": draw_belt_junctions,
    "cartao-presunto": lambda: draw_card_picture(draw_ham_icon), "cartao-cogumelo": lambda: draw_card_picture(draw_mushroom_icon),
    "cartao-clara": lambda: draw_card_picture(draw_dough_icon("clara")), "cartao-dourada": lambda: draw_card_picture(draw_dough_icon("dourada")),
    "maquina-forno": draw_machine_oven, "maquina-entrega": draw_delivery_window,
    "alavanca": lambda: draw_lever(False), "alavanca-puxada": lambda: draw_lever(True), "respingo": draw_sauce_splash,
    "molho-bola": draw_ball_sauce, "molho-disco": draw_disc_sauce, "respingo-disco": draw_mess,
    "queijo": lambda: draw_cheese(False), "queijo-derretido": lambda: draw_cheese(True),
    "cogumelo": draw_mushroom_slice, "presunto": draw_ham_piece,
    **{f"massa-bola-{look}": (lambda look=look: draw_dough_ball(look)) for look in DOUGH_LOOKS},
    **{f"massa-fina-{look}": (lambda look=look: draw_dough_disc(look, 3, 1)) for look in DOUGH_LOOKS},
    **{f"massa-grossa-{look}": (lambda look=look: draw_dough_disc(look, 0, 4)) for look in DOUGH_LOOKS},
}

if __name__ == "__main__":
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for file_name, draw in DRAWINGS.items():
        draw().save(file_name)
    print(f"{len(DRAWINGS)} desenhos em {OUT_DIR}")
