class_name Deacon
extends Gangster
## Deacon Ames – boss kapitoly VI na moste nad roklinou (levels/level6/ozarks.gd riadi fázy). Starý lovec v čiernom
## prachovníku s Winchestrom 1894: tri rany za sebou (burst_count), potom prebíja (cooldown) – vtedy je chvíľa na útok.
## Oproti obyčajnému mafiánovi: signály pre pás zdravia (ui/boss_bar.gd), nedá sa potichu zneškodniť,
##   fog = 2. fáza: v pare z lokomotívy ho nevidno – blysne sa len pri výstrele (a keď horí svetlica alebo beží
##         spomalenie času), počas prebíjania sa v hmle presunie inam (spots),
##   shielded = 3. fáza: zalezie do kabíny lokomotívy, guľky od nej odskakujú.
## Godot docs: classes/class_characterbody2d, classes/class_tween

signal health_changed(health: float, max_health: float)
signal died

const GLOW := preload("res://levels/level1/art/glow.png")
const ANCHOR_SPAN := 36.0
const LINES := ["THE LORD GIVETH...", "COME OUT, BOY.", "I BURIED BETTER MEN THAN YOU.", "HOLD STILL NOW.",
		"SALVATORE PAYS BY THE HEAD.", "THIS IS GOD'S COUNTRY, CITY BOY."]

var fog: bool = false
var shielded: bool = false
var spots: Array[float] = []        ## x, kam sa v hmle presúva
var anchor_x: float = NAN            ## drží sa pri kryte (±ANCHOR_SPAN) – neodíde za Riccom
var _shots: int = 0
var _seen_t: float = 0.0             ## s – ako dlho ho ešte vidno (po výstrele)
var _move_tw: Tween
var _talk_t: float = 6.0


func _ready() -> void:
	super()
	relentless = true
	drops_weapon = false


func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		return
	if not is_nan(anchor_x) and not (_move_tw and _move_tw.is_running()):
		global_position.x = clampf(global_position.x, anchor_x - ANCHOR_SPAN, anchor_x + ANCHOR_SPAN)
	_seen_t -= delta
	var a: float = 1.0
	if fog:
		a = 1.0 if (_seen_t > 0.0 or _revealed()) else 0.08
	rig.modulate.a = move_toward(rig.modulate.a, a, delta * (8.0 if a > rig.modulate.a else 2.5))
	if laser:
		laser.modulate.a = 0.0 if fog and a < 0.5 else 1.0
	_talk_t -= delta
	if _talk_t <= 0.0 and not passive:
		_talk_t = randf_range(7.0, 11.0)
		var s := get_tree().current_scene
		if s and s.has_method(&"_speak"):
			s._speak(self, LINES.pick_random(), 86.0)


## Svetlica blízko alebo spomalenie času – v hmle ho vidno
func _revealed() -> bool:
	var p := get_tree().get_first_node_in_group(&"player")
	if p and p.get(&"focus") and p.focus.active:
		return true
	for n in get_tree().current_scene.get_children():
		if n is FlareShot and (n as Node2D).global_position.distance_to(global_position) < 240.0:
			return true
	return false


func _fire() -> void:
	super()
	_seen_t = 0.5
	var g := Sprite2D.new()   # záblesk ústia – v hmle jediné, čo vidno
	g.texture = GLOW
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = m
	g.modulate = Color(1.0, 0.8, 0.5, 0.9)
	g.scale = Vector2(2.2, 2.2)
	g.z_index = 30
	get_tree().current_scene.add_child(g)
	g.global_position = muzzle.global_position
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.3)
	tw.tween_callback(g.queue_free)
	_shots += 1
	if _shots % maxi(1, burst_count) == 0:
		_reload.call_deferred()


## Po troch ranách prebíja – cvaká náboje do zásobníka; v hmle sa medzitým presunie
func _reload() -> void:
	await get_tree().create_timer(0.35, false).timeout
	if state == State.DEAD:
		return
	var s := get_tree().current_scene
	if s and s.has_method(&"_speak"):
		s._speak(self, "*RELOADING*", 80.0)
	for i in 3:
		Sfx.play(&"shell_insert", global_position, -6.0)
		await get_tree().create_timer(0.45, false).timeout
		if state == State.DEAD:
			return
	if fog and not spots.is_empty():
		var x: float = spots.pick_random()
		for i in 3:
			if absf(x - global_position.x) > 60.0:
				break
			x = spots.pick_random()
		if _move_tw and _move_tw.is_valid():
			_move_tw.kill()
		anchor_x = x
		_move_tw = create_tween()
		_move_tw.tween_property(self, "global_position:x", x, 0.9).set_trans(Tween.TRANS_SINE)


func take_hit(damage: float, dir: Vector2, blood: bool = true) -> void:
	if state == State.DEAD:
		return
	if shielded:
		Sfx.play(&"ricochet_1", global_position + Vector2(0, -40), -6.0, 0.15)
		Burst.spawn(get_tree().current_scene, global_position + Vector2(0, -40), -dir, Color(1.0, 0.85, 0.5), 4, 90.0)
		return
	_seen_t = 0.6
	super(damage, dir, blood)
	health_changed.emit(maxf(health, 0.0), float(max_health))
	if state == State.DEAD:
		died.emit()


func take_hit_at(damage: float, dir: Vector2, pos: Vector2) -> void:
	if shielded:
		take_hit(damage, dir)
		return
	super(damage, dir, pos)


## Boss sa nedá zneškodniť potichu
func can_takedown(_from_x: float) -> bool:
	return false


func trip(dir: float) -> bool:
	var t := trip_time
	trip_time = 0.7
	var r := super(dir)
	trip_time = t
	return r
