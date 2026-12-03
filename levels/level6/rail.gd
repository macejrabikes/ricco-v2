extends Level6
## Kapitola VI – scéna A: prérie za úsvitu → nákladný vlak na juh. Jedna scéna bez načítavania (píše ju
## _art_src/ch6/build_rail.py, obrázky _art_src/ch6/art_rail6.py).
##   A Monarch: Ricco sa preberie na streche odpojeného vozňa, pri ohni čakajú dvaja Manciniho muži.
##   B tulácky tábor pod estakádou (tuláci nie sú mafiáni – Guest, witness = false), horom po estakáde alebo dolu.
##   C návestidlo (ostreľovač, lampu zhasne klobúk) a výhybkárska búda: páka (PULL) prestaví výhybku na vodáreň
##     → o 6 s príde nákladný vlak a zastane pod vodárňou (dovtedy je uzol Train vypnutý).
##   D uhoľná rampa → vodáreň → zo žľabu skok na brzdársky vozeň (oblasť Board) → vlak sa rozbehne.
##   E vlak (24 vozňov): vozne stoja, svet ide – pozadie (Parallax2D.autoscroll) a zem s koľajou (región sprajtov
##     v skupine rail_scroll) ubiehajú rýchlosťou train_speed. Oproti idú mosty (nízke – treba šmyk) a tunel
##     (18 s tmy) – levels/level6/sweeper.gd, vytvárajú sa kúsok pred Riccom (EVENTS). Pád z vlaku = checkpoint.
##     Kravy (cattle_car.gd), tulák Rusty (mapa, dynamit – AbilityPopup „dynamite“), zaseknuté dvere (jammed_door.gd –
##     dynamit), tečúce cisterny (leaking_tank.gd), strojník a záchranná brzda (BRAKE) → scéna B (springs.tscn).
## Checkpointy (Level6.checkpoint): 0 Monarch, 1 rokľa, 2 návestidlo, 3 brzdársky vozeň, 4 dobytčie vozne,
## 5 Rusty, 6 cisterny, 7 posledné vozne.
## Godot docs: classes/class_parallax2d, classes/class_canvasmodulate, classes/class_tween

const MAP := Rect2i(0, -540, 13400, 720)
const YARD := Rect2i(0, -540, 4840, 720)                 ## kamera kým Ricco nie je vo vlaku
const TRAIN := Rect2i(4460, -540, 8660, 720)             ## kamera vo vlaku (od steny za brzdárskym vozňom po lokomotívu)
const TRAIN_X0 := 4460.0
const MAX_SPEED := 360.0                                 ## px/s
const ACCEL_TIME := 8.0                                  ## s – rozbeh z nuly
const LAYER_K := {^"Hills": 0.04, ^"Mid": 0.22, ^"Near": 1.0}   ## koľko z rýchlosti vlaku ide na vrstvu pozadia
const DAWN_TINT := Color(0.7, 0.66, 0.82)
const DAY_TINT := Color(1.0, 0.96, 0.9)
const TUNNEL_TINT := Color(0.22, 0.22, 0.3)
const TUNNEL_TIME := 18.0
## udalosti na trati: [x, druh] – vytvoria sa, keď Ricco príde na x − EVENT_LEAD, AHEAD px pred ním
const EVENTS := [[5200.0, &"bridge"], [6900.0, &"bridge_photo"], [8800.0, &"bridge"], [10250.0, &"tunnel"], [11400.0, &"bridge"]]
const EVENT_LEAD := 500.0
const AHEAD := 720.0
const RA := "res://levels/level6/art/rail/"
const BRIDGE := preload("res://levels/level6/art/rail/bridge.png")
const PIER := preload("res://levels/level6/art/rail/pier.png")
const SIGN := preload("res://levels/level6/art/rail/warning_sign.png")
const PORTAL := preload("res://levels/level6/art/rail/portal.png")
const ROCK := preload("res://levels/level6/art/rail/tunnel_rock.png")
const TUNNEL_WALL := preload("res://levels/level6/art/rail/tunnel_wall.png")
const HOBO_MAP := preload("res://levels/level6/art/rail/hobo_map_big.png")
const PORTRAIT_RUSTY := preload("res://world/npc/art/portrait_rusty.png")
const PORTRAIT_RICCO := preload("res://characters/don/portrait_ricco.png")
const PORTRAIT_GHOST := preload("res://characters/don/portrait_ghost.png")
const RUSTY := "RUSTY"
const RICCO := "RICCO"
const GHOST := "DON VITO"

const WAKE: Array[String] = [
	"Uncoupled in the middle of nowhere. Mancini's got a sense of humor.",
	"The Rock Island runs south. So do I.",
]
const RUSTY_THOUGHT: Array[String] = [
	"A tramp with dynamite. Pop had strange friends.",
	"Neutral ground, he says. Nothing's neutral with Mancini in it.",
]
const END_THOUGHT: Array[String] = [
	"Hot Springs, Arkansas. Where gangsters go to take a bath.",
	"Somewhere in that steam, Salvatore is counting money.",
]

var train_speed: float = 0.0                 ## px/s – čítajú ho mosty a tunel (sweeper.gd)
var moving: bool = false                     ## vlak sa pohol (Ricco nastúpil)
var door_blown: bool = false                 ## zaseknuté dvere vozňa 12 sú preč (objectives.gd)
var _target: float = 0.0
var _accel: float = MAX_SPEED / ACCEL_TIME
var _train: Node2D
var _layers: Dictionary = {}                 ## Parallax2D → koeficient
var _scroll: Array[Sprite2D] = []
var _event_i: int = 0
var _tunnel: Sweeper
var _in_tunnel: bool = false
var _flash_t: float = 0.0
var _needs_light: Dictionary = {}            ## mafián → pôvodné needs_light (v tuneli všetci potrebujú svetlo)
var _darkness: CanvasModulate
var _tint_tw: Tween
var _amb: Node
var _busy: bool = false
var _brake: InteractSpot


func _ready() -> void:
	if checkpoint >= 8:
		if ResourceLoader.exists(SPRINGS):   # zomrel v Hot Springs → rovno tam
			get_tree().change_scene_to_file.call_deferred(part_for(checkpoint))
			return
		checkpoint = 7
	var on_train: bool = checkpoint >= 3
	var black := _setup(MAP, not on_train)
	if black == null:
		return
	_darkness = get_node_or_null(^"Darkness") as CanvasModulate
	_train = get_node_or_null(^"Train") as Node2D
	for path in LAYER_K:
		var p := get_node_or_null(path) as Parallax2D
		if p:
			_layers[p] = LAYER_K[path]
	for n in get_tree().get_nodes_in_group(&"rail_scroll"):
		_scroll.append(n as Sprite2D)
	_checkpoints(1, 7)
	_set_wall(^"TrainWall", false)
	# hlášky ducha
	_connect(^"FireBark", func(): _once(&"c6_fire", "TWO OF SALVATORE'S BOYS.\nWAITIN' TO SEE IF YOU FROZE."))
	_connect(^"HoboBark", func(): _once(&"c6_hobos", "HOBOS. THEY AIN'T WITH HIM -\nDON'T SHOOT 'EM."))
	_connect(^"TowerBark", func(): _once(&"c6_tower", "A SIGNAL TOWER. HAT THE LAMP (%s)\nAND THAT SNIPER'S BLIND." % KeyBindings.short(&"throw_hat")))
	_connect(^"LeverBark", func(): if not lever_pulled: _once(&"c6_lever", "THAT LEVER SENDS THE FREIGHT\nTO THE WATER TOWER. PULL IT (%s)." % KeyBindings.short(&"takedown")))
	_connect(^"TippleBark", func(): if lever_pulled and not moving: _once(&"c6_spout", "UP THE TOWER, OUT ON THE SPOUT -\nAND JUMP, KID."))
	_connect(^"CowBark", func(): _once(&"c6_cows", "COWS. ONE SHOT AND THEY'LL\nCLEAR THE CAR FOR YOU."))
	_connect(^"IceBark", func(): _once(&"c6_ice", "ICE CARS. YOU'RE A PENGUIN -\nACT LIKE ONE."))
	_connect(^"RustyBark", func(): if not rusty_met: _once(&"c6_rusty", "I KNOW THAT HAT... RUSTY DUNN!"))
	_connect(^"WireBark", func(): if rusty_met and not door_blown: _once(&"c6_wire", "WIRE ON THE ROOF, A JAMMED DOOR...\nGOOD THING YOU GOT A KEY (%s)." % KeyBindings.short(&"dynamite")))
	_connect(^"TankBark", func(): _once(&"c6_tanks", "KEROSENE. ONE HOLE AND ONE SPARK, KID."))
	_connect(^"EngineBark", func(): _once(&"c6_engine", "THE ENGINEER'S GOT A SHOTGUN.\nTHE BRAKE'S IN THE CAB."))
	_connect(^"Board", _board)
	# výhybka
	var lever := get_node_or_null(^"LeverSpot") as InteractSpot
	if lever:
		if lever_pulled:
			lever.queue_free()
		else:
			lever.used.connect(_pull_lever)
	if lever_pulled:
		_lever_art()
	# Rusty, dynamit, dvere, kravy, cisterny, brzda
	var rusty := get_node_or_null(^"Train/RustySpot") as InteractSpot
	if rusty:
		if rusty_met:
			rusty.queue_free()
		else:
			rusty.used.connect(_talk_rusty)
	var crate := get_node_or_null(^"Train/CrateSpot") as InteractSpot
	if crate:
		crate.monitoring = rusty_met
		crate.used.connect(_take_dynamite)
	var door := get_node_or_null(^"Train/JammedDoor")
	if door:
		door.broken.connect(_door_broken)
	for n in (_train.get_children() if _train else []):
		if n.has_signal(&"stampede"):
			n.stampede.connect(func(): _once(&"c6_stampede", "NOW THAT'S A STAMPEDE."))
		if n.has_signal(&"leaking"):
			n.leaking.connect(func(): _once(&"c6_leak", "IT'S LEAKIN'. NOW GIVE IT A SPARK."))
	_brake = get_node_or_null(^"Train/BrakeSpot") as InteractSpot
	if _brake:
		_brake.used.connect(_pull_brake)
	# vlak: ešte nie je / stojí pod vodárňou / ide
	if on_train:
		lever_pulled = true
		_train_on()
		_depart(true)
	elif lever_pulled:
		_train_on()
	else:
		_train_off()
	if not moving:
		_set_limits(YARD)
	# udalosti za miestom, kde Ricco začína
	while _event_i < EVENTS.size() and float(EVENTS[_event_i][0]) < player.global_position.x + 100.0:
		_event_i += 1
	_fade_in(black)
	if not moving:
		Sfx.music(&"desolation")
		_amb = Sfx.loop(&"cold", self, Vector2.INF, -16.0)
	if _darkness:
		_darkness.color = DAY_TINT if moving else DAWN_TINT
	if fell:
		fell = false
		say("YOU FELL OFF A TRAIN, KID.\nTHAT'S A NEW ONE.")
	if checkpoint == 0 and not woke:
		_wake()


func _wake() -> void:
	woke = true
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	await _wait(1.0)
	bark("RISE AND SHINE, KID. THAT TRAIN WENT SOUTH.")
	await _wait(2.8)
	await ThoughtBox.think(self, WAKE).finished
	player.set_cutscene(false)

# ---------------------------------------------------------------- vlak: príchod, odchod, jazda

func _train_off() -> void:
	if _train:
		_train.visible = false
		_train.process_mode = Node.PROCESS_MODE_DISABLED


func _train_on() -> void:
	if _train:
		_train.visible = true
		_train.process_mode = Node.PROCESS_MODE_INHERIT
	var block := get_node_or_null(^"TrackBlock")
	if block:
		block.queue_free()


func _set_wall(path: NodePath, on: bool) -> void:
	var w := get_node_or_null(path)
	if w:
		(w.get_node(^"Shape") as CollisionShape2D).set_deferred(&"disabled", not on)


func _lever_art() -> void:
	for path in [^"Lever", ^"Semaphore"]:
		var sp := get_node_or_null(path) as Sprite2D
		if sp:
			sp.frame = 1


## Páka vo výhybkárskej búde: výhybka na vodáreň, návestidlo na stoj → píšťala, o 6 s zastane nákladný vlak
func _pull_lever() -> void:
	if lever_pulled:
		return
	lever_pulled = true
	_lever_art()
	Sfx.play(&"beam_clang", player.global_position, -2.0)
	Sfx.play(&"chain_rattle", player.global_position + Vector2(400, 0), -6.0)
	await _wait(0.8)
	Sfx.play(&"train_horn", player.global_position + Vector2(900, -60), -8.0)
	_once(&"c6_whistle", "HEAR THAT WHISTLE? SIX SECONDS, KID. CLIMB!")
	await _wait(6.0)
	Sfx.play(&"brakes", Vector2(4700, -40), 0.0)
	Sfx.play(&"wheel_squeal", Vector2(4700, -10), -4.0)
	Sfx.play(&"steam_hiss", Vector2(4700, -60), -6.0)
	_train_on()


## Ricco je na streche brzdárskeho vozňa → vlak sa rozbehne, za ním sa zavrie stena, kamera ide s vlakom
func _board() -> void:
	if moving or not lever_pulled or _train == null or not _train.visible:
		return
	checkpoint = maxi(checkpoint, 3)
	_depart(false)


func _depart(instant: bool) -> void:
	moving = true
	_target = MAX_SPEED
	if instant:
		train_speed = MAX_SPEED
	_set_wall(^"TrainWall", true)
	for path in [^"Spout", ^"Semaphore", ^"WaterTower"]:   # vodáreň ostane za vlakom
		var n := get_node_or_null(path) as CanvasItem
		if n:
			if instant:
				n.visible = false
			else:
				_hide_later(n)
	player.dark_area = false
	player.light_zones = 0
	if instant:
		_set_limits(TRAIN)
	else:
		var tw := create_tween()
		tw.tween_property(pcam, "limit_left", int(TRAIN.position.x), 1.5)
		tw.parallel().tween_property(pcam, "limit_right", int(TRAIN.end.x), 1.5)
	_tint(DAY_TINT, 0.0 if instant else 6.0)   # vychádza slnko
	Sfx.music(&"intensity")
	if is_instance_valid(_amb):
		_amb.queue_free()
	_amb = Sfx.loop(&"rail_clank", self, Vector2.INF, -10.0)
	if not instant:
		Sfx.play(&"train_horn", Vector2(13000, -120), -4.0)
		Sfx.play(&"steam_hiss", Vector2(12900, -40), -6.0)
		_once(&"c6_hat", "HOLD ON TO YOUR HAT, KID.")


func _hide_later(n: CanvasItem) -> void:
	await _wait(2.5)
	if is_instance_valid(n):
		n.visible = false


func _tint(c: Color, t: float) -> void:
	if _darkness == null:
		return
	if _tint_tw and _tint_tw.is_valid():
		_tint_tw.kill()
	if t <= 0.0:
		_darkness.color = c
		return
	_tint_tw = create_tween()
	_tint_tw.tween_property(_darkness, "color", c, t)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	train_speed = move_toward(train_speed, _target, _accel * delta)
	for p in _layers:
		(p as Parallax2D).autoscroll = Vector2(-train_speed * float(_layers[p]), 0.0)
	for sp in _scroll:
		sp.region_rect.position.x = fposmod(sp.region_rect.position.x + train_speed * delta, 4096.0)
	if not moving or _leaving:
		return
	_check_events()
	_check_fall()
	_tunnel_tick(delta)
	if _brake and not _brake.monitoring and not alive(^"Train/Engineer"):
		_brake.monitoring = true
	elif _brake and _brake.monitoring and alive(^"Train/Engineer"):
		_brake.monitoring = false


## Ricco na koľaji pod idúcim vlakom = spadol z vlaku
func _check_fall() -> void:
	if int(player.state) == 3:
		return
	if player.global_position.y > -6.0 and player.global_position.x > TRAIN_X0:
		_fall_off()


func _fall_off() -> void:
	if int(player.state) == 3:
		return
	fell = true
	Sfx.play(&"body_thud", player.global_position, 0.0)
	player.take_damage(99, player.global_position + Vector2(40, -10))
	player.velocity = Vector2(-320.0, -220.0)   # odletí dozadu (vlak ide doprava)

# ---------------------------------------------------------------- mosty a tunel

func _check_events() -> void:
	if _busy or _event_i >= EVENTS.size():
		return
	var e: Array = EVENTS[_event_i]
	if player.global_position.x < float(e[0]) - EVENT_LEAD:
		return
	if _in_tunnel or is_instance_valid(_tunnel):   # most počká, kým vlak nevyjde z tunela
		return
	_event_i += 1
	match e[1]:
		&"tunnel":
			_spawn_tunnel()
		&"bridge_photo":
			_spawn_bridge(true)
		_:
			_spawn_bridge(false)


func _sprite(tex: Texture2D, pos: Vector2, z: int, parent: Node, region := Rect2()) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.position = pos
	sp.z_index = z
	if region.size != Vector2.ZERO:
		sp.region_enabled = true
		sp.region_rect = region
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	parent.add_child(sp)
	return sp


## Nízky cestný most: mostovka 30 px nad strechami, pilier za vlakom, pred ním výstražná tabuľa (pri moste 2 na nej
## visí fotka RUSTY, 1916 – len výskokom)
func _spawn_bridge(photo: bool) -> void:
	var b := Sweeper.new()
	b.source = self
	b.span = Vector2(0, 200)
	b.bottom = -130.0
	b.end_x = TRAIN_X0 - 300.0
	b.position = Vector2(player.global_position.x + AHEAD, 0)
	_sprite(BRIDGE, Vector2(0, -194), 6, b)
	_sprite(PIER, Vector2(70, -130), -14, b, Rect2(0, 0, 60, 130))
	_sprite(SIGN, Vector2(-380, -90), -10, b)
	b.hit_player.connect(_fall_off)
	b.knocked.connect(func(_g: Node2D): _once(&"c6_duck", "HE DIDN'T DUCK."))
	add_child(b)
	if photo:
		for n in get_children():
			if n is SecretPhoto and (n as SecretPhoto).secret_id == "ch6_rusty":
				var pole := Line2D.new()
				pole.points = PackedVector2Array([Vector2(-357, -90), Vector2(-357, -150)])
				pole.width = 2.0
				pole.default_color = Color(0.3, 0.3, 0.34)
				pole.z_index = -10
				b.add_child(pole)
				n.reparent(b, false)
				(n as Node2D).position = Vector2(-357, -162)
	Sfx.play(&"train_horn", Vector2(13000, -120), -10.0)
	bark("LOW BRIDGE! GET DOWN (%s)!" % KeyBindings.short(&"slide"))


## Tunel: skala nad vlakom a tmavá stena za ním, dlhá TUNNEL_TIME × rýchlosť; vnútri strop, tma a mafiáni vidia len
## na svetle (signálne lampy v tuneli každé 3 s prebliknú)
func _spawn_tunnel() -> void:
	var t := Sweeper.new()
	t.source = self
	t.low = false
	var length: float = TUNNEL_TIME * MAX_SPEED
	t.span = Vector2(0, length)
	t.end_x = TRAIN_X0 - 200.0
	t.position = Vector2(player.global_position.x + AHEAD, 0)
	_sprite(ROCK, Vector2(40, -600), 7, t, Rect2(0, 0, length - 40.0, 410))
	_sprite(TUNNEL_WALL, Vector2(0, -190), -15, t, Rect2(0, 0, length, 190))
	_sprite(PORTAL, Vector2(-10, -600), 8, t)
	var exit := _sprite(PORTAL, Vector2(length - 70.0, -600), 8, t)
	exit.flip_h = true
	add_child(t)
	_tunnel = t
	Sfx.play(&"train_horn", Vector2(13000, -120), -4.0)
	bark("TUNNEL! EIGHTEEN SECONDS OF DARK -\nUSE 'EM.")


func _tunnel_tick(delta: float) -> void:
	var inside: bool = false
	if is_instance_valid(_tunnel):
		var x: float = player.global_position.x
		inside = x > _tunnel.x0() + 20.0 and x < _tunnel.x1() - 20.0
	if inside != _in_tunnel:
		_set_tunnel(inside)
	if _in_tunnel:
		_flash_t += delta
		if _flash_t > 3.0:   # signálna lampa preblikne popri vlaku
			_flash_t = 0.0
			if _darkness:
				var tw := create_tween()
				tw.tween_property(_darkness, "color", Color(0.55, 0.45, 0.35), 0.08)
				tw.tween_property(_darkness, "color", TUNNEL_TINT, 0.35)


func _set_tunnel(on: bool) -> void:
	_in_tunnel = on
	_flash_t = 0.0
	_set_wall(^"TunnelCeiling", on)
	player.dark_area = on
	player.light_zones = 0
	for g in get_tree().get_nodes_in_group(&"enemies"):
		var gn := g as Gangster
		if gn == null:
			continue
		if on:
			_needs_light[gn] = gn.needs_light
			gn.needs_light = true
		elif _needs_light.has(gn):
			gn.needs_light = _needs_light[gn]
	_tint(TUNNEL_TINT if on else DAY_TINT, 0.4 if on else 1.2)
	if on:
		Sfx.play(&"train_rumble", player.global_position, -2.0)

# ---------------------------------------------------------------- tulák Rusty a dynamit

## Rusty Dunn v uhoľnom vozni: rozhovor, mapa tuláka (denník) a tri palice dynamitu
func _talk_rusty() -> void:
	if _busy or rusty_met:
		return
	_busy = true
	while not player.is_on_floor():
		await get_tree().physics_frame
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	var rusty := get_node_or_null(^"Train/Rusty") as Node2D
	if rusty:
		player.sprite.flip_h = rusty.global_position.x < player.global_position.x
	var box := DialogBox.new()
	add_child(box)
	await _wait(0.3)
	await box.say(RUSTY, PORTRAIT_RUSTY, "Easy, easy! I ain't with the suits. Name's Rusty. Rusty Dunn.")
	await box.say(RUSTY, PORTRAIT_RUSTY, "Well, I'll be... a penguin in a fedora. Vito always said his boy'd come ridin' the rails one day.")
	await box.say(RICCO, PORTRAIT_RICCO, "You knew the Don?")
	await box.say(RUSTY, PORTRAIT_RUSTY, "Rode with him in '09, him and a girl with red hair. He shared my beans. She never shared hers.")
	await box.say(RICCO, PORTRAIT_RICCO, "There's a man on this line. Silver hair, private car. Mancini.")
	await box.say(RUSTY, PORTRAIT_RUSTY, "Seen him. Every month, same day, he rides south to Hot Springs. Bath water, card tables, and every big shot in the country playin' nice.")
	await box.say(RUSTY, PORTRAIT_RUSTY, "They call it neutral ground. No guns in town, not even for the cops. Break that rule and the whole town comes down on you.")
	await box.say(RUSTY, PORTRAIT_RUSTY, "Here. Railroad dynamite, for clearin' rock slides. Three sticks. Light it, throw it, and don't hold on to it.")
	await box.say(RICCO, PORTRAIT_RICCO, "...And the map?")
	await box.say(RUSTY, PORTRAIT_RUSTY, "Hobo signs. Who's kind, who's got a dog, where the bulls are. Hot Springs is marked twice. That means trouble.")
	await box.say(GHOST, PORTRAIT_GHOST, "Rusty! You still owe me a can of beans!", true)
	await box.say(RUSTY, PORTRAIT_RUSTY, "...Huh. Coulda sworn I just heard Vito.")
	box.close()
	rusty_met = true
	dynamite = DYNAMITE_FROM_RUSTY
	player.give_dynamite(DYNAMITE_FROM_RUSTY)
	Sfx.play(&"pickup_ammo", player.global_position)
	checkpoint = maxi(checkpoint, 5)
	var crate := get_node_or_null(^"Train/CrateSpot") as InteractSpot
	if crate:
		crate.monitoring = true
	var pop := AbilityPopup.unlock(self, &"dynamite")
	if pop:
		await pop.closed
	await ReadCard.open(self, HOBO_MAP).closed
	await ThoughtBox.think(self, RUSTY_THOUGHT).finished
	player.set_cutscene(false)
	_busy = false
	say("THROW IT AND COUNT TO TWO (%s).\nDON'T COUNT TO THREE." % KeyBindings.short(&"dynamite"))


## Debna pri Rustym: doplní dynamit na tri palice (aby sa pri zaseknutých dverách nedalo zaseknúť)
func _take_dynamite() -> void:
	if not rusty_met:
		return
	if player.dynamite >= DYNAMITE_FROM_RUSTY:
		bark("YOU GOT ENOUGH, KID.\nDON'T GET GREEDY WITH TNT.")
		return
	player.give_dynamite(DYNAMITE_FROM_RUSTY - maxi(player.dynamite, 0))
	Sfx.play(&"pickup_ammo", player.global_position)
	var rusty := get_node_or_null(^"Train/Rusty") as Node2D
	if rusty:
		_speak(rusty, "TAKE WHAT YOU NEED, KID.", 80.0)


func _door_broken() -> void:
	door_blown = true
	_once(&"c6_door", "NOW THAT'S A KEY.")

# ---------------------------------------------------------------- finále: záchranná brzda

## Brzda v kabíne lokomotívy (až keď je strojník mŕtvy) → vlak zastaví pred mostom nad Ouachitou, v diaľke
## Hot Springs → scéna B
func _pull_brake() -> void:
	if _leaving:
		return
	_leaving = true
	_busy = true
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	for g in get_tree().get_nodes_in_group(&"enemies"):   # kto ešte žije, ten sa v brzdení nehýbe
		(g as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var b := get_node_or_null(^"Train/Brake") as Sprite2D
	if b:
		b.frame = 1
	Sfx.play(&"beam_clang", player.global_position, -2.0)
	Sfx.play(&"brakes", player.global_position + Vector2(100, 0), 2.0)
	Sfx.play(&"wheel_squeal", player.global_position + Vector2(-200, 20), 0.0)
	_target = 0.0
	_accel = MAX_SPEED / 5.0
	for i in 6:   # iskry spod kolies
		for x in [player.global_position.x - 300.0, player.global_position.x - 100.0, player.global_position.x + 120.0]:
			Burst.spawn(self, Vector2(x + randf_range(-40, 40), -4), Vector2(-1, -0.4), Color(1.0, 0.8, 0.4), 8, 160.0, Vector2(0, 300), 0.4)
		await _wait(0.7)
	if is_instance_valid(_amb):
		_amb.queue_free()
	Sfx.play(&"steam_hiss", player.global_position + Vector2(200, -60), -2.0)
	Sfx.music(&"desolation", 2.0)
	await _wait(1.2)
	await ThoughtBox.think(self, END_THOUGHT).finished
	bark("NEUTRAL GROUND, HE SAYS.\nWE'LL SEE ABOUT THAT.")
	await _wait(3.4)
	var black := _fade_rect()
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 1.2)
	await tw.finished
	if ResourceLoader.exists(SPRINGS):
		_go_next(SPRINGS, 8)
		return
	# scéna B (Hot Springs) ešte nie je – titulok a späť do menu (pokračovanie začne od posledného checkpointu)
	var line := _title_label("HOT SPRINGS, ARKANSAS", 16, Color8(245, 235, 209), -8)
	var sub := _title_label("TO BE CONTINUED...", 8, Color8(150, 230, 245), 14)
	black.add_child(line)
	black.add_child(sub)
	var tw2 := create_tween()
	tw2.tween_property(line, "modulate:a", 1.0, 0.8)
	tw2.tween_property(sub, "modulate:a", 1.0, 0.6)
	tw2.tween_interval(3.0)
	await tw2.finished
	LoadingScreen.go(get_tree(), MAIN_MENU, 0.4)
