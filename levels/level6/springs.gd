extends Level6
## Kapitola VI – scéna B: Hot Springs, Arkansas, večer. Jedna scéna bez načítavania (píše ju
## _art_src/ch6/build_springs.py, obrázky _art_src/ch6/art_springs6.py). Kamera mení hranice cez world/fx/camera_zone.gd.
##   A nákladná stanica: Ricco zoskočí z vlaku. NEUTRAL GROUND – v meste sa nestrieľa: zbraň ide sama do puzdra,
##     prvý výstrel (alebo dynamit) = poplach a varovanie ducha, druhý = celé mesto → zatknutie (posledný checkpoint).
##     Šerifovi zástupcovia zatýkajú (arrests), Manciniho muži sú bez zbraní a pískajú na ostatných.
##   B Central Avenue: strechy (hliadky – len zozadu) alebo ulica (zástupcovia, lampy). Holičstvo, hotel Ozark Grand
##     (fotka), drogéria. C šerifova stanica: cez okná na poschodí. D fontána (para skryje) a zátaras – cez šachtu
##     do zakrytého potoka pod ulicou. E potok ústi do pivnice kúpeľov Sovereign.
##   Kúpele: prameň (horúca voda lieči – HotSpring), kotolňa (para – steam_cloud.gd), hala s bazénmi, parné kabínky,
##     lístok v skrinke (denník), výťah na prádlo (skratka, hlučný), 3. poschodie → vetrací kanál nad kabínou 7:
##     Ricco počúva Manciniho a posla „toho hore“, potom mriežka povolí a v kabíne je Manciniho odkaz (denník).
##   Strecha (kupola, fotka) → svah → Ozark Club: herňa (iné rodiny – passive), galéria a bar (fotka), kancelária
##     pána Gentryho (rozhovor → výťah personálu). Pod herňou sa strieľa: počítacia miestnosť, pokladnica, trezor
##     (dynamit – debna TAKE ho doplní), poklop do banského tunela → scéna C (ozarks.tscn).
## Checkpointy (Level6.checkpoint): 8 stanica, 9 holičstvo, 10 drogéria, 11 za stanicou, 12 pivnica kúpeľov,
## 13 kabínky, 14 3. poschodie, 15 svah, 16 galéria, 17 počítacia miestnosť, 18 trezor.
## Godot docs: classes/class_canvasmodulate, classes/class_tween, classes/class_area2d

const MAP := Rect2i(0, -1500, 18400, 1760)
## Pod herňou Ozark Clubu (počítacia miestnosť, pokladnica, tunel) neutral ground neplatí
const FREE := Rect2(12850, -650, 5600, 920)
const WANTED := preload("res://levels/level6/art/springs/wanted_big.png")
const TICKET := preload("res://levels/level6/art/springs/ticket_big.png")
const NOTE := preload("res://levels/level6/art/springs/note_big.png")
const PORTRAIT_GENTRY := preload("res://world/npc/art/portrait_gentry.png")
const PORTRAIT_RICCO := preload("res://characters/don/portrait_ricco.png")
const PORTRAIT_GHOST := preload("res://characters/don/portrait_ghost.png")
const GENTRY := "MR. GENTRY"
const RICCO := "RICCO"
const GHOST := "DON VITO"
const LIFT_LOW := Vector2(9050, 200)      ## výťah na prádlo – pivnica
const LIFT_HIGH := Vector2(9050, -660)    ## výťah na prádlo – 3. poschodie
const STAFF_LOW := Vector2(16500, -410)   ## výťah personálu – počítacia miestnosť

## Zóny mapy: farba tmy (CanvasModulate), hudba
enum Zone { STREET, CREEK, BATH, ROOF, CLUB, BELOW, TUNNEL }
const TINTS := {Zone.STREET: Color(0.62, 0.62, 0.8), Zone.CREEK: Color(0.42, 0.46, 0.54), Zone.BATH: Color(0.86, 0.82, 0.76),
		Zone.ROOF: Color(0.5, 0.52, 0.72), Zone.CLUB: Color(0.9, 0.8, 0.72), Zone.BELOW: Color(0.66, 0.66, 0.68),
		Zone.TUNNEL: Color(0.46, 0.42, 0.42)}

const ARRIVE: Array[String] = [
	"Hot Springs, Arkansas. Bath water, card tables and every crook in the country on vacation.",
	"Mancini's here somewhere. Taking the waters.",
]
const NOTE_THOUGHT: Array[String] = [
	"The count is tonight, under the Ozark Club. And the money leaves through a mine tunnel.",
	"'The one above.' So Mancini answers to somebody too.",
]
const VAULT_THOUGHT: Array[String] = [
	"Empty. Not a dime. He cleaned it out before I got here.",
	"A hatch in the floor, cart tracks... the old mine tunnel. He's running for the hills.",
]
const END_THOUGHT: Array[String] = [
	"Fresh cart tracks, still warm. Mancini's heading into the Ozarks.",
	"No more neutral ground out there.",
]

var heat: int = 0                       ## výstrely v meste (1 = varovanie, 2 = zatknutie)
var _neutral: bool = false
var _zone: int = -1
var _darkness: CanvasModulate
var _tint_tw: Tween
var _amb: Node
var _busy: bool = false
var _spring_t: float = 0.0
var _last_dyn: int = 0


func _ready() -> void:
	if checkpoint >= 19 and ResourceLoader.exists(OZARKS):   # zomrel v Ozarkoch → rovno tam
		get_tree().change_scene_to_file.call_deferred(part_for(checkpoint))
		return
	checkpoint = clampi(checkpoint, 8, 18)
	var black := _setup(MAP, true)
	if black == null:
		return
	_darkness = get_node_or_null(^"Darkness") as CanvasModulate
	var cz := CameraZone.find_at(get_tree(), player.global_position + Vector2(0, -10))
	if cz:
		cz.apply(player, true)
	_checkpoints(9, 18)
	# hlášky ducha
	_connect(^"BarberBark", func(): _once(&"c6_barber", "THAT'S A DETROIT BOY UNDER THE TOWEL.\nPURPLE GANG. LET HIM SLEEP."))
	_connect(^"StationBark", func(): _once(&"c6_station", "THE SHERIFF'S ON MANCINI'S PAYROLL.\nUP AND THROUGH THE WINDOWS, KID."))
	_connect(^"FountainBark", func(): _once(&"c6_fountain", "HOT WATER FROM THE MOUNTAIN.\nWAIT FOR THE STEAM - THEN WALK."))
	_connect(^"CreekBark", func(): _once(&"c6_creek", "THE CREEK RUNS UNDER THE STREET,\nRIGHT INTO THE BATHHOUSES. MANHOLE, KID."))
	_connect(^"BlockBark", func(): _once(&"c6_block", "NOBODY GETS PAST THAT.\nTRY UNDERNEATH."))
	_connect(^"SpringBark", func(): _once(&"c6_spring", "SIXTY-TWO DEGREES.\nGOOD FOR THE BONES, KID."))
	_connect(^"BoilerBark", func(): _once(&"c6_boiler", "THE BOILERS BLOW STEAM.\nIN THE STEAM NOBODY SEES YOU."))
	_connect(^"CabinBark", func(): _once(&"c6_cabins", "STEAM ROOMS. SAME TRICK, KID."))
	_connect(^"RoofBark", func(): _once(&"c6_roof", "UP THE HILL - THE OZARK CLUB.\nTHAT'S WHERE THEY ALL PLAY."))
	_connect(^"ClubBark", func(): _once(&"c6_club", "EVERY FAMILY IN AMERICA PLAYS NICE IN THERE.\nKEEP YOUR HANDS IN YOUR POCKETS."))
	_connect(^"HallBark", func(): _once(&"c6_families", "NEW YORK, DETROIT, KANSAS CITY...\nNOT OUR PROBLEM TONIGHT."))
	_connect(^"CountBark", func(): _once(&"c6_count", "BELOW HIS FLOOR, KID.\nNOW YOU CAN SHOOT (%s)." % KeyBindings.short(&"holster")))
	_connect(^"VaultBark", func(): if not vault_open: _once(&"c6_vault", "A VAULT. YOU GOT A KEY FOR THAT (%s)." % KeyBindings.short(&"dynamite")))
	_connect(^"VentListen", _eavesdrop)
	_connect(^"ExitTunnel", _leave_tunnel)
	# dokumenty, výťahy, rozhovor, dynamit
	_spot(^"WantedSpot", func(): ReadCard.open(self, WANTED))
	_spot(^"TicketSpot", func(): ReadCard.open(self, TICKET))
	_spot(^"NoteSpot", _read_note)
	_spot(^"LiftSpotDown", func(): _ride(LIFT_HIGH, "THE LAUNDRY LIFT. LOUD, BUT FAST."))
	_spot(^"LiftSpotUp", func(): _ride(LIFT_LOW, ""))
	_spot(^"GentrySpot", _talk_gentry)
	_spot(^"StaffSpot", func(): _ride(STAFF_LOW, "", true))
	_spot(^"TntSpot", _take_tnt)
	var vault := get_node_or_null(^"VaultDoor")
	if vault:
		if vault_open:
			vault.queue_free()
		else:
			vault.broken.connect(_vault_broken)
	_set_spot(^"NoteSpot", eavesdropped)
	_set_spot(^"StaffSpot", gentry_met)
	if gentry_met:
		_free(^"GentrySpot")
	if eavesdropped:
		for path in [^"Mancini", ^"Messenger", ^"VentGrate", ^"VentGrateArt", ^"VentListen"]:
			_free(path)
	player.shot_fired.connect(_on_shot)
	player.dynamite_changed.connect(_on_dynamite)
	_last_dyn = maxi(player.dynamite, 0)
	_fade_in(black)
	_update_zone(true)
	if checkpoint == 8 and not arrived:
		_arrive()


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


func _arrive() -> void:
	arrived = true
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	await _wait(1.0)
	await ThoughtBox.think(self, ARRIVE).finished
	player.set_cutscene(false)
	say("NEUTRAL GROUND, KID. HERE NOBODY SHOOTS.\nNOT EVEN ME.")
	say("SHERIFF'S BOYS ARREST. MANCINI'S BOYS WHISTLE.\nSTAY IN THE DARK.")

# ---------------------------------------------------------------- neutral ground

func _physics_process(delta: float) -> void:
	if player == null or _leaving:
		return
	var p: Vector2 = player.global_position
	var n: bool = not FREE.has_point(p)
	if n != _neutral:
		_neutral = n
		if n:
			player._holster()   # v meste zbraň do puzdra
		else:
			_once(&"c6_free", "GENTRY'S RULES: BELOW HIS FLOOR,\nANYTHING GOES.")
	_update_zone(false)
	_hot_spring(delta)


## Riccov výstrel v meste: prvý raz poplach a varovanie, druhý raz zatknutie (posledný checkpoint)
func _on_shot() -> void:
	if _neutral and not _leaving:
		_break_peace()


func _on_dynamite(count: int) -> void:
	if count < _last_dyn and _neutral and not _leaving:   # hodil dynamit v meste
		_break_peace()
	_last_dyn = count


func _break_peace() -> void:
	heat += 1
	Sfx.play(&"whistle", player.global_position + Vector2(200, -40), -2.0)
	for g in get_tree().get_nodes_in_group(&"enemies"):
		var gn := g as Gangster
		if gn and not gn.passive and gn.global_position.distance_to(player.global_position) < 700.0:
			gn.alarm()
	if heat == 1:
		bark("NOT HERE, KID! ONE MORE SHOT\nAND THE WHOLE TOWN'S ON US.")
		player._holster()
		return
	bark("THAT'S IT. HERE COMES THE WHOLE TOWN.")
	await _wait(1.2)
	if is_instance_valid(player) and int(player.state) != 3:
		Arrest.start(null, player)


## Texty zatknutia (world/police/arrest.gd)
func arrest_info() -> Dictionary:
	return {"dept": "GARLAND CO.", "line": ["Neutral ground means no guns. Even for penguins.", "The sheriff of Garland County sends his regards.",
			"Hot Springs jail. The water's cold in here."].pick_random(), "tail": "BACK TO THE LAST CHECKPOINT."}


## Horúci prameň v pivnici kúpeľov: kým v ňom Ricco stojí, každé 2 s mu pribudne kúsok zdravia
func _hot_spring(delta: float) -> void:
	var a := get_node_or_null(^"HotSpring") as Area2D
	if a == null or not a.overlaps_body(player):
		_spring_t = 0.0
		return
	_spring_t += delta
	if _spring_t >= 2.0:
		_spring_t = 0.0
		if player.health < player.max_health:
			player.heal(1)
			Sfx.play(&"pickup_food", player.global_position, -8.0)

# ---------------------------------------------------------------- zóny: farba tmy, hudba, prostredie

func _zone_at(p: Vector2) -> int:
	if p.x < 4960.0 or (p.x < 7560.0 and p.y < 10.0):
		return Zone.STREET
	if p.x < 7760.0:
		return Zone.CREEK
	if p.x < 11760.0:
		return Zone.ROOF if p.y < -965.0 else Zone.BATH
	if p.x < 12850.0:
		return Zone.ROOF
	if p.y > 20.0:
		return Zone.TUNNEL
	if FREE.has_point(p):
		return Zone.BELOW
	if p.x > 16570.0:
		return Zone.ROOF
	return Zone.CLUB


func _update_zone(instant: bool) -> void:
	var z: int = _zone_at(player.global_position + Vector2(0, -10))
	if z == _zone:
		return
	var old: int = _zone
	_zone = z
	if _darkness:
		if _tint_tw and _tint_tw.is_valid():
			_tint_tw.kill()
		if instant:
			_darkness.color = TINTS[z]
		else:
			_tint_tw = create_tween()
			_tint_tw.tween_property(_darkness, "color", TINTS[z], 0.8)
	var music: StringName = &"intensity" if z in [Zone.BELOW, Zone.TUNNEL] else &"night_cafe"
	var old_music: StringName = &"intensity" if old in [Zone.BELOW, Zone.TUNNEL] else &"night_cafe"
	if old < 0 or music != old_music:
		Sfx.music(music, 0.0 if old < 0 else 1.5)
	var amb: StringName = {Zone.STREET: &"crowd", Zone.CREEK: &"tunnels", Zone.BATH: &"rain_inside", Zone.ROOF: &"cold",
			Zone.CLUB: &"crowd", Zone.BELOW: &"tunnels", Zone.TUNNEL: &"tunnels"}[z]
	if is_instance_valid(_amb):
		_amb.queue_free()
	_amb = Sfx.loop(amb, self, Vector2.INF, -18.0)

# ---------------------------------------------------------------- výťahy

## Výťah (na prádlo / personálu): stmievačka, Ricco na druhej zastávke. Výťah na prádlo vrčí – počujú ho.
func _ride(to: Vector2, line: String, staff: bool = false) -> void:
	if _busy or _leaving:
		return
	if staff and not gentry_met:
		return
	_busy = true
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	Sfx.play(&"chain_rattle", player.global_position, -4.0)
	if not staff:
		Gangster.noise(player.global_position, 260.0)
	var black := _fade_rect()
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 0.4)
	await tw.finished
	player.global_position = to
	player.velocity = Vector2.ZERO
	pcam.teleport_position()
	var cz := CameraZone.find_at(get_tree(), to + Vector2(0, -10))
	if cz:
		cz.apply(player, true)
	_update_zone(true)
	await _wait(0.5)
	Sfx.play(&"beam_clang", to, -6.0)
	if not staff:
		Gangster.noise(to, 260.0)
	var tw2 := create_tween()
	tw2.tween_property(black, "color:a", 0.0, 0.4)
	tw2.tween_callback(black.get_parent().queue_free)
	player.set_cutscene(false)
	_busy = false
	if line != "":
		_once(&"c6_lift", line)
	if staff:
		checkpoint = maxi(checkpoint, 17)

# ---------------------------------------------------------------- kúpele: Mancini a posol

## Vetrací kanál nad kabínou 7: Ricco počúva (repliky nad hlavami), Mancini a posol odídu, mriežka povolí
func _eavesdrop() -> void:
	if eavesdropped or _busy:
		return
	_busy = true
	player.set_cutscene(true)
	player.velocity = Vector2.ZERO
	player.sprite.play(player._hat_anim(&"idle"))
	var m := get_node_or_null(^"Mancini") as Node2D
	var e := get_node_or_null(^"Messenger") as Node2D
	await _wait(0.6)
	bark("SHH. THAT'S SALVATORE DOWN THERE.")
	await _wait(3.0)
	var lines := [
		[e, "HE WANTS THE CHICAGO MONEY BY SUNDAY. ALL OF IT."],
		[m, "HE'LL HAVE IT. THE COUNT'S TONIGHT, UNDER THE OZARK CLUB."],
		[e, "AND THE PENGUIN? VITO'S BOY WAS ON YOUR TRAIN."],
		[m, "THEN HE'S IN A TOWN WHERE NOBODY SHOOTS. GENTRY'S RULES."],
		[e, "RULES ARE FOR PEOPLE BELOW US, SALVATORE."],
		[m, "...TELL HIM I'LL BE GONE BY MIDNIGHT."],
	]
	for l in lines:
		if is_instance_valid(l[0]):
			_speak(l[0], l[1], 84.0)
		await _wait(3.0)
	# odídu dverami vpravo
	for g in [m, e]:
		if is_instance_valid(g):
			var gg := g as Gangster
			gg.walk_speed = 70.0
			gg.goto_x = 11640.0
			gg.state = Gangster.State.PATROL
	await _wait(2.6)
	for g in [m, e]:
		if is_instance_valid(g):
			var tw := create_tween()
			tw.tween_property(g, "modulate:a", 0.0, 0.6)
			tw.tween_callback(g.queue_free)
	Sfx.play(&"door_open", Vector2(11660, -700), -6.0)
	await _wait(0.8)
	eavesdropped = true
	bark("'THE ONE ABOVE'...\nTHERE'S ALWAYS SOMEBODY ABOVE, KID.")
	await _wait(2.0)
	Sfx.play(&"impact_wall", Vector2(11130, -900), -4.0)
	_free(^"VentGrate")
	_free(^"VentGrateArt")
	_set_spot(^"NoteSpot", true)
	player.set_cutscene(false)
	_busy = false


func _read_note() -> void:
	if _busy:
		return
	_busy = true
	player.set_cutscene(true)
	await ReadCard.open(self, NOTE).closed
	await ThoughtBox.think(self, NOTE_THOUGHT).finished
	player.set_cutscene(false)
	_busy = false
	say("OVER THE ROOF AND UP THE HILL, KID.")

# ---------------------------------------------------------------- Ozark Club: pán Gentry

func _talk_gentry() -> void:
	if _busy or gentry_met:
		return
	_busy = true
	while not player.is_on_floor():
		await get_tree().physics_frame
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	player.sprite.flip_h = false
	var box := DialogBox.new()
	add_child(box)
	await _wait(0.3)
	await box.say(GENTRY, PORTRAIT_GENTRY, "A penguin in my office. Vito's boy, I presume. Sit down. Don't touch the cigars.")
	await box.say(RICCO, PORTRAIT_RICCO, "Mancini's here.")
	await box.say(GENTRY, PORTRAIT_GENTRY, "Under my floor. He's counting Chicago money in my basement, with his own guns. Nobody asked me.")
	await box.say(GENTRY, PORTRAIT_GENTRY, "This club has one rule, son. Upstairs, nobody shoots. That rule kept the peace for twenty years.")
	await box.say(GENTRY, PORTRAIT_GENTRY, "Mancini broke the peace. Below my floor, the rules are yours.")
	await box.say(RICCO, PORTRAIT_RICCO, "And the sheriff?")
	await box.say(GENTRY, PORTRAIT_GENTRY, "The sheriff plays poker on Thursdays. Today's Friday. Staff elevator's behind me.")
	await box.say(GHOST, PORTRAIT_GHOST, "I like this guy.", true)
	box.close()
	gentry_met = true
	_set_spot(^"StaffSpot", true)
	player.set_cutscene(false)
	_busy = false


## Debna dynamitu v počítacej miestnosti: doplní na tri palice (trezor sa inak nedá otvoriť)
func _take_tnt() -> void:
	if not rusty_met and player.dynamite < 0:
		player.give_dynamite(0)
	if player.dynamite >= DYNAMITE_FROM_RUSTY:
		bark("YOU GOT ENOUGH, KID.")
		return
	player.give_dynamite(DYNAMITE_FROM_RUSTY - maxi(player.dynamite, 0))
	_last_dyn = player.dynamite
	Sfx.play(&"pickup_ammo", player.global_position)
	_once(&"c6_tnt", "MINING DYNAMITE. NOW THAT VAULT.")


func _vault_broken() -> void:
	vault_open = true
	checkpoint = maxi(checkpoint, 18)
	_vault_scene.call_deferred()


func _vault_scene() -> void:
	await _wait(1.4)
	if _leaving:
		return
	bark("NOW THAT'S A KEY.")
	await _wait(2.4)
	while is_instance_valid(player) and (not player.is_on_floor() or int(player.state) == 3):
		await get_tree().physics_frame
	await ThoughtBox.think(self, VAULT_THOUGHT).finished
	say("DOWN THE HATCH, KID. AFTER HIM.")

# ---------------------------------------------------------------- koniec scény: banský tunel

func _leave_tunnel() -> void:
	if _leaving:
		return
	_leaving = true
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	for g in get_tree().get_nodes_in_group(&"enemies"):
		(g as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await ThoughtBox.think(self, END_THOUGHT).finished
	var black := _fade_rect()
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, 1.2)
	await tw.finished
	if ResourceLoader.exists(OZARKS):
		_go_next(OZARKS, 19)
		return
	# scéna C (Ozarky) ešte nie je – titulok a späť do menu (pokračovanie začne od posledného checkpointu)
	checkpoint = 18
	var line := _title_label("THE OZARKS", 16, Color8(245, 235, 209), -8)
	var sub := _title_label("TO BE CONTINUED...", 8, Color8(150, 230, 245), 14)
	black.add_child(line)
	black.add_child(sub)
	var tw2 := create_tween()
	tw2.tween_property(line, "modulate:a", 1.0, 0.8)
	tw2.tween_property(sub, "modulate:a", 1.0, 0.6)
	tw2.tween_interval(3.0)
	await tw2.finished
	LoadingScreen.go(get_tree(), MAIN_MENU, 0.4)
