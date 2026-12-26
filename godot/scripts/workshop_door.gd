extends "res://scripts/house_interactable.gd"
## A porta da oficina, entre a entrada e a sala. Trancada, tem cadeado e a sala fica escondida (`workshop_room_cover.gd`); E tenta
## abrir, a porta balança e ela pensa numa frase que dá curiosidade. Aberta, só passa. A regra que
## destranca fica num lugar só, `is_unlocked`.

const LOCKED_PICTURE := preload("res://art/oficina/porta-trancada.png")
const OPEN_PICTURE := preload("res://art/oficina/porta-aberta.png")
## O que ela pensa a cada vez que tenta abrir, em ordem.
const LOCKED_THOUGHTS := ["Trancada...\nMas tem uma luz acesa lá dentro!", "Toc, toc, toc...\nO que será esse barulho?", "Tem alguma coisa colorida\naí dentro. O que será?"]
const THOUGHT_SECONDS := 3.5
const SHAKE_SECONDS := 0.05

var is_locked := true
var _tries := 0
var _forget_timer: Timer
var _shake: Tween


## A REGRA que destranca a oficina: mude aqui. Por enquanto, só abre para quem já resolveu algum desenho
## nela (o progresso guardado nunca fica preso atrás da porta) e no teste `--teste-oficina`.
static func is_unlocked(state: Dictionary) -> bool:
	var workshop: Dictionary = state.get("workshop", {})
	var has_progress: bool = not workshop.get("completedDrawings", []).is_empty() or workshop.get("trainingSolvedByLevel", {}).values().any(func(solved): return solved > 0)
	return has_progress or SchoolCore.WORKSHOP_TRIAL_ARG in OS.get_cmdline_user_args()


func _ready() -> void:
	super()
	_forget_timer = Timer.new()
	_forget_timer.one_shot = true
	_forget_timer.timeout.connect(func(): thought_text = "")
	add_child(_forget_timer)


func set_locked(locked: bool) -> void:
	is_locked = locked
	art_texture = LOCKED_PICTURE if locked else OPEN_PICTURE
	for door_shape in find_children("*", "CollisionShape2D", true, false):
		door_shape.set_deferred("disabled", not locked)
	queue_redraw()


func is_within_reach(point: Vector2) -> bool:
	return is_locked and super(point)


func try_to_open() -> void:
	thought_text = LOCKED_THOUGHTS[_tries % LOCKED_THOUGHTS.size()]
	_tries += 1
	_forget_timer.start(THOUGHT_SECONDS)
	GameSound.play_sound("book_place")
	if _shake != null:
		_shake.custom_step(1.0)
	var rest_x := position.x
	_shake = create_tween()
	for offset in [3.0, -3.0, 3.0, 0.0]:
		_shake.tween_property(self, "position:x", rest_x + offset, SHAKE_SECONDS)
