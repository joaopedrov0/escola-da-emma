extends Control
## Envelope desenhado por código (sem imagens): corpo, aba em triângulo, selo de cera em duas
## metades, o destinatário escrito à mão e a etiqueta NOVA!, para o correio abrir (estalar o selo, levantar a aba) e a mesa enviar (fechar e voar).

const ENVELOPE_SIZE := Vector2(380, 230)
const SEAL_RADIUS := 30.0

var flap: Polygon2D
var seal_left: Polygon2D
var seal_right: Polygon2D
var _body: ColorRect
var _address_label: Label
var _new_tag: Label


func _init() -> void:
	custom_minimum_size = ENVELOPE_SIZE
	size = ENVELOPE_SIZE
	pivot_offset = ENVELOPE_SIZE / 2
	_body = ColorRect.new()
	_body.size = ENVELOPE_SIZE
	add_child(_body)
	flap = Polygon2D.new()
	flap.polygon = PackedVector2Array([Vector2(0, 0), Vector2(ENVELOPE_SIZE.x, 0), Vector2(ENVELOPE_SIZE.x / 2, ENVELOPE_SIZE.y * 0.55)])
	add_child(flap)
	var seal_center := Vector2(ENVELOPE_SIZE.x / 2, ENVELOPE_SIZE.y * 0.55)
	seal_left = build_seal_half(seal_center, PI / 2, PI * 1.5)
	seal_right = build_seal_half(seal_center, -PI / 2, PI / 2)
	_address_label = build_envelope_label(Vector2(150, 168), 26, Color("1f3f8f"))
	_address_label.add_theme_font_override("font", preload("res://fonts/patrick-hand-400.woff2"))
	_new_tag = build_envelope_label(Vector2(16, 12), 18, Color("a3262a"))
	_new_tag.text = "NOVA!"
	var tag_box := StyleBoxFlat.new()
	tag_box.draw_center = false
	tag_box.set_border_width_all(2)
	tag_box.border_color = Color("a3262a")
	tag_box.set_content_margin_all(4)
	_new_tag.add_theme_stylebox_override("normal", tag_box)
	_new_tag.rotation = -0.08
	_new_tag.visible = false


func build_seal_half(center: Vector2, from_angle: float, to_angle: float) -> Polygon2D:
	var points := PackedVector2Array([Vector2.ZERO])
	for step in 13:
		points.append(Vector2.from_angle(lerpf(from_angle, to_angle, step / 12.0)) * SEAL_RADIUS)
	var seal_half := Polygon2D.new()
	seal_half.polygon = points
	seal_half.position = center
	add_child(seal_half)
	return seal_half


func build_envelope_label(at: Vector2, font_size: int, color: Color) -> Label:
	var envelope_label := Label.new()
	envelope_label.position = at
	envelope_label.add_theme_font_size_override("font_size", font_size)
	envelope_label.add_theme_color_override("font_color", color)
	add_child(envelope_label)
	return envelope_label


## Para quem é o envelope e se ainda não foi aberto (vazio esconde o nome).
func label_envelope(address: String, is_new: bool) -> void:
	_address_label.text = "Para %s" % address if address != "" else ""
	_new_tag.visible = is_new


## Cores do envelope: papel (`cream` ou `kraft`) e cera do selo.
func paint_envelope(envelope_kind: String, wax_color: Color) -> void:
	var paper_color: Color = preload("res://scripts/letter_catalog.gd").ENVELOPE_COLORS.get(envelope_kind, Color("f3e6c8"))
	_body.color = paper_color
	flap.color = paper_color.darkened(0.12)
	for seal_half in [seal_left, seal_right]:
		seal_half.color = wax_color
	reset_envelope()


## Volta ao envelope fechado e lacrado.
func reset_envelope() -> void:
	flap.scale = Vector2.ONE
	for seal_half in [seal_left, seal_right]:
		seal_half.modulate.a = 1.0
	seal_left.position.x = ENVELOPE_SIZE.x / 2
	seal_right.position.x = ENVELOPE_SIZE.x / 2
	modulate.a = 1.0
	scale = Vector2.ONE
	rotation = 0.0
