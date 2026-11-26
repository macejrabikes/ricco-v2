class_name Level5
extends Node2D
## Kapitola V – The Windy City (Chicago, zima 1927). Ricco ide po stope consiglieriho Salvatora Manciniho („See you
## in Chicago.“ – kapitola IV, útes). Základ kapitoly (statické checkpointy, výbava, svetlice, hlášky ducha, zatknutie),
## každá z troch máp z neho dedí – medzi časťami jednej mapy sa nič nenačítava:
##   streets.tscn (streets.gd)  – Union Station → zasnežené ulice, dvory a nadzemka → tunel Lower Wacker Drive (konvoj s pivom)
##   river.tscn (river.gd)      – nábrežie → zdvíhacie mosty a člny na rieke → pivovar Lakeshore Ice & Malt
##   loop.tscn (loop.gd)        – strechy Loopu → burza Board of Trade → tanečná sála (bratia Brennanovci) → vlak (Mancini unikne)
##                                (checkpointy 14–20)
## Nové veci kapitoly: vietor (world/wind/wind_zone.gd), zdvíhacie mosty (world/bridge/drawbridge.gd),
## svetlica (weapons/flare/flare_projectile.gd – kláves G, dá ju taxikár Benny) a policajti na Manciniho výplatnej listine,
## ktorí nestrieľajú, ale zatýkajú – zatknutie = celá kapitola od začiatku (world/police/arrest.gd → arrested()).
## Scény píše Claude priamo ako .tscn (_art_src/ch5/build_*.py, obrázky _art_src/ch5/art_*.py – mimo repa).
## Godot docs: classes/class_tween, classes/class_canvaslayer, classes/class_area2d

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"
const STREETS := "res://levels/level5/streets.tscn"   ## mapa 1: stanica, ulice, tunel (checkpointy 0–7)
const RIVER := "res://levels/level5/river.tscn"       ## mapa 2: rieka, mosty, pivovar (checkpointy 8–13)
const LOOP := "res://levels/level5/loop.tscn"         ## mapa 3: burza, sála, vlak (checkpointy 14–20)
const LoadingScreen := preload("res://ui/loading/loading_screen.gd")
const PISTOL := preload("res://weapons/pistol/pistol.tres")          ## Colt 1911
const WINCHESTER := preload("res://weapons/winchester/winchester.tres")   ## Winchester 1897 po Iron Mikeovi
const TOMMY := preload("res://weapons/tommy/tommy.tres")
const FONT := preload("res://ui/fonts/tiny5.ttf")
const NIGHT := Color(0.74, 0.8, 0.9)               ## mafiáni sú v zimnej noci modrastejší
const TOMMY_START_AMMO := 30
const FLARES_FROM_BENNY := 3

## Checkpoint kapitoly – prežije smrť (reload scény), zatknutie ho vynuluje (celá kapitola od začiatku).
static var checkpoint: int = 0
static var barks: Array[StringName] = []            ## hlášky ducha, ktoré už zazneli (len raz za hru – prežijú aj zatknutie)
static var arrived: bool = false                    ## Riccove myšlienky na nástupišti už zazneli
static var benny_met: bool = false                  ## Benny dal Riccovi svetlicu (od tej chvíle G strieľa svetlice)
static var flares: int = 0                          ## svetlice, ktoré Ricco nesie do ďalšej časti
static var waybill_read: bool = false               ## Ricco čítal nákladný list konvoja (→ rieka a pivovar)
static var brewery_wrecked: bool = false            ## slad zhorel a kotly v pivovare praskli (river.gd)
static var ledgers_known: bool = false              ## Ricco čítal telegram – knihy sú v burze (river.gd)
static var ledgers_taken: bool = false              ## Manciniho knihy z burzy
static var out_of_bot: bool = false                 ## Ricco vyliezol z burzy oknom (po smrti začne na ulici pod ním)
static var brennan_phase: int = 1                   ## boss – fáza, v ktorej sa po smrti pokračuje
static var brennan_fallen: String = ""              ## ktorý brat padol prvý („mickey“ / „paddy“) – pri pokračovaní vo fáze 2–3
static var arrests: int = 0                         ## koľkokrát Ricca zatkli (duch to komentuje)
static var tommy_ammo: Array = [TOMMY_START_AMMO, 0]
static var carried: Array[WeaponData] = []          ## výbava pri vstupe do mapy; prázdne = začiatočná

var player: Node2D
var pcam: PhantomCamera2D
var _leaving: bool = false
var _say_queue: Array[String] = []
var _say_busy: float = 0.0


## Nová hra / nová kapitola – všetko odznova (barks ostanú, aby duch neopakoval rady)
static func reset() -> void:
	checkpoint = 0
	arrived = false
	benny_met = false
	flares = 0
	waybill_read = false
	brewery_wrecked = false
	ledgers_known = false
	ledgers_taken = false
	out_of_bot = false
	brennan_phase = 1
	brennan_fallen = ""
	tommy_ammo = [TOMMY_START_AMMO, 0]
	carried.clear()
	Food.reset()


## Scéna podľa checkpointu (po smrti sa pokračuje tam)
static func part_for(cp: int) -> String:
	if cp >= 14:
		return LOOP
	if cp >= 8:
		return RIVER
	return STREETS


## Zatknutie (world/police/arrest.gd): celá kapitola od začiatku – checkpoint 0, začiatočná výbava, bez svetlíc
func arrested() -> void:
	arrests += 1
	var keep := barks.duplicate()
	reset()
	barks = keep
	LoadingScreen.go(get_tree(), STREETS, 0.4)


## Spoločný začiatok každej mapy: hráč, kamera, výbava, svetlice, tma, spawn podľa checkpointu, noc na nepriateľoch.
## Vráti čiernu clonu (stiahne ju _fade_in), null = v scéne nie je hráč.
func _setup(map: Rect2i, dark: bool = true) -> ColorRect:
	var black := _fade_rect()
	black.color.a = 1.0
	player = get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		return null
	Progress.reach_chapter(5)
	pcam = player.get_node(^"PhantomCamera2D")
	_set_limits(map)
	var help := get_node_or_null(^"HUD/ControlsHelp") as Control
	if help:
		help.visible = false
	# výbava po kapitole IV: Colt 1911, Winchester 1897 a Thompson; čo Ricco cestou vymenil, ide ďalej (carried)
	var list: Array[WeaponData] = [PISTOL, WINCHESTER, TOMMY]
	if not carried.is_empty():
		list.assign(carried)
	player.akimbo_unlocked = true   # duch ukázal druhú ruku na konci kapitoly IV
	player.set_loadout(list)
	var ti: int = list.find(TOMMY)
	if ti >= 0:
		player.weapon_ammo[ti] = tommy_ammo.duplicate()
	player.focus.unlocked = true
	if benny_met:
		player.give_flares(flares)
	player.dark_area = dark
	player.light_zones = 0
	var spawn := get_node_or_null(NodePath("Spawn%d" % checkpoint)) as Node2D
	if spawn:
		player.global_position = spawn.global_position
	pcam.teleport_position.call_deferred()
	for g in get_tree().get_nodes_in_group(&"enemies"):
		var rig := g.get(&"rig") as Node2D
		if rig:
			rig.modulate = NIGHT
	return black


func _fade_in(black: ColorRect) -> void:
	var tw := create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(black, "color:a", 0.0, 1.0)
	tw.tween_callback(black.get_parent().queue_free)


func _connect(path: NodePath, f: Callable) -> void:
	var a := get_node_or_null(path) as Area2D
	if a:
		a.body_entered.connect(func(b: Node):
			if b == player:
				f.call())


## Checkpoint: oblasť CheckpointN v scéne → Level5.checkpoint = N (len dopredu)
func _checkpoints(from: int, to: int) -> void:
	for i in range(from, to + 1):
		var n: int = i
		_connect(NodePath("Checkpoint%d" % n), func(): checkpoint = maxi(checkpoint, n))


func _process(delta: float) -> void:
	if player == null:
		return
	_tick_say(delta)


## Hlášky ducha po jednej (aby sa neprekrývali)
func _tick_say(delta: float) -> void:
	_say_busy -= delta
	if _say_busy <= 0.0 and not _say_queue.is_empty():
		_say_busy = 3.4
		bark(_say_queue.pop_front())


## Odchod dverami: zvuk dverí, Ricco zmizne, stmievačka a ďalšia mapa (sound = false – bez dverí)
func _leave_door(path: String, cp: int, sound: bool = true) -> void:
	if _leaving:
		return
	_leaving = true
	player.set_cutscene(true)
	player.sprite.play(player._hat_anim(&"idle"))
	if sound:
		Sfx.play(&"door_open", player.global_position, -6.0)
	var black := _fade_rect()
	var tw := create_tween()
	tw.tween_property(player, "modulate:a", 0.0, 0.4)
	tw.parallel().tween_property(black, "color:a", 1.0, 0.8)
	await tw.finished
	_go_next(path, cp)


## Do ďalšej mapy: checkpoint jej začiatku, výbava, náboje Thompsonu a svetlice idú so sebou
func _go_next(path: String, cp: int) -> void:
	checkpoint = maxi(checkpoint, cp)
	carried.assign(player.loadout)
	var ti: int = carried.find(TOMMY)
	if ti >= 0:
		tommy_ammo = (player.weapon_ammo[ti] as Array).duplicate()
	flares = maxi(player.flares, 0)
	LoadingScreen.go(get_tree(), path, 0.4)


## Je mafián na ceste ešte živý?
func alive(path: NodePath) -> bool:
	var g := get_node_or_null(path) as Gangster
	return g != null and g.state != Gangster.State.DEAD

# ---------------------------------------------------------------- duch a hlášky

## Hláška ducha do radu – zaznie, keď dobehne predošlá
func say(t: String) -> void:
	_say_queue.append(t)


## Hláška len raz za hru (prežije smrť – statické barks)
func _once(key: StringName, t: String) -> void:
	if key in barks:
		return
	barks.append(key)
	say(t)


## Krátka hláška ducha nad Riccom (nezastaví hru, sama zmizne)
func bark(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", 8)
	l.add_theme_color_override(&"font_color", Color8(200, 244, 250))
	l.add_theme_color_override(&"font_outline_color", Color8(10, 24, 34))
	l.add_theme_constant_override(&"outline_size", 4)
	l.z_index = 40
	add_child(l)
	l.reset_size()
	var follow := func(): if is_instance_valid(l) and is_instance_valid(player): l.global_position = (player.global_position + Vector2(-l.size.x / 2.0, -78.0 - l.size.y + 18.0)).round()
	follow.call()
	var tw := create_tween()
	tw.tween_method(func(_v: float): follow.call(), 0.0, 1.0, 3.2)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(2.7)
	tw.tween_callback(l.queue_free)


## Krátka replika postavy nad jej hlavou (mafiáni) – nezastaví hru, sama zmizne. dy = výška textu nad nohami
func _speak(who: Node2D, t: String, dy: float = 84.0) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", 8)
	l.add_theme_color_override(&"font_color", Color8(245, 232, 200))
	l.add_theme_color_override(&"font_outline_color", Color8(20, 14, 12))
	l.add_theme_constant_override(&"outline_size", 4)
	l.z_index = 40
	add_child(l)
	l.reset_size()
	var follow := func(): if is_instance_valid(l) and is_instance_valid(who): l.global_position = (who.global_position + Vector2(-l.size.x / 2.0, -dy - l.size.y + 14.0)).round()
	follow.call()
	var tw := create_tween()
	tw.tween_method(func(_v: float): follow.call(), 0.0, 1.0, 2.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(2.4)
	tw.tween_callback(l.queue_free)

# ---------------------------------------------------------------- pomocné

func _wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


func _title_label(t: String, size: int, col: Color, dy: float) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)   # cez celú obrazovku, text v strede
	l.offset_top = dy
	l.offset_bottom = dy
	l.modulate.a = 0.0
	return l


func _set_limits(r: Rect2i) -> void:
	pcam.limit_left = r.position.x
	pcam.limit_top = r.position.y
	pcam.limit_right = r.end.x
	pcam.limit_bottom = r.end.y


func _fade_rect() -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	return r
