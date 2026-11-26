class_name WindZone
extends Node2D
## Vietor od jazera Michigan (kapitola V – Chicago, „The Windy City“). Obdĺžnik v scéne (poloha uzla = ľavý horný roh,
## size = šírka × výška), v ktorom občas zaduje náraz vetra:
##   ticho (calm_time) → varovanie (warn_time: zahvízda, prvé noviny a vločky letia) → náraz (gust_time) → ticho…
## Náraz posúva Ricca (characters/ricco/ricco.gd → drift): vo vzduchu naplno, na zemi slabšie (ground_factor),
## prikrčený (C) sa na zemi zaprie a nepohne ho. Svetlica (weapons/flare/flare_projectile.gd) sa vo vetre stáča.
## Sneh (world/wind/snow.gd) aj noviny (world/wind/newspaper.gd) letia podľa sily vetra – vidno, kedy príde náraz.
## Sila sa mení plynulo (power 0 → 1), stály vánok = steady (podiel z strength aj mimo nárazu).
## Godot docs: classes/class_node2d, tutorials/physics/using_character_body_2d

signal gust_started
signal gust_ended

enum Phase { CALM, WARN, GUST }

@export var size: Vector2 = Vector2(800, 600)
@export_range(-1.0, 1.0, 2.0) var direction: float = 1.0   ## +1 = fúka doprava, -1 = doľava
@export var strength: float = 95.0            ## px/s – o toľko posúva Ricca vo vzduchu pri plnom nápore
@export var ground_factor: float = 0.45       ## podiel na zemi (prikrčený = 0)
@export var steady: float = 0.0               ## 0–1 – stály vánok aj mimo nárazu
@export var calm_time: Vector2 = Vector2(4.5, 7.5)
@export var warn_time: float = 1.3
@export var gust_time: Vector2 = Vector2(2.4, 3.4)
@export var start_delay: float = 2.0          ## s po načítaní, kým príde prvé varovanie
@export var sound: bool = true                ## zahvízda pri varovaní (vo vnútri budov vypnúť)

static var _zones: Array[WindZone] = []

var phase: Phase = Phase.CALM
var power: float = 0.0        ## 0–1, plynulo
var _t: float = 0.0
var _gust_len: float = 3.0


func _enter_tree() -> void:
	_zones.append(self)


func _exit_tree() -> void:
	_zones.erase(self)


func _ready() -> void:
	add_to_group(&"wind")
	_t = start_delay + randf() * 0.8


## Posun Ricca (px/s) na mieste pos – súčet všetkých zón, v ktorých stojí
static func drift(pos: Vector2, on_floor: bool, braced: bool) -> float:
	var x: float = 0.0
	for z in _zones:
		if z.contains(pos):
			var k: float = (z.ground_factor if on_floor else 1.0) * (0.0 if braced and on_floor else 1.0)
			x += z.direction * z.strength * z.level() * k
	return x


## Vietor na mieste pos (px/s) – pre svetlicu, sneh, noviny
static func force_at(pos: Vector2) -> Vector2:
	var f := Vector2.ZERO
	for z in _zones:
		if z.contains(pos):
			f.x += z.direction * z.strength * z.level()
	return f


## Vietor pri pos ako číslo −1…1 (smer × sila) – sneh a noviny sledujú kameru
static func level_at(pos: Vector2) -> float:
	var v: float = 0.0
	for z in _zones:
		if z.contains(pos):
			v += z.direction * z.level()
	return clampf(v, -1.0, 1.0)


func contains(pos: Vector2) -> bool:
	return Rect2(global_position, size).has_point(pos)


## Sila vetra 0–1 (stály vánok + náraz)
func level() -> float:
	return clampf(steady + power * (1.0 - steady), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_t -= delta
	match phase:
		Phase.CALM:
			power = move_toward(power, 0.0, delta * 1.2)
			if _t <= 0.0:
				phase = Phase.WARN
				_t = warn_time
				if sound and _player_inside(200.0):
					Sfx.play(&"wind_gust", Vector2.INF, -8.0, 0.1, &"Ambience")
		Phase.WARN:
			power = move_toward(power, 0.25, delta * 0.5)
			if _t <= 0.0:
				phase = Phase.GUST
				_gust_len = randf_range(gust_time.x, gust_time.y)
				_t = _gust_len
				gust_started.emit()
		Phase.GUST:
			power = move_toward(power, 1.0, delta * 2.5)
			if _t <= 0.0:
				phase = Phase.CALM
				_t = randf_range(calm_time.x, calm_time.y)
				gust_ended.emit()


func _player_inside(margin: float) -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	return p != null and Rect2(global_position, size).grow(margin).has_point(p.global_position)
