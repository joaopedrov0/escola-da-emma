extends CharacterBody2D
## A Emma: personagem em pixel art da Kenney que anda com WASD ou com as setas, vista de cima.
## Vira para o lado em que anda e balança um pouco a cada passo.

const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const WALK_SPEED := 230.0
const BODY_RADIUS := 15.0
const SHADOW_COLOR := Color(0, 0, 0, 0.2)
## Menina de tranças da folha de personagens.
const SPRITE_CELL := Vector2i(1, 7)
const SPRITE_SIZE := 48.0
## Passos por segundo e altura do balanço, em pixels da arte.
const STEP_RATE := 8.0
const STEP_BOB_PIXELS := 1

var can_walk := true
var facing_left := false
var _step_time := 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var body_shape := CollisionShape2D.new()
	var body_circle := CircleShape2D.new()
	body_circle.radius = BODY_RADIUS
	body_shape.shape = body_circle
	add_child(body_shape)


func _physics_process(delta: float) -> void:
	var walk_direction := Vector2.ZERO
	if can_walk:
		walk_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = walk_direction * WALK_SPEED
	update_walk_pose(walk_direction, delta)
	move_and_slide()


func update_walk_pose(walk_direction: Vector2, delta: float) -> void:
	var was_walking := _step_time > 0.0
	if walk_direction == Vector2.ZERO:
		_step_time = 0.0
		if was_walking:
			queue_redraw()
		return
	if walk_direction.x != 0.0:
		facing_left = walk_direction.x < 0.0
	_step_time += delta
	queue_redraw()


func current_bob_offset() -> float:
	var step_phase := int(_step_time * STEP_RATE) % 2
	return -step_phase * STEP_BOB_PIXELS * PixelSheet.PIXEL


func _draw() -> void:
	draw_rect(Rect2(-12, 6, 24, 6), SHADOW_COLOR)
	var sprite_rect := Rect2(Vector2(-SPRITE_SIZE / 2.0, -SPRITE_SIZE + 12 + current_bob_offset()), Vector2(SPRITE_SIZE, SPRITE_SIZE))
	PixelSheet.draw_cell(self, PixelSheet.CHARACTERS, SPRITE_CELL, sprite_rect, facing_left)
