class_name Handcar
extends AnimatableBody2D
## Drezina na úzkokoľajke (kapitola VI – ozarks.tscn, naháňačka do lesa). Uzol = ľavý koniec plošiny (vrch y = 0).
##   Riccova (enemy = false): po start() ide doprava rýchlosťou speed, kým na nej Ricco stojí (pumpuje páku sám);
##     zastaví na stop_x alebo pred prekážkou na koľaji (skupina „track_block“ – zvalené kmene, log_drop.gd).
##   Deaconova (enemy = true): dobieha Riccovu drezinu (lead) na odstup gap, posádka (crew – mafiáni stojaci na nej)
##     strieľa. Keď narazí do prekážky rýchlo, prevráti sa: posádka je mŕtva (signál crashed).
## Godot docs: classes/class_animatablebody2d (sync_to_physics)

signal crashed
signal stopped_at_end

@export var speed: float = 110.0
@export var width: float = 100.0
@export var enemy: bool = false
@export var lead_path: NodePath
@export var gap: float = 170.0
@export var stop_x: float = 1.0e9      ## px – ľavý koniec drezinky tu zastaví (koniec trate)
@export var crew: Array[NodePath] = []

var running: bool = false
var wrecked: bool = false
var v: float = 0.0
var _lead: Handcar
var _art: Sprite2D
var _pump: float = 0.0
var _amb: Node
var _ended: bool = false


func _ready() -> void:
	add_to_group(&"platform")
	sync_to_physics = true
	_lead = get_node_or_null(lead_path) as Handcar
	_art = get_node_or_null(^"Art") as Sprite2D


func start() -> void:
	running = true


func _physics_process(delta: float) -> void:
	if wrecked or not running:
		v = 0.0
		_sound(false)
		return
	var want: float = 0.0
	if enemy:
		if _lead:
			var tx: float = _lead.position.x - gap
			want = clampf((tx - position.x) * 2.0, -40.0, speed)
			if absf(tx - position.x) < 6.0:
				want = _lead.v
	elif _player_on():
		want = speed
	v = move_toward(v, want, 160.0 * delta)
	var nx: float = position.x + v * delta
	# koniec trate
	if nx > stop_x:
		nx = stop_x
		v = 0.0
		if not _ended and not enemy:
			_ended = true
			stopped_at_end.emit()
	# prekážka na koľaji (zvalené kmene): Deaconova drezina sa o ňu prevráti, Riccova pred ňou zastaví
	for b in get_tree().get_nodes_in_group(&"track_block"):
		if not b.get(&"blocking"):
			continue
		var bx: float = float(b.get(&"block_x"))
		var bw: float = float(b.get(&"pile_width"))
		var hits: bool = nx + width > bx and position.x < bx + bw
		if not hits:
			continue
		if enemy:
			_crash()
			nx = minf(nx, maxf(position.x, bx - width))
		elif position.x + width <= bx + 2.0:   # Riccova narazí len spredu (keď kmene spadnú na ňu, ide ďalej)
			nx = bx - width
		v = 0.0
	var dx: float = nx - position.x
	position.x = nx
	_carry_crew(dx)
	_sound(absf(v) > 5.0)
	if _art and absf(v) > 5.0:
		_pump += delta * absf(v) / 60.0
		_art.frame = int(_pump) % 2


## Posádka ide s drezinou a neodíde z nej (stoja pri páke, kým drezina nenarazí)
func _carry_crew(dx: float) -> void:
	for p in crew:
		var g := get_node_or_null(p) as Gangster
		if g == null or g.state == Gangster.State.DEAD or g.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var x: float = g.global_position.x + dx
		g.global_position.x = clampf(x, global_position.x + 14.0, global_position.x + width - 14.0)
		if g.global_position.y > global_position.y + 4.0:   # spadol – postaví ho späť na plošinu
			g.global_position.y = global_position.y - 1.0


func _sound(on: bool) -> void:
	if on and not is_instance_valid(_amb):
		_amb = Sfx.loop(&"rail_clank", self, Vector2(width / 2.0, -10.0), -10.0, &"SFX")
	elif not on and is_instance_valid(_amb):
		_amb.queue_free()


func _player_on() -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if p == null or int(p.get(&"state")) == 3:
		return false
	var lx: float = p.global_position.x - global_position.x
	var dy: float = p.global_position.y - global_position.y
	return lx > -4.0 and lx < width + 4.0 and dy > -20.0 and dy < 6.0


## Náraz do zvalených kmeňov: drezina sa prevráti, posádka letí
func _crash() -> void:
	if wrecked:
		return
	wrecked = true
	Sfx.play(&"metal_crash", global_position + Vector2(width, -10), 0.0)
	Sfx.play(&"crate_break", global_position + Vector2(width, -10), -4.0)
	for p in crew:
		var g := get_node_or_null(p) as Gangster
		if g and g.state != Gangster.State.DEAD:
			g.take_hit(99.0, Vector2(1.0, -0.8).normalized())
	if _art:
		var tw := create_tween()
		tw.tween_property(_art, "rotation", 0.35, 0.25)
	crashed.emit()
