extends Level5
## Kapitola V – mapa 1: Union Station → Canal Street → strechy alebo ulica → nadzemka Lake St → Upper Wacker →
## tunel Lower Wacker Drive (konvoj s pivom). Jedna scéna bez načítavania (scénu píše _art_src/ch5/build_streets.py,
## obrázky _art_src/ch5/art_*.py). Kamera mení hranice cez world/fx/camera_zone.gd (stanica / ulice / tunel).
##   A stanica (podlaha y 120): Ricco vystúpi z Pullmanu. Policajti zatýkajú (arrests) – cez väznicu nad nástupišťom,
##     balkón a strechy stánkov sa dá prejsť horom; lampy zhasne klobúk. Hore po schodisku dverami na Canal Street.
##   B ulice (y 0): taxikár Benny (rozhovor → svetlica, AbilityPopup „flare“). Ďalej dve cesty: strechy (vietor, ľad,
##     rebríky, šnúra na prístrešok nadzemky) alebo ulica (zátarasa s policajtmi, šoféri pri sude s ohňom).
##     Nástupište nadzemky Lake St (y −200, vlaky v pozadí – el_train.gd) → železné schody dolu na Upper Wacker →
##     služobné dvere (OPEN) do tunela, alebo okolo policajtov dolu rampou.
##   C tunel (y 300): para z mriežok (steam_vent.gd), nákladiaky, konvoj pri rampe skladu. Nákladný list (READ)
##     → na posledný nákladiak (HOP ON) → mapa 2 (river.tscn, checkpoint 8).
## Checkpointy (Level5.checkpoint): 0 vlak, 1 hala s pokladňami, 2 Veľká hala, 3 Canal St, 4 strecha lahôdok,
## 5 nástupište nadzemky, 6 tunel, 7 konvoj.
## Godot docs: classes/class_canvasmodulate, classes/class_tween

const MAP := Rect2i(0, -760, 8400, 1180)
const PORTRAIT_BENNY := preload("res://world/npc/art/portrait_benny.png")
const PORTRAIT_RICCO := preload("res://characters/don/portrait_ricco.png")
const PORTRAIT_GHOST := preload("res://characters/don/portrait_ghost.png")
const WAYBILL := preload("res://levels/level5/art/tunnel/waybill_big.png")
const TICKET := preload("res://levels/level5/art/station/ticket_big.png")        ## Riccov lístok (príchod)
const BENNY_CARD := preload("res://levels/level5/art/city/benny_card_big.png")   ## Bennyho vizitka
const BENNY := "BENNY"
const RICCO := "RICCO"
const GHOST := "DON VITO"

## Zóny mapy: tma (CanvasModulate), hudba a prostredie
enum Zone { STATION, STREET, TUNNEL }
const TINTS := {Zone.STATION: Color(0.8, 0.73, 0.64), Zone.STREET: Color(0.56, 0.62, 0.8), Zone.TUNNEL: Color(0.44, 0.45, 0.53)}
const MUSIC := {Zone.STATION: &"night_cafe", Zone.STREET: &"rainy_noir", Zone.TUNNEL: &"desolation"}
const AMBIENCE := {Zone.STATION: &"crowd", Zone.STREET: &"cold", Zone.TUNNEL: &"tunnels"}
const AMB_DB := {Zone.STATION: -22.0, Zone.STREET: -12.0, Zone.TUNNEL: -10.0}

const ARRIVE: Array[String] = [
	"Chicago. Colder than a loan shark's heart.",
	"Mancini got off this same train two days ago. Somebody in this town knows where he went.",
]
const BACK_AGAIN: Array[String] = [
	"Back on the platform. Cuffs off, chapter on.",
	"This time nobody in blue lays a hand on me.",
]
const WAYBILL_THOUGHT: Array[String] = [
	"'S.M.' Salvatore Mancini signs for the beer himself.",
	"A brewery up the river. And the Brennan brothers, paid in full.",
]

var _zone: int = -1
var _amb: Node
var _tint_tw: Tween
var _darkness: CanvasModulate
var _snow: CPUParticles2D
var _busy: bool = false
var _hop: InteractSpot


func _ready() -> void:
	if checkpoint >= 8:   # zomrel na rieke alebo ďalej → rovno tam
		get_tree().change_scene_to_file.call_deferred(part_for(checkpoint))
		return
	var black := _setup(MAP)
	if black == null:
		return
	_darkness = get_node_or_null(^"Darkness") as CanvasModulate
	_snow = get_node_or_null(^"Snow") as CPUParticles2D
	_checkpoints(1, 7)
	# kamera: zóna podľa miesta, kde Ricco začína (inak by sa hranice nastavili až pri vstupe do zóny)
	for z in get_tree().get_nodes_in_group(&"camera_zone"):
		if (z as Area2D).get_node(^"Shape").shape.get_rect().has_point((z as Area2D).to_local(player.global_position)):
			z.apply(player, true)
			break
	# hlášky ducha
	_connect(^"StationBark", func(): _once(&"c5_cops", "SEE THE BLUE COAT? MANCINI PAYS HIM.\nIF HE GRABS YOU, WE START OVER FROM THE TRAIN."))
	_connect(^"HallBark", func(): _once(&"c5_lamps", "COPS DON'T SEE IN THE DARK.\nKNOCK THE LAMPS OUT WITH THE HAT (%s)." % KeyBindings.short(&"throw_hat")))
	_connect(^"BennyBark", func(): if not benny_met: _once(&"c5_cab", "THAT CAB... I KNOW THAT CAB."))
	_connect(^"RoofBark", func(): _once(&"c5_wind", "WIND'S PICKIN' UP. WHEN IT GUSTS, SNEAK (%s)\nOR IT'LL BLOW YOU RIGHT OFF THE ROOF." % KeyBindings.short(&"sneak")))
	_connect(^"StreetBark", func(): _once(&"c5_block", "A ROADBLOCK. TAKE THE ROOFS, KID -\nOR FIRE A FLARE (%s) AND LET 'EM GO LOOK." % KeyBindings.short(&"flare")))
	_connect(^"ElBark", func(): _once(&"c5_el", "THE EL. THE CONVOY RUNS UNDER\nWACKER DRIVE - KEEP GOING EAST."))
	_connect(^"WackerBark", func(): _once(&"c5_ramp", "COPS ON THE RAMP.\nTHAT SERVICE DOOR GOES DOWN TOO."))
	_connect(^"TunnelBark", func(): _once(&"c5_tunnel", "LOWER WACKER. STEAM, TRUCKS AND BEER.\nMIND THE GRATES."))
	_connect(^"ConvoyBark", func(): _once(&"c5_convoy", "THERE'S THE CONVOY.\nFIND OUT WHERE THE BEER GOES."))
	var benny := get_node_or_null(^"BennySpot") as InteractSpot
	if benny:
		if benny_met:
			benny.queue_free()
		else:
			benny.used.connect(_talk_benny)
	var service := get_node_or_null(^"ServiceSpot") as InteractSpot
	if service:
		service.once = false
		service.used.connect(_service_door)
	var wb := get_node_or_null(^"WaybillSpot") as InteractSpot
	if wb:
		if waybill_read:
			wb.queue_free()
			_make_hop()
		else:
			wb.used.connect(_read_waybill)
	_update_zone(true)
	_fade_in(black)
	if checkpoint == 0:
		_arrive()


func _arrive() -> void:
	await _wait(0.9)
	if arrests > 0 and not arrived:
		arrived = true
		await ThoughtBox.think(self, BACK_AGAIN).finished
		return
	if not arrived:
		arrived = true
		Sfx.play(&"steam_hiss", Vector2(300, 60), -10.0)
		await ReadCard.open(self, TICKET).closed
		await ThoughtBox.think(self, ARRIVE).finished


func _process(delta: float) -> void:
	super(delta)
	if player:
		_update_zone(false)


## Stanica / ulice / tunel: farba tmy, hudba, prostredie a sneh sa zmenia pri prechode
func _zone_at(p: Vector2) -> int:
	if p.x < 2420.0 and p.y > -340.0:
		return Zone.STATION
	if p.x > 6000.0 and p.y > 40.0:
		return Zone.TUNNEL
	return Zone.STREET


func _update_zone(instant: bool) -> void:
	var z: int = _zone_at(player.global_position)
	if z == _zone:
		return
	_zone = z
	if _darkness:
		if _tint_tw and _tint_tw.is_valid():
			_tint_tw.kill()
		if instant:
			_darkness.color = TINTS[z]
		else:
			_tint_tw = create_tween()
			_tint_tw.tween_property(_darkness, "color", TINTS[z] as Color, 1.2)
	Sfx.music(MUSIC[z])
	if is_instance_valid(_amb):
		var old := _amb
		var tw := create_tween()
		tw.tween_property(old, "volume_db", -40.0, 1.0)
		tw.tween_callback(old.queue_free)
	_amb = Sfx.loop(AMBIENCE[z], self, Vector2.INF, AMB_DB[z])
	if _snow:
		_snow.emitting = z == Zone.STREET
		_snow.visible = z == Zone.STREET


## Taxikár Benny: rozhovor, dá Riccovi svetlicu (G) a tri svetlice
func _talk_benny() -> void:
	if _busy or benny_met:
		return
	_busy = true
	while not player.is_on_floor():
		await get_tree().physics_frame
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	var benny := get_node_or_null(^"Benny") as Node2D
	if benny:
		player.sprite.flip_h = benny.global_position.x < player.global_position.x
	var box := DialogBox.new()
	add_child(box)
	await _wait(0.3)
	await box.say(BENNY, PORTRAIT_BENNY, "Well, I'll be. A penguin in a fedora. You gotta be Vito's kid.")
	await box.say(RICCO, PORTRAIT_RICCO, "Ricco. You knew the Don?")
	await box.say(BENNY, PORTRAIT_BENNY, "Drove him all over New York back in '19. Best tipper I ever had. Sorry about what happened, kid.")
	await box.say(BENNY, PORTRAIT_BENNY, "You're lookin' for Mancini. Half the cops in this town are on his payroll. They don't shoot - they cuff. And a cuffed penguin don't come back.")
	await box.say(RICCO, PORTRAIT_RICCO, "Where is he?")
	await box.say(BENNY, PORTRAIT_BENNY, "He sells beer now. Lakeshore Ice & Malt - calls it 'ice', pays half the city with it. Nobody knows where the brewery is.")
	await box.say(BENNY, PORTRAIT_BENNY, "But a convoy rolls tonight, down in Lower Wacker. Follow the beer trucks, you find the man.")
	await box.say(BENNY, PORTRAIT_BENNY, "Here. Vito left this in my glovebox. Flare pistol. Lights up the dark, makes folks come runnin'... and sets things on fire.")
	await box.say(RICCO, PORTRAIT_RICCO, "...Things?")
	await box.say(BENNY, PORTRAIT_BENNY, "Things. Three flares, that's all I got. Streets are crawlin' with cops - go over the roofs. And mind the wind, it'll toss you like a hat.")
	await box.say(GHOST, PORTRAIT_GHOST, "Benny Kowalski! Still owes me a ride to Philly.", true)
	box.close()
	benny_met = true
	player.give_flares(FLARES_FROM_BENNY)
	Sfx.play(&"pickup_ammo", player.global_position)
	checkpoint = maxi(checkpoint, 3)
	var pop := AbilityPopup.unlock(self, &"flare")
	if pop:
		await pop.closed
	await ReadCard.open(self, BENNY_CARD).closed   # Benny mu strčí vizitku
	player.set_cutscene(false)
	_busy = false
	say("SHOOT A FLARE AT A WALL - THEY ALL\nGO LOOK. THEN YOU GO THE OTHER WAY.")


## Služobné dvere na Upper Wacker → schodisko dolu → tunel (za stĺpom, v tme)
func _service_door() -> void:
	if _busy:
		return
	_busy = true
	var to := get_node_or_null(^"ServiceOut") as Node2D
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	Sfx.play(&"door_open", player.global_position, -6.0)
	var black := _fade_rect()
	var tw := create_tween()
	tw.tween_property(player, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(black, "color:a", 1.0, 0.5)
	await tw.finished
	player.global_position = to.global_position
	player.velocity = Vector2.ZERO
	checkpoint = maxi(checkpoint, 6)
	for z in get_tree().get_nodes_in_group(&"camera_zone"):
		if z.name == &"CamTunnel":
			z.apply(player, true)
	pcam.teleport_position()
	_update_zone(true)
	Sfx.play(&"door_close", player.global_position, -8.0)
	await _wait(0.4)
	var tw2 := create_tween()
	tw2.tween_property(black, "color:a", 0.0, 0.5)
	tw2.parallel().tween_property(player, "modulate:a", 1.0, 0.4)
	await tw2.finished
	black.get_parent().queue_free()
	player.set_cutscene(false)
	_busy = false


## Nákladný list na rampe skladu → kam ide pivo (mapa 2) a posledný nákladiak sa naštartuje
func _read_waybill() -> void:
	Sfx.play(&"pickup_ammo", player.global_position, -10.0)
	await ReadCard.open(self, WAYBILL).closed
	waybill_read = true
	var sprite := get_node_or_null(^"Waybill") as CanvasItem
	if sprite:
		sprite.visible = false
	await ThoughtBox.think(self, WAYBILL_THOUGHT).finished
	_make_hop()
	say("THAT TRUCK'S HEADIN' OUT.\nHOP ON THE BACK, KID!")


func _make_hop() -> void:
	if _hop:
		return
	Sfx.loop(&"car_engine", self, Vector2(8150, 270), -12.0, &"SFX")
	_hop = InteractSpot.new()
	_hop.verb = "HOP ON"
	_hop.hint_offset = Vector2(0, -40)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(150, 70)
	cs.shape = r
	_hop.add_child(cs)
	_hop.position = Vector2(8070, 210)
	add_child(_hop)
	_hop.used.connect(_ride_truck)


## Na plošinu nákladiaka medzi sudy → nákladiak odíde (mapa 2: rieka)
func _ride_truck() -> void:
	if _leaving:
		return
	_leaving = true
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	var truck := get_node_or_null(^"Truck4") as Node2D
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector2(8060, 242), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	Sfx.play(&"car_engine", player.global_position, -2.0)
	var black := _fade_rect()
	var tw2 := create_tween()
	if truck:
		tw2.tween_property(truck, "position:x", truck.position.x + 260.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw2.parallel().tween_property(player, "global_position:x", player.global_position.x + 260.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.parallel().tween_property(black, "color:a", 1.0, 1.4).set_delay(0.3)
	await tw2.finished
	_go_next(RIVER, 8)
