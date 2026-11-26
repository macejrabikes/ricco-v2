class_name Brennan
extends Gangster
## Bratia Brennanovci – boss kapitoly V v tanečnej sále (levels/level5/loop.gd, boj riadi brennan_fight.gd).
## Mickey (kind „mickey“): rýchly, s nožom (bat.png – segmentované ruky). Paddy (kind „paddy“): pomalý, brokovnica.
## Oproti obyčajnému mafiánovi: signály pre pás zdravia (ui/boss_bar.gd), nedá sa potichu zneškodniť,
## vie „oddychovať“ (rest – stojí bokom a čaká, kým brat bojuje) a rozzúriť sa (enrage – keď brat padne).
## V tme (3. fáza) mu pri výstrele blysne ústie – jediné, čo vidno okrem reflektora. Godot docs: classes/class_characterbody2d

signal health_changed(health: float, max_health: float)
signal died

const GLOW := preload("res://levels/level1/art/glow.png")

var resting: bool = false
var enraged: bool = false
var lights_out: bool = false


func _ready() -> void:
	super()
	relentless = true
	drops_weapon = false


## Brata nechá bojovať – odíde k x a čaká (prestane si Ricca všímať, kým ho niekto netrafí)
func rest(x: float) -> void:
	if state == State.DEAD:
		return
	resting = true
	passive = true
	relentless = false
	stationary = false
	_aggro = 0.0
	shots_left = 0
	laser.visible = false
	if state not in [State.STUN]:
		state = State.PATROL
		timer = 99.0
	goto_x = x


## Do boja (striedanie bratov alebo zásah počas oddychu)
func wake() -> void:
	if state == State.DEAD:
		return
	resting = false
	passive = false
	relentless = true
	stationary = false
	goto_x = NAN
	_aggro = 3.0
	if state in [State.PATROL, State.IDLE, State.INVESTIGATE]:
		_alert()


## Brat padol – rýchlejší, častejšie útočí, červenkastý nádych
func enrage() -> void:
	if state == State.DEAD or enraged:
		return
	enraged = true
	wake()
	walk_speed *= 1.4
	run_speed *= 1.35
	aim_time *= 0.6
	windup_time *= 0.7
	recover_time *= 0.6
	cooldown *= 0.55
	if weapon:
		pellets += 2
	Burst.spawn(get_tree().current_scene, global_position + Vector2(0, -50), Vector2.UP, Color(1.0, 0.4, 0.3), 14, 90.0)
	var tw := create_tween()
	tw.tween_property(rig, "modulate", Color(1.35, 0.8, 0.75), 0.6)
	_base_tint = Color(1.35, 0.8, 0.75)


func take_hit(damage: float, dir: Vector2, blood: bool = true) -> void:
	if state == State.DEAD:
		return
	if resting:
		wake()   # trafený pri oddychu – ide do boja hneď
	super(damage, dir, blood)
	health_changed.emit(maxf(health, 0.0), float(max_health))
	if state == State.DEAD:
		died.emit()


## Boss sa nedá zneškodniť potichu – ani omráčený klobúkom
func can_takedown(_from_x: float) -> bool:
	return false


## Šmykom ho podkopneš, ale vstane rýchlejšie
func trip(dir: float) -> bool:
	var t := trip_time
	trip_time = 0.8
	var r := super(dir)
	trip_time = t
	return r


func _fire() -> void:
	super()
	if lights_out:   # v tme blysne celé okolie
		var g := Sprite2D.new()
		g.texture = GLOW
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = m
		g.modulate = Color(1.0, 0.8, 0.5, 0.9)
		g.scale = Vector2(3.5, 3.5)
		g.z_index = 30
		get_tree().current_scene.add_child(g)
		g.global_position = muzzle.global_position
		var tw := g.create_tween()
		tw.tween_property(g, "modulate:a", 0.0, 0.25)
		tw.tween_callback(g.queue_free)
