extends Node2D
## Mriežka v podlahe tunela Lower Wacker (kapitola V – streets.tscn): z mestských parovodov raz za čas syčí para.
## Cyklus: pokoj → syčanie (obláčiky, varovanie) → stĺp pary. Kto stojí v stĺpe, oparí sa (raz za výtrysk).
## Poloha uzla = stred mriežky na podlahe.
## Godot docs: classes/class_cpuparticles2d, classes/class_area2d

const VENT := preload("res://levels/level5/art/tunnel/steam_vent.png")

@export var calm_time: Vector2 = Vector2(3.0, 5.0)   ## s – pokoj medzi výtryskmi (náhodne od–do)
@export var warn_time: float = 0.9
@export var burst_time: float = 1.8
@export var height: float = 150.0                    ## px – výška stĺpa
@export var start_delay: float = 0.0
@export var player_damage: int = 1

enum Phase { CALM, WARN, BURST }

var phase: Phase = Phase.CALM
var _t: float = 0.0
var _hurt_done: bool = false
var _puffs: CPUParticles2D
var _column: CPUParticles2D
var _area: Area2D
var _player: Node2D


func _ready() -> void:
	var s := Sprite2D.new()
	s.texture = VENT
	s.position = Vector2(0, -3)
	s.z_index = 1
	add_child(s)
	_puffs = _make_particles(10, 0.7, Vector2(0, -40), 40.0, 0.7)
	_column = _make_particles(70, 1.0, Vector2(0, -height * 1.3), height * 1.1, 1.6)
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2
	_area.monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, height)
	cs.shape = r
	cs.position = Vector2(0, -height / 2.0)
	_area.add_child(cs)
	add_child(_area)
	_t = start_delay + randf_range(calm_time.x, calm_time.y)


func _make_particles(amount: int, life: float, grav: Vector2, vel: float, scale_max: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(10, 2)
	p.direction = Vector2.UP
	p.spread = 8.0
	p.initial_velocity_min = vel * 0.7
	p.initial_velocity_max = vel
	p.gravity = grav * 0.2
	p.damping_min = 20.0
	p.damping_max = 40.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0 * scale_max
	var g := Gradient.new()
	g.set_color(0, Color(0.9, 0.92, 0.95, 0.55))
	g.set_color(1, Color(0.85, 0.88, 0.92, 0.0))
	p.color_ramp = g
	p.z_index = 3
	add_child(p)
	return p


func _physics_process(delta: float) -> void:
	_t -= delta
	match phase:
		Phase.CALM:
			if _t <= 0.0:
				phase = Phase.WARN
				_t = warn_time
				_puffs.emitting = true
				if _near():
					Sfx.play(&"steam_hiss", global_position, -16.0)
		Phase.WARN:
			if _t <= 0.0:
				phase = Phase.BURST
				_t = burst_time
				_hurt_done = false
				_puffs.emitting = false
				_column.emitting = true
				if _near():
					Sfx.play(&"steam_hiss", global_position, -4.0, 0.15)
		Phase.BURST:
			if not _hurt_done:
				for b in _area.get_overlapping_bodies():
					if b.is_in_group(&"player") and b.has_method(&"take_damage"):
						_hurt_done = true
						b.take_damage(player_damage, global_position)
			if _t <= 0.0:
				phase = Phase.CALM
				_t = randf_range(calm_time.x, calm_time.y)
				_column.emitting = false


func _near() -> bool:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	return _player != null and _player.global_position.distance_to(global_position) < 700.0
