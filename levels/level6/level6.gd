class_name Level6
extends Node2D
## Kapitola VI – Neutral Ground (z Chicaga na juh do Hot Springs, Arkansas, február 1927). Mancini odpojil Monarch
## na konci kapitoly V – Ricco sa preberie na prérii, chytí nákladný vlak a ide za ním na juh. Základ kapitoly
## (statické checkpointy, výbava, svetlice, dynamit, hlášky ducha), každá z troch scén z neho dedí:
##   rail.tscn (rail.gd)        – prérie a výhybňa → nákladný vlak (mosty, tunel, tulák Rusty, dynamit) → brzda
##                                (checkpointy 0–7)
##   springs.tscn (springs.gd)  – Hot Springs: Central Avenue (neutral ground – nestrieľa sa), potok pod ulicou,
##                                kúpele Sovereign, Ozark Club, počítacia miestnosť, trezor, banský tunel (checkpointy 8–18)
##   ozarks.tscn (ozarks.gd)    – Ozarky: píla, jazierko s guľatinou, depo, naháňačka na drezine, most nad roklinou
##                                (boss Deacon Ames – characters/deacon/), roklina a koniec kapitoly (checkpointy 19–24)
## Nové veci kapitoly: idúci vlak (pozadie a koľaj ubiehajú, vozne stoja), mosty a tunel oproti vlaku
## (levels/level6/sweeper.gd), dynamit (weapons/dynamite/dynamite_projectile.gd – kláves T, dá ho Rusty).
## Scény píše Claude priamo ako .tscn (_art_src/ch6/build_*.py, obrázky _art_src/ch6/art_*.py – mimo repa).
## Godot docs: classes/class_tween, classes/class_canvaslayer, classes/class_area2d

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"
const RAIL := "res://levels/level6/rail.tscn"         ## scéna A: prérie, vlak (checkpointy 0–7)
const SPRINGS := "res://levels/level6/springs.tscn"   ## scéna B: Hot Springs (checkpointy 8–18)
const OZARKS := "res://levels/level6/ozarks.tscn"     ## scéna C: Ozarky (checkpointy 19–24)
const LoadingScreen := preload("res://ui/loading/loading_screen.gd")
const PISTOL := preload("res://weapons/pistol/pistol.tres")          ## Colt 1911
const WINCHESTER := preload("res://weapons/winchester/winchester.tres")   ## Winchester 1897
const TOMMY := preload("res://weapons/tommy/tommy.tres")
const FONT := preload("res://ui/fonts/tiny5.ttf")
const DAWN := Color(0.86, 0.8, 0.9)                ## mafiáni za úsvitu (pred východom slnka) trochu modrastejší
const TOMMY_START_AMMO := 30
const FLARES_START := 2
const DYNAMITE_FROM_RUSTY := 3

## Checkpoint kapitoly – prežije smrť (reload scény)
static var checkpoint: int = 0
static var barks: Array[StringName] = []            ## hlášky ducha, ktoré už zazneli (len raz za hru)
static var woke: bool = false                       ## Riccove myšlienky po prebudení na streche Monarchu už zazneli
static var lever_pulled: bool = false               ## výhybka prestavená – nákladný vlak zastal pod vodárňou
static var rusty_met: bool = false                  ## tulák Rusty dal Riccovi mapu a dynamit (od tej chvíle T hádže dynamit)
static var fell: bool = false                       ## Ricco spadol z vlaku (duch to pri návrate raz okomentuje)
static var flares: int = FLARES_START               ## svetlice, ktoré Ricco nesie (zvyšok z Chicaga)
static var dynamite: int = 0                        ## dynamit, ktorý Ricco nesie do ďalšej časti
static var tommy_ammo: Array = [TOMMY_START_AMMO, 0]
static var carried: Array[WeaponData] = []          ## výbava pri vstupe do scény; prázdne = začiatočná
static var arrived: bool = false                    ## Riccove myšlienky po príchode do Hot Springs už zazneli
static var eavesdropped: bool = false               ## Ricco vo vetracom kanáli počul Manciniho a posla (súkromná kabína 7)
static var gentry_met: bool = false                 ## pán Gentry dovolil streľbu pod herňou a pustil Ricca výťahom dolu
static var vault_open: bool = false                 ## trezor pod Ozark Clubom vyrazený dynamitom (prázdny)
static var deacon_phase: int = 0                    ## fáza boja s Deaconom Amesom na moste (po smrti pokračuje v nej)

var player: Node2D
var pcam: PhantomCamera2D
var _leaving: bool = false
var _say_queue: Array[String] = []
var _say_busy: float = 0.0


## Nová hra / nová kapitola – všetko odznova (barks ostanú, aby duch neopakoval rady)
static func reset() -> void:
	checkpoint = 0
	woke = false
	lever_pulled = false
	rusty_met = false
	fell = false
	flares = FLARES_START
	dynamite = 0
	tommy_ammo = [TOMMY_START_AMMO, 0]
	carried.clear()
	arrived = false
	eavesdropped = false
	gentry_met = false
	vault_open = false
	deacon_phase = 0
	Food.reset()


## Scéna podľa checkpointu (po smrti sa pokračuje tam)
static func part_for(cp: int) -> String:
	if cp >= 19 and ResourceLoader.exists(OZARKS):
		return OZARKS
	if cp >= 8 and ResourceLoader.exists(SPRINGS):
		return SPRINGS
	return RAIL


## Spoločný začiatok každej scény: hráč, kamera, výbava, svetlice, dynamit, tma, spawn podľa checkpointu.
## Vráti čiernu clonu (stiahne ju _fade_in), null = v scéne nie je hráč.
func _setup(map: Rect2i, dark: bool = true) -> ColorRect:
	var black := _fade_rect()
	black.color.a = 1.0
	player = get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		return null
	Progress.reach_chapter(6)
	pcam = player.get_node(^"PhantomCamera2D")
	_set_limits(map)
	var help := get_node_or_null(^"HUD/ControlsHelp") as Control
	if help:
		help.visible = false
	# výbava z Chicaga: Colt 1911, Winchester 1897 a Thompson; čo Ricco cestou vymenil, ide ďalej (carried)
	var list: Array[WeaponData] = [PISTOL, WINCHESTER, TOMMY]
	if not carried.is_empty():
		list.assign(carried)
	player.akimbo_unlocked = true   # duch ukázal druhú ruku na konci kapitoly IV
	player.set_loadout(list)
	var ti: int = list.find(TOMMY)
	if ti >= 0:
		player.weapon_ammo[ti] = tommy_ammo.duplicate()
	player.focus.unlocked = true
	player.give_flares(flares)   # svetlicu má od Bennyho (kapitola V)
	if rusty_met:
		player.give_dynamite(dynamite)
	player.dark_area = dark
	player.light_zones = 0
	var spawn := get_node_or_null(NodePath("Spawn%d" % checkpoint)) as Node2D
	if spawn:
		player.global_position = spawn.global_position
	pcam.teleport_position.call_deferred()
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


## Checkpoint: oblasť CheckpointN v scéne → Level6.checkpoint = N (len dopredu)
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
	dynamite = maxi(player.dynamite, 0)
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
