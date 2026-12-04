class_name SawBlade
extends Node2D
## Kotúčová píla (kapitola VI – píla v ozarks.tscn): kotúč (dieťa „Blade“, stred v pôvode uzla) sa točí a kto sa ho
## dotkne, toho porež: Ricco stratí HURT kúskov zdravia a odletí späť, mafián je na mieste mŕtvy. Páka pásu ju
## zastaví (stop). Zásahová oblasť sa stavia sama (polomer radius). Godot docs: classes/class_area2d

@export var radius: float = 26.0
@export var spin: float = 14.0         ## rad/s
@export var hurt: int = 2

var running: bool = true
var _blade: Node2D
var _area: Area2D
var _cd: float = 0.0
var _spin: float


func _ready() -> void:
	_spin = spin
	_blade = get_node_or_null(^"Blade") as Node2D
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2 | 4
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	cs.shape = c
	_area.add_child(cs)
	add_child(_area)
	Sfx.loop(&"crane_motor", self, Vector2.ZERO, -16.0, &"SFX")


func stop() -> void:
	running = false


func _physics_process(delta: float) -> void:
	_spin = move_toward(_spin, spin if running else 0.0, 6.0 * delta)
	if _blade:
		_blade.rotation += _spin * delta
	if not running or _spin < 4.0:
		return
	_cd -= delta
	for b in _area.get_overlapping_bodies():
		if b.is_in_group(&"player"):
			if _cd > 0.0 or int(b.get(&"state")) == 3:
				continue
			_cd = 1.0
			b.take_damage(hurt, global_position)
			var dir: float = signf(b.global_position.x - global_position.x)
			b.velocity = Vector2((dir if dir != 0.0 else -1.0) * 260.0, -260.0)
			Sfx.play(&"carcass_hit", global_position, -2.0)
			Burst.spawn(get_parent(), b.global_position + Vector2(0, -20), Vector2.UP, Color(0.7, 0.1, 0.1), 10, 120.0)
		elif b is Gangster and (b as Gangster).state != Gangster.State.DEAD:
			(b as Gangster).take_hit(99.0, Vector2(signf(b.global_position.x - global_position.x), -0.5).normalized())
			Sfx.play(&"carcass_hit", global_position, -2.0)
