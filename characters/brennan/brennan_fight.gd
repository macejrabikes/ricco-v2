extends Node2D
## Boj s bratmi Brennanovcami v tanečnej sále (kapitola V – loop.gd). Spoločný pás zdravia (ui/boss_bar.gd)
## dostáva súčet zdravia oboch bratov. Tri fázy:
##   1 – striedajú sa: jeden bojuje, druhý oddychuje pri pódiu (SWAP_TIME), trafený oddychujúci sa pridá
##   2 – jeden padne → druhý sa rozzúri (Brennan.enrage)
##   3 – rozzúrenému klesne zdravie pod polovicu → zhasnú svetlá: tma, len reflektor z balkóna hľadá bossa
##       a blesky z hlavní (Brennan.lights_out)
## Po smrti sa pokračuje vo fáze, ktorú hráč dosiahol (Level5.brennan_phase, Level5.brennan_fallen).
## Godot docs: classes/class_tween, classes/class_canvasmodulate

signal health_changed(health: float, max_health: float)
signal died
signal phase_changed(phase: int)

const BOSS_BAR := preload("res://ui/boss_bar.gd")
const SWAP_TIME := 11.0
const DARK := Color(0.2, 0.17, 0.26)

@export var mickey_path: NodePath
@export var paddy_path: NodePath
@export var rest_x: float = 0.0                 ## px – kde oddychujúci brat čaká (pri pódiu)
@export var darkness_path: NodePath             ## CanvasModulate sály
@export var spotlight_path: NodePath            ## reflektor (Node2D s kužeľom) – v 3. fáze sleduje bossa
@export var lamps: Array[NodePath] = []         ## lampy sály (hat_lamp.gd) – v 3. fáze zhasnú

var mickey: Brennan
var paddy: Brennan
var phase: int = 0
var _bar
var _swap: float = SWAP_TIME
var _active: Brennan
var _survivor: Brennan
var _spot: Node2D
var _total_max: float = 1.0


func _ready() -> void:
	mickey = get_node_or_null(mickey_path) as Brennan
	paddy = get_node_or_null(paddy_path) as Brennan
	_spot = get_node_or_null(spotlight_path) as Node2D
	if _spot:
		_spot.visible = false
	for b in [mickey, paddy]:
		if b:
			b.passive = true   # kým sa boj nezačne
			b.relentless = false
	set_physics_process(false)


## Začne boj vo fáze from_phase (1 = odznova); fallen = kto padol skôr („mickey“/„paddy“) pri pokračovaní
func start(from_phase: int, fallen: String) -> void:
	_total_max = float(mickey.max_health + paddy.max_health)
	_bar = BOSS_BAR.new()
	add_child(_bar)
	_bar.track("THE BRENNAN BROTHERS", self)
	for b in [mickey, paddy]:
		b.health_changed.connect(_on_hurt)
		b.died.connect(_on_died.bind(b))
	if from_phase <= 1:
		phase = 1
		_active = mickey
		mickey.wake()
		paddy.rest(rest_x)
		phase_changed.emit(1)
	else:
		var gone: Brennan = mickey if fallen != "paddy" else paddy
		_survivor = paddy if gone == mickey else mickey
		gone.health = 0
		gone.visible = false
		gone.collision_layer = 0
		gone.process_mode = Node.PROCESS_MODE_DISABLED
		gone.state = Gangster.State.DEAD
		_survivor.enrage()
		phase = 2
		if from_phase >= 3:
			_survivor.health = ceilf(_survivor.max_health * 0.5)
			_lights_out(true)
	_on_hurt(0, 0)
	_bar._chip = _bar._value
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if phase == 1:
		_swap -= delta
		if _swap <= 0.0:
			_swap = SWAP_TIME
			var other: Brennan = paddy if _active == mickey else mickey
			if other.state != Gangster.State.DEAD and _active.state != Gangster.State.DEAD:
				_active.rest(rest_x)
				other.wake()
				_active = other
	if phase == 3 and _spot and is_instance_valid(_survivor):
		var tx: float = _survivor.global_position.x
		_spot.global_position.x = lerpf(_spot.global_position.x, tx, minf(1.0, 2.2 * delta))


func _on_hurt(_h: float, _m: float) -> void:
	var total: float = _hp(mickey) + _hp(paddy)
	health_changed.emit(total, _total_max)
	if phase == 2 and is_instance_valid(_survivor) and _survivor.health <= _survivor.max_health * 0.5 and _survivor.state != Gangster.State.DEAD:
		_lights_out(false)


func _hp(b: Variant) -> float:
	if not is_instance_valid(b) or b.state == Gangster.State.DEAD:
		return 0.0
	return maxf(b.health, 0.0)


func _on_died(b: Brennan) -> void:
	if phase == 1:
		phase = 2
		_survivor = paddy if b == mickey else mickey
		_survivor.enrage()
		phase_changed.emit(2)
		if _survivor.health <= _survivor.max_health * 0.5:
			_lights_out(false)
	elif b == _survivor:
		phase = 4
		set_physics_process(false)
		if _spot:
			create_tween().tween_property(_spot, "modulate:a", 0.0, 1.5)
		died.emit()


func _lights_out(instant: bool) -> void:
	if phase >= 3:
		return
	phase = 3
	phase_changed.emit(3)
	if _survivor:
		_survivor.lights_out = true
	for p in lamps:
		var l := get_node_or_null(p)
		if l and l.has_method(&"switch_off"):
			l.switch_off()
	var dark := get_node_or_null(darkness_path) as CanvasModulate
	if dark:
		if instant:
			dark.color = DARK
		else:
			create_tween().tween_property(dark, "color", DARK, 0.4)
	Sfx.play(&"glass_break", global_position, -6.0)
	if _spot:
		_spot.visible = true
		if _survivor:
			_spot.global_position.x = _survivor.global_position.x
		_spot.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.0 if instant else 1.2)
		tw.tween_callback(func(): Sfx.play(&"beam_clang", _spot.global_position, -4.0))
		tw.tween_property(_spot, "modulate:a", 1.0, 0.2)
