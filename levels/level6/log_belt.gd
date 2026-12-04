class_name LogBelt
extends Node2D
## Pásový dopravník na píle (kapitola VI – ozarks.tscn). Pás je zapustený v podlahe (vrch = podlaha, y uzla) a vezie
## všetko, čo na ňom stojí – Ricca aj mafiánov – rovno do kotúčovej píly (saw_blade.gd) na konci: kto stojí na páse,
## toho posúva rýchlosťou speed (k jeho vlastnej chôdzi). Obrázok pásu (dieťa „Art“) sa posúva, kmene (deti „Log*“)
## idú s pásom a v píle zmiznú (začnú znova na začiatku). Páka (stop) pás zastaví. Uzol je na ľavom konci.
## Godot docs: classes/class_characterbody2d (move_and_collide)

@export var speed: float = 70.0     ## px/s – kladné = doprava
@export var length: float = 600.0   ## px

var running: bool = true
var _art: Sprite2D
var _logs: Array[Node2D] = []
var _amb: Node


func _ready() -> void:
	_art = get_node_or_null(^"Art") as Sprite2D
	for c in get_children():
		if c is Node2D and String(c.name).begins_with("Log"):
			_logs.append(c)
	_amb = Sfx.loop(&"conveyor", self, Vector2(length / 2.0, -8.0), -14.0, &"SFX")


func stop() -> void:
	if not running:
		return
	running = false
	if is_instance_valid(_amb):
		_amb.queue_free()
	Sfx.play(&"brakes", global_position + Vector2(length / 2.0, 0), -8.0)


func _physics_process(delta: float) -> void:
	if not running:
		return
	if _art:
		_art.region_rect.position.x = fposmod(_art.region_rect.position.x - speed * delta, 64.0)
	_carry(get_tree().get_first_node_in_group(&"player") as CharacterBody2D, delta)
	for g in get_tree().get_nodes_in_group(&"enemies"):
		var gn := g as Gangster
		if gn and gn.state != Gangster.State.DEAD and gn.process_mode != Node.PROCESS_MODE_DISABLED:
			_carry(gn, delta)
	for l in _logs:
		var x: float = l.position.x + speed * delta
		var w: float = 110.0
		if speed > 0.0 and x > length:
			x = -w
		elif speed < 0.0 and x < -w:
			x = length
		l.position.x = x
		l.visible = x > -w * 0.5 and x < length - w * 0.5


## Kto stojí na páse (na zemi, nad pásom), toho posunie
func _carry(b: CharacterBody2D, delta: float) -> void:
	if b == null or not b.is_on_floor():
		return
	var lx: float = b.global_position.x - global_position.x
	if lx < 0.0 or lx > length or absf(b.global_position.y - global_position.y) > 4.0:
		return
	if b.is_in_group(&"player") and (b.get(&"in_cutscene") or int(b.get(&"state")) == 3):
		return
	b.move_and_collide(Vector2(speed * delta, 0.0))
