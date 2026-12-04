class_name SinkingLog
extends AnimatableBody2D
## Kmeň v jazierku pri píle (kapitola VI – ozarks.tscn). Pláva a pomaly sa unáša sem a tam (drift). Keď na ňom
## Ricco stojí, kmeň sa otáča (snímky obrázka „Art“) a po sink_after sekundách sa ponorí – kto neskočí ďalej, je
## v studenej vode (ozarks.gd ráta chlad). Po chvíli vypláva späť. Jednosmerná plošinka (skupina „platform“).
## Godot docs: classes/class_animatablebody2d (sync_to_physics)

@export var width: float = 100.0
@export var drift: float = 30.0       ## px – ako ďaleko sa unáša
@export var period: float = 5.0       ## s – jedno unášanie tam a späť
@export var phase: float = 0.0
@export var sink_after: float = 1.4   ## s státia, kým sa ponorí
@export var sink_depth: float = 34.0

var _base: Vector2
var _t: float = 0.0
var _stood: float = 0.0
var _sunk: float = 0.0   ## > 0 = je pod vodou (odpočet)
var _depth: float = 0.0
var _art: Sprite2D
var _roll: float = 0.0


func _ready() -> void:
	add_to_group(&"platform")
	sync_to_physics = true
	_base = position
	_t = phase * period
	_art = get_node_or_null(^"Art") as Sprite2D


func _physics_process(delta: float) -> void:
	_t += delta
	var on: bool = _player_on()
	if _sunk > 0.0:
		_sunk -= delta
		_depth = move_toward(_depth, sink_depth, 60.0 * delta)
	else:
		_depth = move_toward(_depth, 0.0, 24.0 * delta)
		if on:
			_stood += delta
			if _stood > sink_after * 0.5 and int(_t * 8.0) % 2 == 0:
				_depth = minf(_depth + 10.0 * delta, 5.0)   # začína sa nakláňať
			if _stood >= sink_after:
				_sunk = 2.6
				_stood = 0.0
				Sfx.play(&"splash", global_position + Vector2(width / 2.0, 0), -8.0)
		else:
			_stood = maxf(0.0, _stood - delta)
	position = _base + Vector2(sin(_t * TAU / period) * drift, sin(_t * 2.1) * 1.5 + _depth)
	if on:
		_roll += delta * 6.0
	if _art:
		_art.frame = int(_roll) % 2


func _player_on() -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if p == null or not p.is_on_floor():
		return false
	var lx: float = p.global_position.x - global_position.x
	var dy: float = p.global_position.y - global_position.y
	return lx > -6.0 and lx < width + 6.0 and dy > -8.0 and dy < 8.0
