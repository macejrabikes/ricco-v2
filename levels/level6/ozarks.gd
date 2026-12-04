extends Level6
## Kapitola VI – scéna C: Ozarky za úsvitu. Jedna scéna bez načítavania (píše ju _art_src/ch6/build_ozarks.py,
## obrázky _art_src/ch6/art_ozarks6.py a art_people6.py). Kamera mení hranice cez world/fx/camera_zone.gd.
##   A píla Ozark Timber Co.: pásy vezú Ricca do kotúčových píl (log_belt.gd, saw_blade.gd – páka STOP ich zastaví),
##     dolná lávka s ostreľovačom, horná lávka je tichšia (fotka), rebrík za chrbát ostreľovača.
##   B jazierko s guľatinou: kmene sa unášajú a pod Riccom sa ponoria (sinking_log.gd), voda je studená (chlad ako
##     v kapitole V). Suchá cesta: výložník žeriavu (fotka), ale vidno naň zo strechy depa.
##   C depo: Mancini nasadne do lokomotívy Shay a odíde („Deacon! Keep him off my back!“), ostreľovač na streche.
##   D drezina (handcar.gd): ide, kým na nej Ricco stojí; zozadu dobieha Deaconova drezina s dvoma mužmi.
##     Vozeň s guľatinou (log_drop.gd): prestrelená reťaz zvalí kmene na koľaj – Deaconova drezina sa o ne prevráti.
##   Most nad roklinou: boss Deacon Ames (characters/deacon/deacon.gd), tri fázy:
##     1 – strieľa spoza kopy kmeňov, po troch ranách prebíja; 2 – lokomotíva vypustí paru, Deacona vidno len pri
##     výstrele (svetlica, spomalenie); 3 – zalezie do kabíny a zapáli most: dynamit pod dve označené podpery
##     (pier_charge.gd) → most sa zrúti aj s vlakom. Roklina: ranený Mancini, pozvánka (denník), výstrel zhora, koniec.
## Checkpointy (Level6.checkpoint): 19 ústie tunela, 20 jazierko, 21 depo, 22 drezina, 23 most, 24 roklina.
## Godot docs: classes/class_canvasmodulate, classes/class_tween, classes/class_animatablebody2d

const MAP := Rect2i(0, -900, 13600, 1900)
const INVITE := preload("res://levels/level6/art/ozarks/invite_big.png")
const PORTRAIT_MANCINI := preload("res://world/npc/art/portrait_mancini.png")
const PORTRAIT_RICCO := preload("res://characters/don/portrait_ricco.png")
const PORTRAIT_GHOST := preload("res://characters/don/portrait_ghost.png")
const FIRE := preload("res://levels/level4/fire_wall.gd")
const BOSS_BAR := preload("res://ui/boss_bar.gd")
const MANCINI := "MANCINI"
const RICCO := "RICCO"
const GHOST := "DON VITO"
const POND := Rect2(2600, 40, 1600, 180)
const COLD_GRACE := 2.5      ## s vo vode, kým začne mrznúť
const COLD_EVERY := 2.2
const GORGE_Y := 900.0
const FIRE_FROM := 10760.0   ## px – odtiaľ sa oheň šíri doľava
const FIRE_TO := 9720.0      ## px – po túto čiaru (útes ostane bezpečný)
const FIRE_STEP := 40.0
const FIRE_EVERY := 1.4      ## s na jeden krok ohňa
const DEACON_COVER := [9850.0, 10050.0, 10250.0, 10420.0]   ## kam sa Deacon v hmle presúva
const DEACON_CAB := 10900.0
const TINT_OUT := Color(0.86, 0.8, 0.9)
const TINT_MILL := Color(0.78, 0.7, 0.66)
const TINT_GORGE := Color(0.62, 0.64, 0.76)

const EMERGE: Array[String] = [
	"Daylight. Pine trees, sawdust and a narrow-gauge track heading into the hills.",
	"Mancini came this way. The money's on a train somewhere up there.",
]
const MANCINI_TALK := [
	[MANCINI, "Vito's boy. You don't quit, do you."],
	[RICCO, "Who's 'the one above', Salvatore?"],
	[MANCINI, "Vito was never the top, boy. Just a branch."],
	[MANCINI, "There's a table. Seven chairs. Vito wanted a chair. They gave him a grave instead."],
	[RICCO, "Who sits at the table?"],
	[MANCINI, "Inside pocket. Read it yourself... I'm done carrying it."],
]
const INVITE_THOUGHT: Array[String] = [
	"Atlantic City. A quiet meeting of old friends.",
	"Bring the Chicago books. So that's where the money goes.",
]
const MANCINI_LAST := [
	[RICCO, "Who signed it?"],
	[MANCINI, "The one who gives the orders. His name is..."],
]
const END_THOUGHT: Array[String] = [
	"Somebody up there didn't want him talking.",
	"Atlantic City, then. The table, the seven chairs. And the hand that wrote this.",
]

var _darkness: CanvasModulate
var _tint := Color.WHITE
var _cold: float = 0.0
var _cold_hurt: float = 0.0
var _busy: bool = false
var _chase: bool = false
var _deacon: Deacon
var _bar
var _phase: int = 0
var _fire_x: float = FIRE_FROM
var _fire_t: float = 0.0
var _piers_left: int = 2
var _collapsed: bool = false
var _amb: Node


func _ready() -> void:
	if checkpoint < 19:
		checkpoint = 19
	var black := _setup(MAP, false)
	if black == null:
		return
	_darkness = get_node_or_null(^"Darkness") as CanvasModulate
	var cz := CameraZone.find_at(get_tree(), player.global_position + Vector2(0, -10))
	if cz:
		cz.apply(player, true)
	_checkpoints(20, 23)
	_deacon = get_node_or_null(^"Deacon") as Deacon
	var m := get_node_or_null(^"Mancini") as Gangster
	if m:
		m.collision_layer = 0   # nedá sa trafiť (len prechádza scénou)
	# hlášky ducha
	_connect(^"PortalBark", func(): _once(&"c6_mill", "A SAWMILL. MIND THE BLADES, KID -\nTHEY DON'T CARE WHO YOU ARE."))
	_connect(^"SawBark", func(): _once(&"c6_saw", "THAT BELT RUNS STRAIGHT INTO THE SAW.\nJUMP IT, OR PULL THE LEVER."))
	_connect(^"PondBark", func(): _once(&"c6_pond", "LOGS SINK IF YOU STAND ON 'EM.\nKEEP MOVING. THAT WATER'S ICE."))
	_connect(^"ChaseBark", func(): _once(&"c6_chase", "DEACON'S BOYS! BEHIND YOU, KID!"))
	_connect(^"LogBark", func(): if _chase: _once(&"c6_chain", "THAT CHAIN HOLDS A TON OF PINE.\nLET THEM COME... THEN SHOOT IT."))
	_connect(^"DepotScene", _depot_scene)
	_connect(^"BossStart", _boss_start)
	_spot(^"LeverSpot1", func(): _stop_saw(^"Belt1", ^"Saw1", ^"Lever1"))
	_spot(^"LeverSpot2", func(): _stop_saw(^"Belt2", ^"Saw2", ^"Lever2"))
	_spot(^"PumpSpot", _start_chase)
	_spot(^"TntSpot", _take_tnt)
	_spot(^"TntSpot2", _take_tnt)
	_spot(^"ManciniSpot", _talk_mancini)
	_set_spot(^"ManciniSpot", false)
	var ld := get_node_or_null(^"LogDrop") as LogDrop
	if ld:
		ld.dropped.connect(func(): _once(&"c6_logs", "TIMBER!"))
	var ec := get_node_or_null(^"EnemyCar") as Handcar
	if ec:
		ec.crashed.connect(func(): bark("THAT'S HOW WE DID IT IN THE OLD DAYS, KID."))
	for p in [^"PierA", ^"PierB"]:
		var pc := get_node_or_null(p) as PierCharge
		if pc:
			pc.blown.connect(_pier_blown)
	if _deacon:
		_deacon.spots.assign(DEACON_COVER)
	_hide_chasers(true)
	# pokračovanie od checkpointu
	if checkpoint >= 22:
		_free_depot()
	if checkpoint == 22:
		_place_cars()
	if checkpoint >= 23:
		_free_chase()
	if checkpoint >= 24:
		_after_collapse(true)
	Sfx.music(&"desolation" if checkpoint >= 24 else &"intensity", 0.0)
	_amb = Sfx.loop(&"wind_loop" if checkpoint >= 24 else &"cold", self, Vector2.INF, -16.0)
	_update_tint(true)
	_fade_in(black)
	if checkpoint == 19:
		_emerge()


func _spot(path: NodePath, f: Callable) -> void:
	var s := get_node_or_null(path) as InteractSpot
	if s:
		s.used.connect(f)


func _set_spot(path: NodePath, on: bool) -> void:
	var s := get_node_or_null(path) as InteractSpot
	if s:
		s.monitoring = on
		s.visible = on


func _free(path: NodePath) -> void:
	var n := get_node_or_null(path)
	if n:
		n.queue_free()


func _emerge() -> void:
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	await _wait(1.0)
	await ThoughtBox.think(self, EMERGE).finished
	player.set_cutscene(false)
	say("NO NEUTRAL GROUND OUT HERE, KID.\nSHOOT ALL YOU WANT.")

# ---------------------------------------------------------------- každý snímok: chlad, farba

func _physics_process(delta: float) -> void:
	if player == null:
		return
	_update_tint(false)
	_tick_cold(delta)
	if _phase == 3 and not _collapsed:
		_tick_fire(delta)


func _update_tint(instant: bool) -> void:
	if _darkness == null:
		return
	var p: Vector2 = player.global_position
	var t: Color = TINT_OUT
	if p.x > 400.0 and p.x < 2480.0:
		t = TINT_MILL
	elif p.y > 300.0:
		t = TINT_GORGE
	if t == _tint:
		return
	_tint = t
	if instant:
		_darkness.color = t
	else:
		create_tween().tween_property(_darkness, "color", t, 0.8)


## Studené jazierko: chvíľu sa dá plávať, potom mrzne (zranenie), duch varuje
func _tick_cold(delta: float) -> void:
	if not POND.has_point(player.global_position + Vector2(0, -12)):
		_cold = maxf(0.0, _cold - delta * 2.0)
		_cold_hurt = 0.0
		return
	_cold += delta
	if _cold > COLD_GRACE:
		_once(&"c6_cold", "OUT OF THE WATER, KID!\nIT'S FEBRUARY IN THE MOUNTAINS!")
		_cold_hurt -= delta
		if _cold_hurt <= 0.0:
			_cold_hurt = COLD_EVERY
			player.take_damage(1, player.global_position + Vector2(0, 30))

# ---------------------------------------------------------------- píla

## Páka STOP: pás aj píla sa zastavia – škrípanie počujú mafiáni v okolí
func _stop_saw(belt: NodePath, saw: NodePath, lever: NodePath) -> void:
	var b := get_node_or_null(belt) as LogBelt
	var s := get_node_or_null(saw) as SawBlade
	if b:
		b.stop()
	if s:
		s.stop()
	var l := get_node_or_null(lever) as Sprite2D
	if l:
		l.frame = 1
	Sfx.play(&"lid_pop", player.global_position, -4.0)
	Gangster.noise(player.global_position, 320.0)


## Debna s dynamitom (pri moste): doplní na tri palice
func _take_tnt() -> void:
	if player.dynamite >= DYNAMITE_FROM_RUSTY:
		bark("YOU GOT ENOUGH, KID.")
		return
	player.give_dynamite(DYNAMITE_FROM_RUSTY - maxi(player.dynamite, 0))
	Sfx.play(&"pickup_ammo", player.global_position)
	_once(&"c6_tnt2", "LOGGING DYNAMITE. FOR STUMPS...\nAND BRIDGES.")

# ---------------------------------------------------------------- depo: Mancini odchádza

func _depot_scene() -> void:
	if _busy or checkpoint >= 22:
		return
	var m := get_node_or_null(^"Mancini") as Gangster
	var shay := get_node_or_null(^"Shay") as Sprite2D
	if m == null or shay == null:
		return
	_busy = true
	_speak(m, "DEACON! KEEP HIM OFF MY BACK!", 84.0)
	Sfx.play(&"train_bell", shay.global_position + Vector2(120, -60), -6.0)
	await _wait(1.6)
	if not is_instance_valid(m):
		_busy = false
		return
	m.walk_speed = 60.0
	m.goto_x = 5040.0
	m.state = Gangster.State.PATROL
	await _wait(1.6)
	if is_instance_valid(m):
		var tw := create_tween()
		tw.tween_property(m, "modulate:a", 0.0, 0.4)
		tw.tween_callback(m.queue_free)
	Sfx.play(&"steam_hiss", shay.global_position + Vector2(200, -40), -2.0)
	Sfx.play(&"train_horn", shay.global_position + Vector2(200, -60), -6.0)
	await _wait(0.8)
	var away := create_tween()
	away.tween_property(shay, "position:x", shay.position.x + 2200.0, 9.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	away.parallel().tween_property(shay, "modulate:a", 0.0, 2.0).set_delay(7.0)
	_busy = false
	say("HE'S RUNNING FOR THE HILLS.\nTHAT HANDCAR, KID - PUMP!")


func _free_depot() -> void:
	for p in [^"Mancini", ^"Shay"]:
		_free(p)

# ---------------------------------------------------------------- drezina

func _hide_chasers(on: bool) -> void:
	for p in [^"EnemyCar", ^"Chaser1", ^"Chaser2"]:
		var n := get_node_or_null(p) as Node2D
		if n:
			n.visible = not on
			n.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## Pri pokračovaní od checkpointu 22: Riccova drezina pri ňom, Deaconova za ňou
func _place_cars() -> void:
	var car := get_node_or_null(^"Handcar") as Node2D
	if car:
		car.position.x = 5450.0


func _start_chase() -> void:
	if _chase:
		return
	_chase = true
	checkpoint = maxi(checkpoint, 22)
	_free_depot()
	_set_spot(^"PumpSpot", false)
	var car := get_node_or_null(^"Handcar") as Handcar
	if car:
		car.start()
		car.stopped_at_end.connect(func(): _once(&"c6_end_line", "END OF THE LINE.\nDEACON'S WAITING ON THAT BRIDGE."), CONNECT_ONE_SHOT)
	await _wait(2.5)
	var ec := get_node_or_null(^"EnemyCar") as Handcar
	if ec and car:
		_hide_chasers(false)
		ec.start()
		Sfx.play(&"whistle", ec.global_position, -4.0)


func _free_chase() -> void:
	for p in [^"EnemyCar", ^"Chaser1", ^"Chaser2", ^"PumpSpot"]:
		_free(p)
	var car := get_node_or_null(^"Handcar") as Node2D
	if car:
		car.position.x = 8640.0

# ---------------------------------------------------------------- boss Deacon Ames

func _boss_start() -> void:
	if _phase > 0 or _deacon == null or checkpoint >= 24:
		return
	_phase = 1
	checkpoint = maxi(checkpoint, 23)
	for g in get_tree().get_nodes_in_group(&"enemies"):   # zvyšok naháňačky ostane za Riccom
		var gn := g as Gangster
		if gn and gn != _deacon and gn.global_position.x < 8900.0:
			gn.process_mode = Node.PROCESS_MODE_DISABLED
	_speak(_deacon, "THAT'S FAR ENOUGH, CITY BOY.", 86.0)
	await _wait(2.4)
	_speak(_deacon, "MR. MANCINI PAID FOR A FUNERAL. YOURS.", 86.0)
	await _wait(1.6)
	_bar = BOSS_BAR.new()
	add_child(_bar)
	_bar.track("DEACON AMES", _deacon)
	_deacon.health_changed.connect(_on_deacon_hurt)
	_deacon.died.connect(_on_deacon_died)
	_deacon.passive = false
	_deacon.add_to_group(&"boss")
	var start: int = clampi(deacon_phase, 1, 3)
	if start >= 2:
		_deacon.health = ceilf(_deacon.max_health * (0.66 if start == 2 else 0.33))
	_deacon.health_changed.emit(_deacon.health, float(_deacon.max_health))
	_bar._chip = _bar._value
	_deacon.anchor_x = _deacon.global_position.x
	_deacon._alert()
	say("A WINCHESTER. THREE SHOTS, THEN HE RELOADS.\nTHAT'S YOUR WINDOW, KID.")
	if start >= 2:
		_phase_two()
	if start >= 3:
		_phase_three()


func _on_deacon_hurt(h: float, m: float) -> void:
	if _phase == 1 and h <= m * 0.66:
		_phase_two()
	elif _phase == 2 and h <= m * 0.33:
		_phase_three()


func _on_deacon_died() -> void:   # mal by padnúť až s mostom – keby predsa
	if _phase < 3:
		_phase_three()


## 2. fáza: para z lokomotívy – hmla cez most, Deacon sa v nej presúva
func _phase_two() -> void:
	if _deacon.fog or _phase >= 3:
		return
	_phase = 2
	deacon_phase = maxi(deacon_phase, 2)
	_deacon.fog = true
	_deacon.stationary = false
	Sfx.play(&"steam_hiss", Vector2(10900, -60), 2.0)
	Sfx.play(&"train_horn", Vector2(10900, -80), -8.0)
	var fog := get_node_or_null(^"Fog") as Node2D
	if fog:
		create_tween().tween_property(fog, "modulate:a", 0.85, 2.0)
	_speak(_deacon, "LET'S SEE YOU IN THE FOG, BOY.", 86.0)
	say("CAN'T SEE HIM IN THIS SOUP.\nWATCH FOR THE FLASH. A FLARE HELPS.")


## 3. fáza: Deacon zalezie do kabíny a zapáli most – dynamit pod označené podpery
func _phase_three() -> void:
	if _phase >= 3:
		return
	_phase = 3
	deacon_phase = 3
	_deacon.fog = false
	_deacon.shielded = true
	_deacon.stationary = true
	var fog := get_node_or_null(^"Fog") as Node2D
	if fog:
		create_tween().tween_property(fog, "modulate:a", 0.2, 3.0)
	var tw := create_tween()
	_deacon.anchor_x = DEACON_CAB
	tw.tween_property(_deacon, "global_position:x", DEACON_CAB, 1.2).set_trans(Tween.TRANS_SINE)
	_speak(_deacon, "THEN WE ALL BURN TOGETHER!", 86.0)
	Sfx.play(&"fuse", Vector2(DEACON_CAB, -20), 0.0)
	for p in [^"PierA", ^"PierB"]:
		var pc := get_node_or_null(p) as PierCharge
		if pc:
			pc.armed = true
	_fire_x = FIRE_FROM
	_fire_t = 0.0
	if player.dynamite < 2:
		player.give_dynamite(2 - maxi(player.dynamite, 0))
	await _wait(1.6)
	say("HE'S BURNING THE BRIDGE!\nTHE RED MARKS - DYNAMITE (%s)! BRING IT DOWN!" % KeyBindings.short(&"dynamite"))


func _tick_fire(delta: float) -> void:
	if _fire_x <= FIRE_TO:
		return
	_fire_t -= delta
	if _fire_t > 0.0:
		return
	_fire_t = FIRE_EVERY
	var f := Node2D.new()
	f.set_script(FIRE)
	f.set(&"width", FIRE_STEP + 6.0)
	f.set(&"height", 44.0)
	f.set(&"block", false)
	f.set(&"crackle", int(_fire_x / FIRE_STEP) % 4 == 0)
	f.position = Vector2(_fire_x, 0)
	f.z_index = 2
	f.add_to_group(&"bridge_fire")
	add_child(f)
	_fire_x -= FIRE_STEP


func _pier_blown() -> void:
	_piers_left -= 1
	if _piers_left == 1:
		bark("ONE MORE, KID!")
		Sfx.play(&"plank_creak", Vector2(10200, 0), 2.0)
	elif _piers_left <= 0:
		_collapse()

# ---------------------------------------------------------------- pád mosta

func _collapse() -> void:
	if _collapsed:
		return
	_collapsed = true
	checkpoint = 24
	deacon_phase = 0
	player.set_cutscene(true)
	player.velocity = Vector2.ZERO
	if _bar:
		_bar.queue_free()
	for g in get_tree().get_nodes_in_group(&"enemies"):
		(g as Node).process_mode = Node.PROCESS_MODE_DISABLED
	player.set(&"shake_timer", 2.5)
	player.set(&"shake_strength", 6.0)
	Sfx.play(&"plank_creak", Vector2(10400, 0), 4.0)
	Sfx.play(&"metal_crash", Vector2(10600, -40), 2.0)
	Sfx.play(&"train_horn", Vector2(10900, -60), -4.0)
	var fall := get_node_or_null(^"DeckFall") as Node2D
	var tw := create_tween().set_parallel(true)
	if fall:
		tw.tween_property(fall, "rotation", 0.5, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(fall, "position:y", 700.0, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_instance_valid(_deacon):
		tw.tween_property(_deacon, "global_position:y", 700.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(_deacon, "rotation", 1.4, 2.0)
	for f in get_tree().get_nodes_in_group(&"bridge_fire"):
		tw.tween_property(f, "position:y", 760.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var standing_on: bool = player.global_position.x > 9900.0
	if standing_on:   # Ricco ide dole s mostom
		tw.tween_property(player, "global_position:y", 400.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(1.6)
	var black := _fade_rect()
	var tw2 := create_tween()
	tw2.tween_property(black, "color:a", 1.0, 0.5)
	await tw2.finished
	Sfx.play(&"explosion", Vector2(10200, GORGE_Y), 2.0)
	Sfx.play(&"wave_crash", Vector2(10200, GORGE_Y), -2.0)
	await _wait(1.2)
	var thought := ["...I grabbed a beam. The beam held. The train didn't."] as Array[String]
	if not standing_on:
		thought = ["The whole span went down. Train, Deacon, Mancini - all of it."] as Array[String]
	await ThoughtBox.think(self, thought).finished
	_after_collapse(false)
	await _wait(0.4)
	var tw3 := create_tween()
	tw3.tween_property(black, "color:a", 0.0, 1.2)
	tw3.tween_callback(black.get_parent().queue_free)
	await tw3.finished
	player.set_cutscene(false)
	say("DOWN THERE. HE'S STILL BREATHING.")


## Stav po páde mosta: most bez stredu, Deacon preč, roklina s vrakom, Ricco na dne
func _after_collapse(instant: bool) -> void:
	_collapsed = true
	_phase = 4
	for p in [^"DeckFall", ^"Deacon", ^"Fog", ^"TrainWall", ^"LogCarTop", ^"CoverD", ^"CoverDArt", ^"PierA", ^"PierB"]:
		_free(p)
	for f in get_tree().get_nodes_in_group(&"bridge_fire"):
		f.queue_free()
	var gorge := get_node_or_null(^"Gorge") as Node2D
	if gorge:
		gorge.visible = true
	_set_spot(^"ManciniSpot", true)
	if not instant:
		player.rotation = 0.0
		player.global_position = Vector2(10000, GORGE_Y)
		player.velocity = Vector2.ZERO
		pcam.teleport_position()
		Sfx.music(&"desolation", 2.0)
		if is_instance_valid(_amb):
			_amb.queue_free()
		_amb = Sfx.loop(&"wind_loop", self, Vector2.INF, -16.0)
	var cz := CameraZone.find_at(get_tree(), player.global_position + Vector2(0, -10))
	if cz:
		cz.apply(player, true)
	_set_limits(Rect2i(8900, 300, 3300, 700))
	_update_tint(true)

# ---------------------------------------------------------------- roklina: Mancini, pozvánka, výstrel

func _talk_mancini() -> void:
	if _busy:
		return
	_busy = true
	_set_spot(^"ManciniSpot", false)
	while not player.is_on_floor():
		await get_tree().physics_frame
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	player.sprite.flip_h = player.global_position.x > 10440.0
	var box := DialogBox.new()
	add_child(box)
	await _wait(0.3)
	for l in MANCINI_TALK:
		await box.say(l[0], PORTRAIT_MANCINI if l[0] == MANCINI else PORTRAIT_RICCO, l[1])
	box.close()
	await ReadCard.open(self, INVITE).closed
	await ThoughtBox.think(self, INVITE_THOUGHT).finished
	var box2 := DialogBox.new()
	add_child(box2)
	await _wait(0.2)
	for l in MANCINI_LAST:
		await box2.say(l[0], PORTRAIT_MANCINI if l[0] == MANCINI else PORTRAIT_RICCO, l[1])
	box2.close()
	await _shot_from_above()
	await _wait(1.0)
	bark("...I KNOW THAT HANDWRITING.")
	await _wait(3.4)
	await ThoughtBox.think(self, END_THOUGHT).finished
	await _wait(0.6)
	_end_chapter()


## Výstrel zo skalného výbežku: silueta, záblesk, Mancini klesne, silueta zmizne
func _shot_from_above() -> void:
	var sh := get_node_or_null(^"Shooter") as Sprite2D
	var mh := get_node_or_null(^"Gorge/ManciniHurt") as Sprite2D
	if sh:
		sh.visible = true
		sh.modulate.a = 0.0
		create_tween().tween_property(sh, "modulate:a", 1.0, 0.4)
	await _wait(0.6)
	Sfx.play(&"rifle_shot", Vector2(10640, 620), 4.0)
	if sh:
		var g := Sprite2D.new()
		g.texture = preload("res://levels/level1/art/glow.png")
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = mat
		g.modulate = Color(1.0, 0.85, 0.5, 1.0)
		g.global_position = sh.global_position + Vector2(38, 34)
		g.z_index = 30
		add_child(g)
		var tg := g.create_tween()
		tg.tween_property(g, "modulate:a", 0.0, 0.3)
		tg.tween_callback(g.queue_free)
	await _wait(0.12)
	if mh:
		mh.frame = 1
		Burst.spawn(self, mh.global_position + Vector2(22, 26), Vector2.UP, Color(0.6, 0.08, 0.08), 10, 80.0)
	Sfx.play(&"body_thud", Vector2(10440, GORGE_Y), 0.0)
	player.set(&"shake_timer", 0.25)
	player.set(&"shake_strength", 3.0)
	await _wait(0.8)
	player.sprite.flip_h = true
	await _wait(0.6)
	if sh:
		var tw := create_tween()
		tw.tween_property(sh, "modulate:a", 0.0, 0.5)
		tw.tween_callback(sh.queue_free)
	await _wait(0.8)
	player.sprite.flip_h = false


## Posledná veta, END OF CHAPTER VI / NEUTRAL GROUND, TO BE CONTINUED, potom štatistiky a hlavné menu
func _end_chapter() -> void:
	var black := _fade_rect()
	var line := _title_label("SEVEN CHAIRS. ONE TABLE. ONE HAND THAT WRITES THE ORDERS.", 8, Color8(200, 244, 250), 0)
	var title := _title_label("END OF CHAPTER VI", 24, Color8(245, 235, 209), -14)
	var sub := _title_label("NEUTRAL GROUND", 8, Color8(150, 230, 245), 14)
	var cont := _title_label("TO BE CONTINUED...", 16, Color8(245, 235, 209), 0)
	for l in [line, title, sub, cont]:
		black.add_child(l)
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 1.6)
	tw.tween_property(line, "modulate:a", 1.0, 1.0)
	tw.tween_interval(3.4)
	tw.tween_property(line, "modulate:a", 0.0, 0.8)
	tw.tween_property(title, "modulate:a", 1.0, 0.8)
	tw.tween_property(sub, "modulate:a", 1.0, 0.6)
	tw.tween_interval(3.0)
	tw.tween_property(title, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(sub, "modulate:a", 0.0, 0.6)
	tw.tween_property(cont, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.5)
	tw.tween_property(cont, "modulate:a", 0.0, 0.8)
	await tw.finished
	reset()
	ChapterEnd.finish(self, 6, MAIN_MENU)   # štatistiky a známka (ui/chapter_end.gd), potom hlavné menu
