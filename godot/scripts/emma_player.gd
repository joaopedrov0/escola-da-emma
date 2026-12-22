extends CharacterBody2D
## A menina que anda pela casa com WASD ou com as setas, vista de cima, numa das aparências
## desenhadas à mão (`player_looks.gd`). Vira para o lado em que anda e balança um pouco a cada passo.

const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const PlayerLooks = preload("res://scripts/player_looks.gd")
const WALK_SPEED := 230.0
const BODY_RADIUS := 15.0
const SHADOW_COLOR := Color(0, 0, 0, 0.2)
## Passos por segundo e altura do balanço, em pixels da arte.
const STEP_RATE := 8.0
const STEP_BOB_PIXELS := 1

var can_walk := true
## Qual das aparências de `player_looks.gd` ela usa.
var look := PlayerLooks.DEFAULT_LOOK:
	set(new_look):
		look = new_look
		queue_redraw()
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
	draw_rect(Rect2(-15, 6, 30, 6), SHADOW_COLOR)
	var texture := PlayerLooks.look_texture(look)
	var sprite_size := texture.get_size() * PixelSheet.PIXEL
	var sprite_rect := Rect2(Vector2(-sprite_size.x / 2.0, -sprite_size.y + 12 + current_bob_offset()), sprite_size)
	if facing_left:
		# Espelha em volta do meio, para a figura não sair do lugar ao virar.
		draw_set_transform(Vector2(sprite_rect.get_center().x * 2.0, 0), 0.0, Vector2(-1, 1))
	draw_texture_rect(texture, sprite_rect, false)
	draw_set_transform(Vector2.ZERO)
