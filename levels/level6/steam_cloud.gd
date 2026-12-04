class_name SteamCloud
extends Node2D
## Para, ktorá sa periodicky vyvalí (kapitola VI – Hot Springs: fontána s horúcou vodou, kotolňa a parné kabínky
## v kúpeľoch). Cyklus: pokoj → syčanie (pár obláčikov, varovanie) → hustá para (size) → rozplynie sa.
## Kým je para hustá, je to kryt (vrstva 6 – COVER_LAYER ako mäso v mraziarni alebo para z ventilu): zastaví pohľad
## mafiánov aj guľky, Ricco ňou prejde – kto stojí v pare, toho nevidno. Nikoho neoparí.
## Poloha uzla = stred spodku oblaku (na podlahe). Godot docs: classes/class_staticbody2d, classes/class_tween

signal thick_changed(on: bool)

const COVER_LAYER := 32
const PUFF := preload("res://levels/level6/art/springs/steam.png")

@export var size: Vector2 = Vector2(110, 90)
@export var calm_time: Vector2 = Vector2(3.0, 4.5)   ## s – pokoj (náhodne od–do)
@export var warn_time: float = 0.8
@export var thick_time: float = 3.2                  ## s – hustá para (kryt)
@export var start_delay: float = 0.0
@export var always: bool = false                     ## stále hustá (kabínky s otvorenými dverami)

var thick: bool = false
var _body: StaticBody2D
var _puffs: Array[Sprite2D] = []
var _t: float = 0.0
var _phase: int = 0    ## 0 pokoj, 1 syčanie, 2 hustá, 3 rozplýva sa
var _hiss_t: float = 0.0


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(name) + int(position.x)
	var n: int = maxi(5, int(size.x * size.y / 1600.0))
	for i in n:
		var s := Sprite2D.new()
		s.texture = PUFF
		var k: float = r.randf_range(3.0, 5.0)
		s.scale = Vector2(k, k * 0.8)
		s.position = Vector2(r.randf_range(-size.x * 0.42, size.x * 0.42), -r.randf_range(size.y * 0.15, size.y * 0.85))
		s.modulate = Color(1, 1, 1, 0)
		s.z_index = 6
		add_child(s)
		_puffs.append(s)
	_body = StaticBody2D.new()
	_body.collision_layer = COVER_LAYER
	_body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	cs.shape = rect
	cs.position = Vector2(0, -size.y / 2.0)
	cs.disabled = true
	_body.add_child(cs)
	add_child(_body)
	_t = start_delay + r.randf_range(0.0, 0.6)
	if always:
		_set_thick(true)


func _physics_process(delta: float) -> void:
	if always:
		_drift(delta)
		return
	_t -= delta
	if _t > 0.0:
		if _phase == 1:
			_hiss_t -= delta
			if _hiss_t <= 0.0:
				_hiss_t = 0.12
				Burst.spawn(get_parent(), global_position + Vector2(randf_range(-size.x * 0.3, size.x * 0.3), -4), Vector2(0, -1),
						Color(0.92, 0.94, 0.96, 0.4), 1, 40.0, Vector2(0, -20), 0.8)
		if _phase == 2:
			_drift(delta)
		return
	match _phase:
		0:
			_phase = 1
			_t = warn_time
			Sfx.play(&"steam_hiss", global_position, -12.0, 0.1)
		1:
			_phase = 2
			_t = thick_time
			_set_thick(true)
		2:
			_phase = 3
			_t = 0.9
			_set_thick(false)
		_:
			_phase = 0
			_t = randf_range(calm_time.x, calm_time.y)


func _drift(delta: float) -> void:
	for s in _puffs:
		s.position.x += sin(Time.get_ticks_msec() * 0.001 + s.position.y) * 6.0 * delta


func _set_thick(on: bool) -> void:
	thick = on
	(_body.get_child(0) as CollisionShape2D).set_deferred(&"disabled", not on)
	for s in _puffs:
		var tw := create_tween()
		tw.tween_property(s, "modulate:a", 0.82 if on else 0.0, 0.5 if on else 0.9).set_delay(randf_range(0.0, 0.25))
	thick_changed.emit(on)


## Je bod (globálne) v hustej pare?
func covers(p: Vector2) -> bool:
	if not thick:
		return false
	var lp := p - global_position
	return absf(lp.x) < size.x / 2.0 and lp.y < 0.0 and lp.y > -size.y
