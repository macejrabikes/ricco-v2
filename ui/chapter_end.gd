class_name ChapterEnd
extends CanvasLayer
## Obrazovka na konci kapitoly: čas, zabití, tiché zneškodnenia, presnosť, koľkokrát si ťa všimli, smrti
## a nájdené fotky (settings/run_stats.gd, world/secrets/secrets.gd) – riadky naskakujú jeden po druhom,
## čísla dobehnú, nakoniec pečiatka so známkou S / A / B / C / D. Najlepšia známka sa uloží (Progress.best_grades).
## Použitie namiesto LoadingScreen.go na konci kapitoly:  ChapterEnd.finish(self, 2, CHAPTER_3)
## F / Enter / klik preskočí animáciu, potom pokračuje do ďalšej scény.

const LoadingScreen := preload("res://ui/loading/loading_screen.gd")
const FONT := preload("res://ui/fonts/tiny5.ttf")
const CREAM := Color8(245, 235, 209)
const BRASS := Color8(199, 153, 71)
const DIM := Color8(150, 140, 120)
const RED := Color8(196, 58, 48)
const GRADE_COLORS := {"S": Color8(255, 214, 90), "A": Color8(150, 230, 245), "B": Color8(245, 235, 209),
		"C": Color8(199, 153, 71), "D": Color8(196, 58, 48)}
const NAMES := ["", "THE DON'S GHOST", "WHARF RATS", "THE BIG APPLE", "THE WIDOW", "THE WINDY CITY", "NEUTRAL GROUND"]
const ROMAN := ["", "I", "II", "III", "IV", "V", "VI"]

## Bežný čas kapitoly v minútach (plné body do PAR, nula pri dvojnásobku). Odhad – dolaď podľa playtestov.
const PAR_MIN := {1: 12.0, 2: 25.0, 3: 40.0, 4: 30.0, 5: 35.0, 6: 43.0}
const COP_PENALTY := 5.0   ## bodov za každého zastreleného policajta (kapitola V), najviac 20
const ROW_TIME := 0.25    ## s medzi riadkami
const COUNT_TIME := 0.35  ## s – číslo dobehne od nuly

var chapter: int = 0
var next_path: String = ""
var _rows: Array = []     ## [label, cieľová hodnota (float), formát (Callable)]
var _value_labels: Array[Label] = []
var _root: Control
var _stamp: Label
var _best: Label
var _prompt: InteractHint
var _prompt_wrap: Control   ## InteractHint si modulate pulzuje sám – mizne obal
var _anim: Tween
var _done_anim: bool = false
var _leaving: bool = false
var _t: float = 0.0


## Ukáže štatistiky kapitoly ch, potom LoadingScreen.go(next) a štatistiky sa vynulujú
static func finish(from: Node, ch: int, next: String) -> void:
	var e := ChapterEnd.new()
	e.chapter = ch
	e.next_path = next
	from.get_tree().root.add_child(e)


## Body 0–100 a známka. Smrti, presnosť, tichosť, čas a nájdené fotky.
static func score(ch: int) -> Dictionary:
	var pts := {}
	pts["deaths"] = maxf(0.0, 25.0 - 5.0 * RunStats.deaths)
	pts["accuracy"] = 25.0 * clampf((RunStats.accuracy() - 0.2) / 0.5, 0.0, 1.0) if RunStats.shots > 0 else 25.0
	var silent: float = float(RunStats.takedowns) / maxf(1.0, float(RunStats.kills))
	pts["stealth"] = 15.0 * clampf(silent / 0.3, 0.0, 1.0) * (1.0 if RunStats.alerts < 10 else 0.7)
	var par: float = float(PAR_MIN.get(ch, 30.0)) * 60.0
	pts["time"] = 15.0 * clampf((2.0 * par - RunStats.time) / par, 0.0, 1.0)
	var total: int = Secrets.total(ch)
	pts["secrets"] = 20.0 * (float(Secrets.found(ch)) / total if total > 0 else 1.0)
	if RunStats.cops > 0:
		pts["cops"] = -minf(20.0, COP_PENALTY * RunStats.cops)
	var sum: float = 0.0
	for v in pts.values():
		sum += v
	var g := "D"
	if sum >= 90.0:
		g = "S"
	elif sum >= 75.0:
		g = "A"
	elif sum >= 60.0:
		g = "B"
	elif sum >= 40.0:
		g = "C"
	return {"points": sum, "grade": g, "parts": pts}


func _ready() -> void:
	layer = 100   # nad stmievaním levelov aj pauzou, pod LoadingScreen (128)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var black := ColorRect.new()
	black.color = Color(0.02, 0.02, 0.03)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(black)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build()
	_play()


func _build() -> void:
	var title := _label("CHAPTER %s COMPLETE" % ROMAN[clampi(chapter, 0, ROMAN.size() - 1)], 24, CREAM)
	title.position = Vector2(64, 40)
	_root.add_child(title)
	var sub := _label(NAMES[clampi(chapter, 0, NAMES.size() - 1)], 8, Color8(150, 230, 245))
	sub.position = Vector2(66, 68)
	_root.add_child(sub)
	var line := ColorRect.new()
	line.color = BRASS
	line.position = Vector2(64, 84)
	line.size = Vector2(300, 1)
	_root.add_child(line)
	var total: int = Secrets.total(chapter)
	_rows = [
		["TIME", RunStats.time, func(v: float) -> String: return "%d:%02d" % [int(v) / 60, int(v) % 60]],
		["KILLS", float(RunStats.kills), func(v: float) -> String: return str(int(v))],
		["SILENT TAKEDOWNS", float(RunStats.takedowns), func(v: float) -> String: return str(int(v))],
		["ACCURACY", RunStats.accuracy() * 100.0, func(v: float) -> String: return "%d%%" % int(round(v)) if RunStats.shots > 0 else "-"],
		["TIMES SPOTTED", float(RunStats.alerts), func(v: float) -> String: return str(int(v))],
		["DEATHS", float(RunStats.deaths), func(v: float) -> String: return str(int(v))],
		["FAMILY PHOTOS", float(Secrets.found(chapter)), func(v: float) -> String: return "%d / %d" % [int(v), total]],
	]
	if chapter == 5 or RunStats.cops > 0:   # Chicago: policajti na Manciniho výplatnej listine – zabiť ich je hanba
		_rows.insert(2, ["COPS KILLED", float(RunStats.cops), func(v: float) -> String: return str(int(v))])
	var y: float = 100.0
	for r in _rows:
		var l := _label(r[0], 8, DIM)
		l.position = Vector2(66, y)
		l.modulate.a = 0.0
		_root.add_child(l)
		var v := _label("", 8, CREAM)
		v.position = Vector2(200, y)
		v.size = Vector2(164, 10)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.modulate.a = 0.0
		_root.add_child(v)
		_value_labels.append(v)
		var dots := ColorRect.new()   # bodkovaná čiara medzi názvom a hodnotou
		dots.color = Color(DIM, 0.25)
		dots.position = Vector2(66, y + 11)
		dots.size = Vector2(298, 1)
		dots.modulate.a = 0.0
		_root.add_child(dots)
		l.set_meta(&"dots", dots)
		v.set_meta(&"name", l)
		y += 20.0 if _rows.size() <= 7 else 18.0
	if RunStats.partial:
		var p := _label("STARTED MID-CHAPTER", 8, Color(DIM, 0.7))
		p.position = Vector2(66, y + 4)
		_root.add_child(p)
	_stamp = _label("", 96, CREAM)
	_stamp.size = Vector2(160, 110)
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp.position = Vector2(420, 110)
	_stamp.pivot_offset = _stamp.size / 2.0
	_stamp.rotation = -0.18
	_stamp.add_theme_constant_override(&"outline_size", 10)
	_stamp.modulate.a = 0.0
	_root.add_child(_stamp)
	var rank := _label("RANK", 8, DIM)
	rank.position = Vector2(420, 96)
	rank.size = Vector2(160, 10)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(rank)
	_best = _label("", 8, BRASS)
	_best.position = Vector2(420, 228)
	_best.size = Vector2(160, 10)
	_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best.modulate.a = 0.0
	_root.add_child(_best)
	_prompt_wrap = Control.new()
	_prompt_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_wrap.modulate.a = 0.0
	_root.add_child(_prompt_wrap)
	_prompt = InteractHint.new()
	_prompt_wrap.add_child(_prompt)
	_prompt.set_hint([KeyBindings.short(&"takedown"), "ENTER"], "CONTINUE")


func _play() -> void:
	var res := score(chapter)
	var grade: String = res["grade"]
	var record: bool = Progress.record_grade(chapter, grade) if not RunStats.partial else false
	_anim = create_tween().set_ignore_time_scale(true)
	_anim.tween_interval(0.4)
	for i in _rows.size():
		var v: Label = _value_labels[i]
		var name_l: Label = v.get_meta(&"name")
		var target: float = _rows[i][1]
		var fmt: Callable = _rows[i][2]
		_anim.tween_callback(func():
			Sfx.ui(&"ui_move")
			name_l.modulate.a = 1.0
			(name_l.get_meta(&"dots") as Control).modulate.a = 1.0
			v.modulate.a = 1.0)
		_anim.tween_method(func(x: float): v.text = fmt.call(x), 0.0, target, COUNT_TIME)
		_anim.tween_interval(ROW_TIME - 0.2)
	_anim.tween_interval(0.3)
	_anim.tween_callback(func():
		_stamp.text = grade
		_stamp.add_theme_color_override(&"font_color", GRADE_COLORS.get(grade, CREAM))
		_stamp.scale = Vector2(2.2, 2.2)
		Sfx.ui(&"ui_select")
		Sfx.play(&"punch_hit", Vector2.INF, -2.0))
	_anim.tween_property(_stamp, "modulate:a", 1.0, 0.1)
	_anim.parallel().tween_property(_stamp, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if record:
		_best.text = "NEW BEST!"
	elif Progress.best_grades.has(chapter):
		_best.text = "BEST: %s" % Progress.best_grades[chapter]
	_anim.tween_property(_best, "modulate:a", 1.0, 0.3)
	_anim.tween_interval(0.4)
	_anim.tween_callback(_show_prompt)


func _show_prompt() -> void:
	_done_anim = true
	create_tween().set_ignore_time_scale(true).tween_property(_prompt_wrap, "modulate:a", 1.0, 0.3)


## Preskočí animáciu – všetko hneď na konečné hodnoty
func _skip() -> void:
	if _anim:
		_anim.custom_step(60.0)


func _process(delta: float) -> void:
	_t += delta
	_prompt.position = Vector2((640.0 - _prompt.size.x) / 2.0, 318.0).floor()
	if _stamp.modulate.a > 0.9 and _stamp.text == "S":   # S sa jemne trbliece
		_stamp.modulate = Color(1, 1, 1).lerp(Color(1.35, 1.25, 1.0), 0.5 + 0.5 * sin(_t * 5.0))


func _input(event: InputEvent) -> void:
	var press: bool = event.is_action_pressed(&"takedown") or event.is_action_pressed(&"ui_accept") \
			or event.is_action_pressed(&"shoot") or event.is_action_pressed(&"jump")
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()   # pauza ani streľba to nedostane
	if not press or _leaving:
		return
	if not _done_anim:
		_skip()
		return
	_leaving = true
	Sfx.ui(&"ui_select")
	RunStats.reset()
	LoadingScreen.go(get_tree(), next_path, 0.4)
	# clona LoadingScreen je navrchu (128) – obrazovka zmizne až s pôvodnou scénou
	await get_tree().create_timer(1.0, true, false, true).timeout
	queue_free()


func _label(t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color8(14, 10, 12))
	l.add_theme_constant_override(&"outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
