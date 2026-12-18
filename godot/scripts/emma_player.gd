extends CharacterBody2D
## A Emma (placeholder): um círculo que anda com WASD ou com as setas, vista de cima.

const WALK_SPEED := 230.0
const BODY_RADIUS := 15.0
const BODY_COLOR := Color("e07a5f")
const FACING_DOT_COLOR := Color("3d405b")
const SHADOW_COLOR := Color(0, 0, 0, 0.18)

var can_walk := true
var facing_direction := Vector2.DOWN


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var body_shape := CollisionShape2D.new()
	var body_circle := CircleShape2D.new()
	body_circle.radius = BODY_RADIUS
	body_shape.shape = body_circle
	add_child(body_shape)


func _physics_process(_delta: float) -> void:
	var walk_direction := Vector2.ZERO
	if can_walk:
		walk_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = walk_direction * WALK_SPEED
	if walk_direction != Vector2.ZERO:
		facing_direction = walk_direction.normalized()
		queue_redraw()
	move_and_slide()


func _draw() -> void:
	draw_circle(Vector2(0, 5), BODY_RADIUS, SHADOW_COLOR)
	draw_circle(Vector2.ZERO, BODY_RADIUS, BODY_COLOR)
	draw_circle(facing_direction * 8.0, 4.0, FACING_DOT_COLOR)
