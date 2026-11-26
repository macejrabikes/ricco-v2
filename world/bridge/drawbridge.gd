class_name Drawbridge
extends AnimatableBody2D
## Zdvíhací (baskulový) most cez Chicago River – kapitola V. Krídlo sa točí okolo pántu (poloha uzla = pánt
## na vrchu mostovky), side = kam krídlo trčí (+1 doprava). Cyklus:
##   dole (down_time) → zvonček a červené svetlo (WARN_TIME) → zdvíha sa (move_time) → hore (up_time) → klesá → dole…
## Ricco na krídle ide s ním (AnimatableBody2D, sync_to_physics) – kým je krídlo strmé do ~50°, dá sa po ňom vybehnúť
## ako po rampe, potom sa z neho zošmykne. Páka v búdke (lever = true – InteractSpot „PULL“) krídlo spustí dole
## a podrží ho hold_time sekúnd (a zvonček zmĺkne). Nepriatelia na moste nechodia.
## Godot docs: classes/class_animatablebody2d, classes/class_tween

signal state_changed(up: bool)

enum Phase { DOWN, WARN, RAISE, UP, LOWER, HELD }

const LEAF := preload("res://world/bridge/art/leaf.png")
const COUNTER := preload("res://world/bridge/art/counterweight.png")
const SIGNAL := preload("res://world/bridge/art/signal.png")
const LEVER := preload("res://world/bridge/art/lever.png")
const WARN_TIME := 1.6
const DECK_Y := 26.0          ## px – vrch mostovky v obrázku krídla
const DECK_H := 8.0

@export_range(-1.0, 1.0, 2.0) var side: float = 1.0
@export var length: float = 240.0          ## px – dĺžka krídla (obrázok sa natiahne)
@export var max_deg: float = 72.0
@export var down_time: float = 6.0
@export var up_time: float = 4.0
@export var move_time: float = 2.6
@export var start_offset: float = 0.0      ## s – posun cyklu (dva mosty za sebou nejdú naraz)
@export var lever: bool = true             ## páka pri pánte (búdka) – podrží most dole
@export var lever_offset: Vector2 = Vector2(-60, 0)   ## kde je páka (od pántu, otočené podľa side)
@export var hold_time: float = 8.0

var phase: Phase = Phase.DOWN
var _t: float = 0.0
var _angle: float = 0.0       ## 0 = dole, 1 = hore
var _signal: Sprite2D
var _lever_sprite: Sprite2D
var _spot: InteractSpot
var _bell_t: float = 0.0


func _ready() -> void:
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(length, DECK_H)
	cs.shape = r
	cs.position = Vector2(side * length / 2.0, DECK_H / 2.0)
	add_child(cs)
	var s := Sprite2D.new()
	s.texture = LEAF
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, minf(length, LEAF.get_width()), LEAF.get_height())
	s.scale = Vector2(side * length / s.region_rect.size.x, 1.0)
	s.position = Vector2(0, -DECK_Y)
	add_child(s)
	var cw := Sprite2D.new()   # protiváha pod pántom – nehýbe sa s krídlom (je v pilieri)
	cw.texture = COUNTER
	cw.top_level = true
	cw.z_index = -1
	add_child(cw)
	cw.global_position = global_position + Vector2(-side * 20.0, DECK_H + 22.0)
	_signal = Sprite2D.new()
	_signal.texture = SIGNAL
	_signal.hframes = 2
	_signal.top_level = true
	add_child(_signal)
	_signal.global_position = global_position + Vector2(-side * 6.0, -40.0)
	if lever:
		_make_lever()
	_t = down_time - start_offset
	if _t <= 0.0:
		_t += down_time + up_time + 2.0 * move_time + WARN_TIME


func _make_lever() -> void:
	var at: Vector2 = global_position + Vector2(lever_offset.x * side, lever_offset.y)
	_lever_sprite = Sprite2D.new()
	_lever_sprite.texture = LEVER
	_lever_sprite.hframes = 2
	_lever_sprite.centered = false
	_lever_sprite.top_level = true
	_lever_sprite.z_index = -2
	add_child(_lever_sprite)
	_lever_sprite.global_position = at + Vector2(-8, -24)
	_spot = InteractSpot.new()
	_spot.verb = "PULL"
	_spot.once = false
	_spot.top_level = true
	_spot.glow_target = _spot.get_path_to(_lever_sprite) if _spot.is_inside_tree() else NodePath()
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(28, 40)
	cs.shape = r
	cs.position = Vector2(0, -20)
	_spot.add_child(cs)
	add_child(_spot)
	_spot.global_position = at
	_spot.used.connect(hold)


## Páka: krídlo ide dole (ak je hore) a ostane dole hold_time sekúnd
func hold() -> void:
	Sfx.play(&"pump_back", _lever_sprite.global_position if _lever_sprite else global_position, -2.0)
	if _lever_sprite:
		_lever_sprite.frame = 1
	if phase in [Phase.RAISE, Phase.UP]:
		phase = Phase.LOWER
		_t = move_time * _angle
	elif phase in [Phase.DOWN, Phase.WARN, Phase.HELD]:
		phase = Phase.HELD
		_t = hold_time


func is_down() -> bool:
	return _angle < 0.05


func _physics_process(delta: float) -> void:
	_t -= delta
	match phase:
		Phase.DOWN, Phase.HELD:
			_angle = 0.0
			_signal.frame = 0
			if _t <= 0.0:
				if phase == Phase.HELD and _lever_sprite:
					_lever_sprite.frame = 0
				phase = Phase.WARN
				_t = WARN_TIME
				_bell_t = 0.0
		Phase.WARN:
			_signal.frame = int(_t * 6.0) % 2
			_bell_t -= delta
			if _bell_t <= 0.0:
				_bell_t = 0.5
				_sound(&"train_bell", -10.0)
			if _t <= 0.0:
				phase = Phase.RAISE
				_t = move_time
				_sound(&"crane_motor", -6.0)
				state_changed.emit(true)
		Phase.RAISE:
			_signal.frame = 1
			_angle = 1.0 - clampf(_t / move_time, 0.0, 1.0)
			if _t <= 0.0:
				phase = Phase.UP
				_t = up_time
				_sound(&"beam_clang", -6.0)
		Phase.UP:
			_angle = 1.0
			_signal.frame = 1
			if _t <= 0.0:
				phase = Phase.LOWER
				_t = move_time
				_sound(&"crane_motor", -6.0)
		Phase.LOWER:
			_angle = clampf(_t / move_time, 0.0, 1.0)
			if _t <= 0.0:
				_angle = 0.0
				if phase == Phase.LOWER and _lever_sprite and _lever_sprite.frame == 1:
					phase = Phase.HELD
					_t = hold_time
				else:
					phase = Phase.DOWN
					_t = down_time
				_sound(&"beam_clang", -4.0)
				state_changed.emit(false)
	var eased: float = _angle * _angle * (3.0 - 2.0 * _angle)
	rotation = -side * deg_to_rad(max_deg) * eased


func _sound(s: StringName, db: float) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p and p.global_position.distance_to(global_position) < 700.0:
		Sfx.play(s, global_position, db)
