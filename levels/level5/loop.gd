extends Level5
## Kapitola V – mapa 3: strechy Loopu → burza Board of Trade → tanečná sála Castile → stanica LaSalle St → finále.
## Jedna scéna (_art_src/ch5/build_loop.py, obrázky art_loop5.py, art_loop5b.py):
##   A strechy (vietor, neón, policajti na ulici dole) → lešenie k burze → poklop
##   B burza: kancelárie na 7. poschodí → obchodná sieň (galéria, jama, lustre – zhasnúť klobúkom) → trezor Vault 7:
##     Manciniho knihy (2 strany – ReadCard), poplach, posily; von oknom na ulicu
##   C ulica → tanečná sála: maratón (unavené páry tancujú ďalej), boss bratia Brennanovci
##     (characters/brennan/brennan_fight.gd – striedanie / zúrivosť / tma s reflektorom)
##   D stanica: vlak sa rozbehne, treba dobehnúť Manciniho súkromný vozeň (departing_train.gd); ujde → znova od checkpointu
##   E finále: Mancini odpojí vozeň, vlak odíde → END OF CHAPTER V → ChapterEnd (známka) → kapitola VI (levels/level6/rail.tscn).
## Checkpointy: 14 strecha, 15 vysoká strecha, 16 kancelárie, 17 galéria siene, 18 trezor, 19 sála, 20 stanica.
## Godot docs: classes/class_parallax2d, classes/class_tween, classes/class_canvasmodulate

const MAP := Rect2i(0, -1100, 12400, 1320)
const LEDGER1 := preload("res://levels/level5/art/loop/ledger1_big.png")
const LEDGER2 := preload("res://levels/level5/art/loop/ledger2_big.png")
const FLARES_IN_CRATE := 2
enum Zone { ROOFS, BOT, STREET, HALL, STATION, END }
const TINTS := {Zone.ROOFS: Color(0.54, 0.6, 0.8), Zone.BOT: Color(0.62, 0.6, 0.7), Zone.STREET: Color(0.56, 0.6, 0.8),
		Zone.HALL: Color(0.86, 0.72, 0.68), Zone.STATION: Color(0.56, 0.62, 0.82), Zone.END: Color(0.6, 0.64, 0.84)}
const MUSIC := {Zone.ROOFS: &"rainy_noir", Zone.BOT: &"desolation", Zone.STREET: &"rainy_noir", Zone.HALL: &"night_cafe",
		Zone.STATION: &"intensity", Zone.END: &"desolation"}
const AMBIENCE := {Zone.ROOFS: &"cold", Zone.BOT: &"neon_buzz", Zone.STREET: &"cold", Zone.HALL: &"crowd",
		Zone.STATION: &"cold", Zone.END: &"cold"}

const ARRIVE: Array[String] = [
	"The Loop. Banks, brokers, and the Board of Trade at the end of LaSalle.",
	"The front door's full of cops on Mancini's payroll. I'll take the roofs.",
]
const LEDGER_THOUGHT: Array[String] = [
	"City Hall. The Third Precinct. A judge. And the Brennan brothers.",
	"'The Don's routes - sold. The Don's men - sold.' He's selling us off piece by piece.",
	"Ten grand a month, up the line, to 'the one above'. Mancini's got a boss.",
]
const STATION_THOUGHT: Array[String] = [
	"LaSalle Street. The Rock Island Line - and a private car at the end of it.",
]
const END_THOUGHT: Array[String] = [
	"He's gone. The car isn't going anywhere, and neither am I.",
	"But I've got his books. And the books have a name in them that isn't a name.",
]

var _darkness: CanvasModulate
var _snow: CPUParticles2D
var _amb: Node
var _zone: int = -1
var _busy: bool = false
var _fight
var _fight_on: bool = false
var _fight_done: bool = false
var _train
var _train_on: bool = false
var _wave: float = 0.0


func _ready() -> void:
	if checkpoint < 14:
		checkpoint = 14
	var black := _setup(MAP)
	if black == null:
		return
	_darkness = get_node_or_null(^"Darkness") as CanvasModulate
	_snow = get_node_or_null(^"Snow") as CPUParticles2D
	if checkpoint == 18 and out_of_bot:   # už vyliezol oknom – začne na ulici pod burzou
		var out := get_node_or_null(^"WindowOut") as Node2D
		if out:
			player.global_position = out.global_position
			pcam.teleport_position.call_deferred()
	_fight = get_node_or_null(^"BrennanFight")
	_train = get_node_or_null(^"Train")
	_checkpoints(15, 20)
	_apply_camera_zone()
	_connect(^"RoofBark", func(): _once(&"c5_loop_roofs", "ROOFTOPS AGAIN. MANCINI'S BOYS WATCH 'EM,\nBUT THEY HATE THE COLD. STAY IN THE DARK."))
	_connect(^"WindBark", func(): _once(&"c5_loop_wind", "WIND OFF THE LAKE'S PICKIN' UP.\nWAIT OUT THE GUSTS ON THAT SCAFFOLD."))
	_connect(^"BotBark", func(): _once(&"c5_bot", "THE BOARD OF TRADE. THEY SELL WHEAT\nTHAT AIN'T EVEN GROWN YET. DOWN THE HATCH."))
	_connect(^"HallBark", func(): _once(&"c5_pit", "THE TRADING PIT. HAT THE CHANDELIERS (%s)\nAND THE FLOOR GOES DARK." % KeyBindings.short(&"throw_hat")))
	_connect(^"VaultBark", func(): if not ledgers_taken: _once(&"c5_vault", "VAULT SEVEN. THE BOOKS, KID. GRAB 'EM."))
	_connect(^"StreetCBark", func(): _once(&"c5_castile", "THE CASTILE BALLROOM. THE BRENNAN BOYS\nKEEP MANCINI'S DOOR. AND THEY DON'T SHARE."))
	_connect(^"StationBark", _station_bark)
	_connect(^"FightStart", _start_fight)
	_connect(^"TrainStart", _start_train)
	for i in [3, 4]:
		var sp := get_node_or_null(NodePath("FlareSpot%d" % i)) as InteractSpot
		if sp:
			sp.used.connect(_take_flares.bind(i))
	var led := get_node_or_null(^"LedgerSpot") as InteractSpot
	if led:
		if ledgers_taken:
			led.queue_free()
			_reinforce(false)
		else:
			led.used.connect(_take_ledgers)
	var win := get_node_or_null(^"WindowSpot") as InteractSpot
	if win:
		win.used.connect(_climb_out)
	if checkpoint >= 20:   # Brennanovci sú už mŕtvi
		_fight_done = true
		for n in [^"Mickey", ^"Paddy", ^"BrennanFight"]:
			var x := get_node_or_null(n)
			if x:
				x.queue_free()
		_fight = null
	if _train:
		_train.boarded.connect(_ending)
		_train.missed.connect(_missed)
	_update_zone(true)
	_fade_in(black)
	if checkpoint == 14 and not barks.has(&"c5_loop_arrive"):
		barks.append(&"c5_loop_arrive")
		await _wait(1.0)
		await ThoughtBox.think(self, ARRIVE).finished


func _apply_camera_zone() -> void:
	for z in get_tree().get_nodes_in_group(&"camera_zone"):
		if (z as Area2D).get_node(^"Shape").shape.get_rect().has_point((z as Area2D).to_local(player.global_position)):
			z.apply(player, true)
			break


func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	if not _busy:
		_update_zone(false)
	if _train_on:   # Mancini kýva z plošiny
		_wave -= delta
		if _wave <= 0.0:
			_wave = 0.5
			var m := get_node_or_null(^"Train/Monarch/Mancini") as Sprite2D
			if m:
				m.frame = 1 - m.frame


func _zone_at(x: float) -> int:
	if x < 2400.0:
		return Zone.ROOFS
	if x < 6200.0:
		return Zone.BOT
	if x < 7000.0:
		return Zone.STREET
	if x < 8500.0:
		return Zone.HALL
	if x < 10800.0:
		return Zone.STATION
	return Zone.END


func _update_zone(instant: bool) -> void:
	var z := _zone_at(player.global_position.x)
	if z == _zone:
		return
	_zone = z
	if _darkness and not (_fight_on and z == Zone.HALL):
		if instant:
			_darkness.color = TINTS[z]
		else:
			create_tween().tween_property(_darkness, "color", TINTS[z], 1.0)
	var outside: bool = z in [Zone.ROOFS, Zone.STREET, Zone.STATION, Zone.END]
	if _snow:
		_snow.emitting = outside
		_snow.visible = outside
	player.dark_area = z != Zone.HALL or _fight_on
	if not _fight_on:
		Sfx.music(MUSIC[z])
	if is_instance_valid(_amb):
		_amb.queue_free()
	_amb = Sfx.loop(AMBIENCE[z], self, Vector2.INF, -14.0 if z != Zone.HALL else -18.0)

# ---------------------------------------------------------------- burza

func _take_flares(i: int) -> void:
	player.give_flares(FLARES_IN_CRATE)
	Sfx.play(&"pickup_ammo", player.global_position)
	var crate := get_node_or_null(NodePath("FlareCrate%d" % i)) as Sprite2D
	if crate:
		crate.modulate = Color(0.5, 0.5, 0.5)
	bark("+%d FLARES" % FLARES_IN_CRATE)


## Trezor: Manciniho knihy (dve strany), potom poplach a posily pri okne
func _take_ledgers() -> void:
	Sfx.play(&"pickup_ammo", player.global_position, -10.0)
	await ReadCard.open(self, LEDGER1).closed
	await ReadCard.open(self, LEDGER2).closed
	ledgers_taken = true
	await ThoughtBox.think(self, LEDGER_THOUGHT).finished
	Sfx.play(&"siren", player.global_position + Vector2(0, -200), -8.0)
	Sfx.play(&"alert", player.global_position, -4.0)
	bark("ALARM! OUT THE WINDOW, KID - EAST SIDE!")
	_reinforce(true)


## Posily pri okne (po poplachu – aj po smrti, ak už knihy má)
func _reinforce(loud: bool) -> void:
	for n in [^"Reinforce1", ^"Reinforce2"]:
		var g := get_node_or_null(n) as Gangster
		if g:
			g.visible = true
			g.passive = false
			g.stationary = false
			if loud:
				g.alarm()
	if loud:
		for g in get_tree().get_nodes_in_group(&"enemies"):
			if g is Gangster and absf((g as Node2D).global_position.x - player.global_position.x) < 700.0 \
					and not (g is Brennan):
				(g as Gangster).alarm()


func _climb_out() -> void:
	if _busy:
		return
	if not ledgers_taken:
		bark("THE BOOKS FIRST, KID. VAULT SEVEN.")
		return
	_busy = true
	var to := get_node_or_null(^"WindowOut") as Node2D
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	Sfx.play(&"glass_break", player.global_position, -6.0)
	var black := _fade_rect()
	var tw := create_tween()
	tw.tween_property(player, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(black, "color:a", 1.0, 0.5)
	await tw.finished
	player.global_position = to.global_position
	player.velocity = Vector2.ZERO
	out_of_bot = true
	_apply_camera_zone()
	pcam.teleport_position()
	_update_zone(true)
	Sfx.play(&"land", player.global_position, -4.0)
	await _wait(0.4)
	var tw2 := create_tween()
	tw2.tween_property(black, "color:a", 0.0, 0.5)
	tw2.parallel().tween_property(player, "modulate:a", 1.0, 0.4)
	await tw2.finished
	black.get_parent().queue_free()
	player.set_cutscene(false)
	_busy = false
	_once(&"c5_fire_escape", "DOWN THE FIRE ESCAPE. NOBODY SAW NOTHIN'.")

# ---------------------------------------------------------------- tanečná sála – bratia Brennanovci

func _start_fight() -> void:
	if _fight_on or _fight_done or _fight == null:
		return
	_fight_on = true
	checkpoint = maxi(checkpoint, 19)
	for n in [^"ArenaDoorL", ^"ArenaDoorR"]:
		var d := get_node_or_null(n) as StaticBody2D
		if d:
			d.collision_layer = 1
	Sfx.play(&"door_close", player.global_position + Vector2(-240, 0), -4.0)
	Sfx.music(&"intensity")
	var mickey := get_node_or_null(^"Mickey") as Node2D
	var paddy := get_node_or_null(^"Paddy") as Node2D
	if brennan_phase <= 1 and not barks.has(&"c5_brennan_intro"):
		barks.append(&"c5_brennan_intro")
		player.set_cutscene(true)
		player.sprite.play(player._hat_anim(&"idle"))
		_speak(mickey, "HOUR TWO HUNDRED AND TWELVE...\nAND IN WALKS A PENGUIN.")
		await _wait(3.0)
		_speak(paddy, "MANCINI SAID YOU'D COME.\nSAID BRING A BIG GUN.")
		await _wait(3.0)
		_speak(mickey, "I BROUGHT A SMALL KNIFE, PADDY.")
		await _wait(2.6)
		bark("THE BRENNAN TWINS. ONE'S QUICK, ONE'S BIG.\nNEITHER ONE'S SMART.")
		await _wait(2.0)
		player.set_cutscene(false)
	elif brennan_phase > 1:
		bark("ROUND TWO, KID.")
	_fight.phase_changed.connect(_on_phase)
	_fight.died.connect(_fight_won)
	_fight.start(brennan_phase, brennan_fallen)
	_once(&"c5_dancers", "THEY BEEN DANCIN' TWO HUNDRED HOURS.\nA GUNFIGHT AIN'T GONNA STOP 'EM.")


func _on_phase(p: int) -> void:
	brennan_phase = maxi(brennan_phase, p)
	if p == 2:
		var mickey_dead: bool = not alive(^"Mickey")
		brennan_fallen = "mickey" if mickey_dead else "paddy"
		var who := get_node_or_null(^"Paddy" if mickey_dead else ^"Mickey") as Node2D
		if who:
			_speak(who, "MICKEY!! YOU'RE A DEAD BIRD!" if mickey_dead else "PADDY!! I'LL GUT YA!")
	elif p == 3:
		var who := get_node_or_null(^"Mickey" if brennan_fallen == "paddy" else ^"Paddy") as Node2D
		if who:
			_speak(who, "WHO KILLED THE LIGHTS?!")
		say("LIGHTS ARE OUT! A FLARE (%s) WILL\nLIGHT HIM UP, KID." % KeyBindings.short(&"flare"))


func _fight_won() -> void:
	_fight_on = false
	_fight_done = true
	brennan_phase = 1
	brennan_fallen = ""
	await _wait(1.6)
	for n in [^"ArenaDoorL", ^"ArenaDoorR"]:
		var d := get_node_or_null(n) as StaticBody2D
		if d:
			d.collision_layer = 0
	Sfx.play(&"door_open", Vector2(8480, -40), -4.0)
	if _darkness:
		create_tween().tween_property(_darkness, "color", TINTS[Zone.HALL].darkened(0.35), 2.0)
	Sfx.music(&"night_cafe")
	say("THE BRENNANS ARE DONE. THE BAND DIDN'T\nEVEN MISS A BEAT.")
	say("NOW THE STATION, KID - LASALLE STREET!")

# ---------------------------------------------------------------- stanica a vlak

func _station_bark() -> void:
	if barks.has(&"c5_station"):
		return
	barks.append(&"c5_station")
	ThoughtBox.think(self, STATION_THOUGHT)


func _start_train() -> void:
	if _train_on or _train == null:
		return
	_train_on = true
	_train.start()
	var m := get_node_or_null(^"Train/Monarch/Mancini") as Node2D
	if m:
		_speak(m, "TOO LATE, PENGUIN!", 70.0)
	await _wait(1.2)
	bark("THAT'S HIM - THE LAST CAR! RUN, KID!")


func _missed() -> void:
	if _leaving:
		return
	_leaving = true
	bark("HE'S GETTIN' AWAY...!")
	await _wait(2.2)
	var black := _fade_rect()
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 0.8)
	await tw.finished
	LoadingScreen.go(get_tree(), LOOP, 0.3)   # od checkpointu na stanici

# ---------------------------------------------------------------- finále

## Ricco naskočil na plošinu Manciniho vozňa → stmievačka → koľaje za mestom: Mancini odpojí vozeň a odíde
func _ending() -> void:
	if _leaving:
		return
	_leaving = true
	_busy = true
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	Sfx.play(&"land", player.global_position, -2.0)
	var black := _fade_rect()
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 0.9)
	await tw.finished
	_train.stop()
	var spot := get_node_or_null(^"EndRicco") as Node2D
	player.global_position = spot.global_position
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	player.visual.scale.x = 1.0
	_apply_camera_zone()
	pcam.teleport_position()
	_update_zone(true)
	Sfx.music(&"", 2.0)
	var amb := Sfx.loop(&"rail_clank", self, Vector2.INF, -10.0)
	# pohyb: mesto za vlakom ubieha (autoscroll), pri odpojení vozeň spomalí a zastaví
	var layers: Array[Parallax2D] = []
	for n in [^"Skyline", ^"CityMid"]:
		var p := get_node_or_null(n) as Parallax2D
		if p:
			layers.append(p)
			p.autoscroll = Vector2(-60.0 if n == ^"Skyline" else -160.0, 0)
	await _wait(0.6)
	var tw2 := create_tween()
	tw2.tween_property(black, "color:a", 0.0, 1.2)
	await tw2.finished
	var m := get_node_or_null(^"EndMancini") as Sprite2D
	var coach := get_node_or_null(^"EndCoach") as Node2D
	var coup := get_node_or_null(^"EndCoupling") as Sprite2D
	await _wait(0.6)
	_speak(m, "YOU'RE A HARD BIRD TO LOSE, BOY.", 70.0)
	await _wait(3.0)
	bark("SALVATORE! YOU SOLD MY FAMILY!")
	await _wait(2.6)
	_speak(m, "THIS CAR WAS NEVER MINE.\nNOTHING IN CHICAGO IS.", 70.0)
	await _wait(3.2)
	_speak(m, "ENJOY THE VIEW.", 70.0)
	await _wait(1.4)
	# odpojí vozeň: cvak, spojka sa rozdelí, vagón s Mancinim odchádza (Monarch spomaľuje)
	Sfx.play(&"beam_clang", coup.global_position if coup else player.global_position, -2.0)
	Sfx.play(&"steam_hiss", player.global_position + Vector2(80, 0), -6.0)
	if coup:
		coup.region_enabled = true
		coup.region_rect = Rect2(0, 0, 14, 14)
	var away := create_tween().set_parallel(true)
	var dist := 900.0
	for n in [coach, m]:
		if n:
			away.tween_property(n, "position:x", n.position.x + dist, 7.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for p in layers:
		away.tween_property(p, "autoscroll", Vector2.ZERO, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if m:
		m.frame = 1
	await _wait(1.6)
	_speak(m, "GIVE MY REGARDS TO THE CITY!", 70.0)
	await _wait(4.0)
	if is_instance_valid(amb):
		amb.queue_free()
	Sfx.play(&"train_horn", player.global_position + Vector2(700, -40), -10.0)
	await _wait(1.6)
	Sfx.music(&"desolation", 2.0)
	await ThoughtBox.think(self, END_THOUGHT).finished
	bark("'THE ONE ABOVE'...\nSALVATORE NEVER HAD A BOSS BUT ME.")
	await _wait(3.6)
	_end_chapter()


## Posledná veta, END OF CHAPTER V / THE WINDY CITY, TO BE CONTINUED, potom štatistiky a kapitola VI
func _end_chapter() -> void:
	var black := _fade_rect()
	var line := _title_label("THE BOOKS SAY HE ANSWERS TO SOMEONE. WHO?", 8, Color8(200, 244, 250), 0)
	var title := _title_label("END OF CHAPTER V", 24, Color8(245, 235, 209), -14)
	var sub := _title_label("THE WINDY CITY", 8, Color8(150, 230, 245), 14)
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
	Level6.reset()
	ChapterEnd.finish(self, 5, Level6.RAIL)   # štatistiky a známka (ui/chapter_end.gd), potom kapitola VI – na juh za Mancinim
