extends Level5
## Kapitola V – mapa 2: nábrežie Chicago River → most Clark St → kryhy, uhoľná loďka, remorkér so svetlometom →
## most Kinzie St → dvor pivovaru (pes) → pivovar Lakeshore Ice & Malt. Jedna scéna (_art_src/ch5/build_river.py).
##   Mosty sa zdvíhajú v cykle (world/bridge/drawbridge.gd) – páka v búdke ich podrží dole. Popod most Clark vedie
##   tichá cesta po nosníku. Rieka je ľadová: kto je vo vode dlhšie ako COLD_GRACE, mrzne (COLD_EVERY → zranenie).
##   Sklad: vrecia sladu podpáliť (svetlica alebo prestrelený sud s petrolejom – malt_stack.gd, kerosene_drum.gd).
##   Varňa: tri medené kotly prestreliť (brew_kettle.gd) – po prvom prasknutí stúpa pivo (beer_flood.gd), treba hore.
##   Kancelária: telegram od „S.M.“ (READ) – knihy sú v burze Board of Trade. Poklop na strechu → mapa 3 (loop.tscn).
## Checkpointy (Level5.checkpoint): 8 nábrežie, 9 pilier mosta Kinzie, 10 sklad, 11 varňa, 12 kancelária, 13 strecha.
## Godot docs: classes/class_canvasmodulate, classes/class_tween

const MAP := Rect2i(0, -720, 8400, 1100)
const TELEGRAM := preload("res://levels/level5/art/river/telegram_big.png")
const COLD_GRACE := 2.5      ## s vo vode, kým začne mrznúť
const COLD_EVERY := 2.2      ## s – potom raz za toľko zranenie
const BREW_X := 5100.0
const TINT_OUT := Color(0.54, 0.6, 0.8)
const TINT_IN := Color(0.62, 0.54, 0.48)
const FLARES_IN_CRATE := 2

const ARRIVE: Array[String] = [
	"The river. Half ice, half the coldest water in Illinois.",
	"The brewery's on the north bank. Main gate's crawling with cops, so I go the wet way.",
]
const TELEGRAM_THOUGHT: Array[String] = [
	"'A penguin. Not a joke.' He knows I'm here.",
	"The ledgers are in the Board of Trade. Seventh floor. Then we'll see who Mancini answers to.",
]
const BREWERY_THOUGHT: Array[String] = [
	"Lakeshore Ice & Malt. 'Pure ice since 1919.' Funny how ice needs copper kettles.",
]

var _cold: float = 0.0
var _cold_hurt: float = 0.0
var _rivers: Array[WaterZone] = []
var _inside: int = -1
var _darkness: CanvasModulate
var _snow: CPUParticles2D
var _amb: Node
var _malt_left: int = 0
var _kettles_left: int = 0
var _telegram_read: bool = false


func _ready() -> void:
	if checkpoint < 8:
		checkpoint = 8
	if checkpoint >= 14:
		get_tree().change_scene_to_file.call_deferred(part_for(checkpoint))
		return
	var black := _setup(MAP)
	if black == null:
		return
	_darkness = get_node_or_null(^"Darkness") as CanvasModulate
	_snow = get_node_or_null(^"Snow") as CPUParticles2D
	for r in get_tree().get_nodes_in_group(&"river"):
		_rivers.append(r as WaterZone)
	_checkpoints(9, 13)
	for z in get_tree().get_nodes_in_group(&"camera_zone"):
		if (z as Area2D).get_node(^"Shape").shape.get_rect().has_point((z as Area2D).to_local(player.global_position)):
			z.apply(player, true)
			break
	_connect(^"BankBark", func(): _once(&"c5_bridge", "THE BRIDGES GO UP AND DOWN ALL NIGHT.\nPULL THE LEVER IN THE HUT (%s) - IT HOLDS 'EM DOWN." % KeyBindings.short(&"takedown")))
	_connect(^"UnderBark", func(): _once(&"c5_under", "UNDER THE BRIDGE, NOBODY LOOKS.\nI USED TO PAY MY DEBTS DOWN HERE."))
	_connect(^"FloeBark", func(): _once(&"c5_floes", "ICE FLOES. DON'T FALL IN, KID -\nTHAT WATER'LL STOP YOUR HEART."))
	_connect(^"YardBark", func(): _once(&"c5_dog", "A DOG ON A CHAIN. HE SMELLS YOU\nIN THE DARK TOO - HAT HIM QUIET."))
	_connect(^"WarehouseBark", _warehouse_bark)
	_connect(^"VatBark", func(): _once(&"c5_vats", "COPPER KETTLES, FULL OF HOT BEER.\nPUT ENOUGH LEAD IN 'EM AND THEY POP."))
	_connect(^"OfficeBark", func(): _once(&"c5_office", "MANCINI'S DESK. CHECK THE PAPERS."))
	_connect(^"ExitRoof", _exit_roof)
	for i in 2:
		var sp := get_node_or_null(NodePath("FlareSpot%d" % (i + 1))) as InteractSpot
		if sp:
			sp.used.connect(_take_flares.bind(i + 1))
	var tel := get_node_or_null(^"TelegramSpot") as InteractSpot
	if tel:
		tel.used.connect(_read_telegram)
	# pivovar: slad a kotly (po smrti ostane zničené – Level5.brewery_wrecked)
	for m in get_tree().get_nodes_in_group(&"flammable"):
		if m.has_signal(&"burned"):
			if brewery_wrecked:
				m.burnt = true
				m.remove_from_group(&"flammable")
				(m.get_child(0) as Sprite2D).texture = preload("res://levels/level5/art/river/malt_burnt.png")
			else:
				_malt_left += 1
				m.burned.connect(_on_malt_burned)
	for k in get_tree().get_nodes_in_group(&"kettles"):
		if brewery_wrecked:
			k.broken = true
			(k.get_child(0) as Sprite2D).texture = preload("res://levels/level5/art/river/kettle_broken.png")
		else:
			_kettles_left += 1
			k.burst.connect(_on_kettle_burst)
	if brewery_wrecked:
		var flood := get_node_or_null(^"Flood")
		if flood:
			flood.set_level.call_deferred(flood.top_y)
	_update_zone(true)
	_fade_in(black)
	if checkpoint == 8 and not barks.has(&"c5_river_arrive"):
		barks.append(&"c5_river_arrive")
		_arrive()


func _arrive() -> void:
	var truck := get_node_or_null(^"ArriveTruck") as Node2D
	if truck:   # nákladiak, ktorým Ricco prišiel, odíde
		Sfx.play(&"car_engine", truck.global_position + Vector2(120, 80), -4.0)
		var tw := create_tween()
		tw.tween_interval(0.8)
		tw.tween_property(truck, "position:x", truck.position.x - 500.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(truck.queue_free)
	await _wait(1.0)
	await ThoughtBox.think(self, ARRIVE).finished


func _process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	_update_zone(false)
	_tick_cold(delta)


## Ľadová rieka: chvíľu sa dá plávať, potom mrzne (zranenie), duch varuje
func _tick_cold(delta: float) -> void:
	var p: Vector2 = player.global_position + Vector2(0, -12)
	var wet := false
	for r in _rivers:
		if r.find(p) >= 0:
			wet = true
			break
	if not wet:
		_cold = maxf(0.0, _cold - delta * 2.0)
		_cold_hurt = 0.0
		return
	_cold += delta
	if _cold > COLD_GRACE:
		_once(&"c5_cold", "GET OUTTA THAT WATER, KID!\nYOU'RE TURNIN' INTO A POPSICLE!")
		_cold_hurt -= delta
		if _cold_hurt <= 0.0:
			_cold_hurt = COLD_EVERY
			player.take_damage(1, player.global_position + Vector2(0, 30))


func _update_zone(instant: bool) -> void:
	var inside: int = 1 if player.global_position.x > BREW_X + 30.0 else 0
	if inside == _inside:
		return
	_inside = inside
	if _darkness:
		var c: Color = TINT_IN if inside == 1 else TINT_OUT
		if instant:
			_darkness.color = c
		else:
			create_tween().tween_property(_darkness, "color", c, 1.0)
	if _snow:
		_snow.emitting = inside == 0
		_snow.visible = inside == 0
	Sfx.music(&"intensity" if inside == 1 else &"rainy_noir")
	if is_instance_valid(_amb):
		_amb.queue_free()
	_amb = Sfx.loop(&"fire_loop" if inside == 1 else &"cold", self, Vector2.INF, -20.0 if inside == 1 else -12.0)
	if inside == 1 and not barks.has(&"c5_brewery"):
		barks.append(&"c5_brewery")
		ThoughtBox.think(self, BREWERY_THOUGHT)


func _warehouse_bark() -> void:
	if not brewery_wrecked:
		_once(&"c5_malt", "SACKS OF MALT. A FLARE (%s) AND THEY BURN LIKE\nCHRISTMAS. NO FLARES? SHOOT THE KEROSENE." % KeyBindings.short(&"flare"))


## Debna so svetlicami (loďka, podkrovie skladu)
func _take_flares(i: int) -> void:
	player.give_flares(FLARES_IN_CRATE)
	Sfx.play(&"pickup_ammo", player.global_position)
	var crate := get_node_or_null(NodePath("FlareCrate%d" % i)) as Sprite2D
	if crate:
		crate.modulate = Color(0.5, 0.5, 0.5)
	bark("+%d FLARES" % FLARES_IN_CRATE)


func _on_malt_burned() -> void:
	_malt_left -= 1
	if _malt_left == 0:
		say("THERE GOES A YEAR OF MALT.\nNOW THE KETTLES.")
		_check_wrecked()


func _on_kettle_burst() -> void:
	_kettles_left -= 1
	var flood := get_node_or_null(^"Flood")
	if flood:
		flood.rise()
	if _kettles_left == 2:
		say("THE BEER'S COMIN' UP!\nGET HIGH, KID - THE CATWALKS!")
	elif _kettles_left == 0:
		say("THAT'S ALL THREE.\nMANCINI'S GONNA BE DRINKIN' WATER.")
	_check_wrecked()


func _check_wrecked() -> void:
	if _malt_left <= 0 and _kettles_left <= 0:
		brewery_wrecked = true


## Telegram v kancelárii
func _read_telegram() -> void:
	Sfx.play(&"pickup_ammo", player.global_position, -10.0)
	await ReadCard.open(self, TELEGRAM).closed
	_telegram_read = true
	ledgers_known = true
	await ThoughtBox.think(self, TELEGRAM_THOUGHT).finished


## Strecha → mapa 3 (strechy Loopu). Najprv zničiť pivovar a prečítať telegram.
func _exit_roof() -> void:
	if _leaving:
		return
	if not brewery_wrecked:
		var parts: Array[String] = []
		if _malt_left > 0:
			parts.append("THE MALT")
		if _kettles_left > 0:
			parts.append("THE KETTLES")
		bark("NOT YET. %s STILL STANDIN'." % " AND ".join(parts))
		return
	if not ledgers_known:
		bark("CHECK MANCINI'S DESK FIRST.")
		return
	_leave_door(LOOP, 14, false)
