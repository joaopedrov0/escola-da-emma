extends Control
## Envelope desenhado por código (sem imagens): corpo, aba em triângulo e selo de cera em duas
## metades, para o correio abrir (estalar o selo, levantar a aba) e a mesa enviar (fechar e voar).

const ENVELOPE_SIZE := Vector2(380, 230)
const SEAL_RADIUS := 30.0

var flap: Polygon2D
var seal_left: Polygon2D
var seal_right: Polygon2D
var _body: ColorRect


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


func build_seal_half(center: Vector2, from_angle: float, to_angle: float) -> Polygon2D:
	var points := PackedVector2Array([Vector2.ZERO])
	for step in 13:
		points.append(Vector2.from_angle(lerpf(from_angle, to_angle, step / 12.0)) * SEAL_RADIUS)
	var seal_half := Polygon2D.new()
	seal_half.polygon = points
	seal_half.position = center
	add_child(seal_half)
	return seal_half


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
