extends CharacterBody2D
## A menina que anda pela casa com WASD ou com as setas, vista de cima, na aparência que ela
## escolheu no espelho (`player_looks.gd`). Vira de frente, de costas ou de lado conforme anda, com
## os quadros de passo de cada vista; parada, fica no último lado para que andou. Cada pé que toca
## o chão faz um som de passo baixinho.

const PixelSheet = preload("res://scripts/pixel_sheet.gd")
const PlayerLooks = preload("res://scripts/player_looks.gd")
const WALK_SPEED := 230.0
const BODY_RADIUS := 15.0
const SHADOW_COLOR := Color(0, 0, 0, 0.2)
## Quadros de passo por segundo.
const STEP_RATE := 8.0
## Quadros por pisada: um som de passo a cada dois quadros.
const FRAMES_PER_FOOTSTEP := 2

var can_walk := true
## Qual das aparências de `player_looks.gd` ela usa.
var look := PlayerLooks.DEFAULT_LOOK:
	set(new_look):
		look = new_look if PlayerLooks.is_known_look(new_look) else PlayerLooks.DEFAULT_LOOK
		queue_redraw()
## Para onde ela olha: "down", "up" ou "side" (com `facing_left` para a esquerda).
var view := "down"
var facing_left := false
var _step_time := 0.0
var _last_footstep := -1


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


## Vira para o lado em que anda (o eixo mais forte manda) e conta o tempo dos passos.
func update_walk_pose(walk_direction: Vector2, delta: float) -> void:
	if walk_direction == Vector2.ZERO:
		if _step_time > 0.0:
			_step_time = 0.0
			_last_footstep = -1
			queue_redraw()
		return
	if absf(walk_direction.x) > absf(walk_direction.y):
		view = "side"
		facing_left = walk_direction.x < 0.0
	else:
		view = "down" if walk_direction.y > 0.0 else "up"
	_step_time += delta
	play_footstep_on_new_step()
	queue_redraw()


## Toca o passo quando um pé novo toca o chão (o primeiro logo ao começar a andar).
func play_footstep_on_new_step() -> void:
	var footstep := int(_step_time * STEP_RATE) / FRAMES_PER_FOOTSTEP
	if footstep != _last_footstep:
		_last_footstep = footstep
		GameSound.play_sound("step")


## Quadro do passo agora: parada fora do andar, senão o ciclo da vista.
func current_frame() -> int:
	if _step_time <= 0.0:
		return 0
	var cycle: Array = PlayerLooks.WALK_CYCLES[view]
	return cycle[int(_step_time * STEP_RATE) % cycle.size()]


func _draw() -> void:
	draw_rect(Rect2(-15, 6, 30, 6), SHADOW_COLOR)
	var texture := PlayerLooks.frame_texture(look, view, current_frame())
	var sprite_size := texture.get_size() * PixelSheet.PIXEL
	var sprite_rect := Rect2(Vector2(-sprite_size.x / 2.0, -sprite_size.y + 12), sprite_size)
	if view == "side" and facing_left:
		# Espelha em volta do meio, para a figura não sair do lugar ao virar.
		draw_set_transform(Vector2(sprite_rect.get_center().x * 2.0, 0), 0.0, Vector2(-1, 1))
	draw_texture_rect(texture, sprite_rect, false)
	draw_set_transform(Vector2.ZERO)
