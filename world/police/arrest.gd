class_name Arrest
extends CanvasLayer
## Zatknutie (kapitola V – chicagskí policajti na Manciniho výplatnej listine, gangster.gd s arrests = true).
## Policajt Ricca nezbije, ale chytí – záblesk fotoaparátu (fotka do kartotéky), čierna obrazovka s pečiatkou ARRESTED
## a kapitola ide OD ZAČIATKU (checkpointy neplatia). Level rozhodne, kam sa ide: ak má metódu arrested(), zavolá ju
## (levels/level5/level5.gd – vynuluje kapitolu a načíta prvú scénu), inak sa scéna len načíta znova.
## Do štatistík kapitoly sa ráta ako smrť (RunStats.died). Godot docs: tutorials/scripting/pausing_games

const FONT := preload("res://ui/fonts/tiny5.ttf")
const CREAM := Color8(245, 235, 209)
const RED := Color8(196, 58, 48)
const DIM := Color8(150, 140, 120)
const LINES: Array[String] = [
	"Mancini's cops don't take bribes from penguins.",
	"Book him. Name: unknown. Species: penguin.",
	"Cook County Jail. Again. From the top, kid.",
	"The Don's ghost can't post bail.",
]

static var _active: bool = false

var _cop: Node2D
var _player: Node2D
var _black: ColorRect
var _flash: ColorRect
var _root: Control
var _prompt: InteractHint
var _ready_go: bool = false
var _leaving: bool = false


## Policajt cop chytil Ricca (player). Viackrát naraz sa nespustí.
static func start(cop: Node2D, player: Node2D) -> void:
	if _active or player == null or player.get(&"state") == 3:   # 3 = DEAD
		return
	_active = true
	var a := Arrest.new()
	a._cop = cop
	a._player = player
	player.get_tree().root.add_child(a)


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _player.has_method(&"set_cutscene"):
		_player.set_cutscene(true)
	_player.set(&"velocity", Vector2.ZERO)
	Sfx.play(&"whistle", _player.global_position, -2.0)
	Sfx.play(&"punch_hit", _player.global_position, -4.0)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_black = ColorRect.new()
	_black.color = Color(0.02, 0.02, 0.03, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	_build()
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(0.5)
	tw.tween_callback(func(): Sfx.play(&"lid_pop", Vector2.INF, 2.0))   # cvak fotoaparátu
	tw.tween_property(_flash, "color:a", 1.0, 0.04)
	tw.tween_callback(func(): get_tree().paused = true)
	tw.tween_property(_black, "color:a", 1.0, 0.05)
	tw.tween_property(_flash, "color:a", 0.0, 0.5)
	tw.tween_property(_root, "modulate:a", 1.0, 0.4)
	tw.tween_interval(0.6)
	tw.tween_callback(func():
		_ready_go = true
		_prompt.visible = true)


func _build() -> void:
	var mug := Control.new()   # kartička z kartotéky: rám, výškové čiary a číslo
	mug.position = Vector2(232, 54)
	mug.size = Vector2(176, 118)
	mug.draw.connect(func():
		mug.draw_rect(Rect2(Vector2.ZERO, mug.size), Color8(40, 38, 36))
		for i in 6:
			var y: float = 12.0 + i * 18.0
			mug.draw_line(Vector2(6, y), Vector2(mug.size.x - 6, y), Color(DIM, 0.35), 1.0)
			mug.draw_string(FONT, Vector2(8, y - 2), "%d'" % (6 - i), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(DIM, 0.6))
		mug.draw_rect(Rect2(Vector2.ZERO, mug.size), CREAM, false, 1.0)
		mug.draw_rect(Rect2(Vector2(48, 78), Vector2(80, 26)), Color8(20, 20, 22))
		mug.draw_string(FONT, Vector2(54, 88), str(_info().get("dept", "CHICAGO P.D.")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, CREAM)
		mug.draw_string(FONT, Vector2(60, 100), "No. %05d" % (1927 + randi() % 80000), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, CREAM))
	_root.add_child(mug)
	# silueta tučniaka v klobúku na kartičke
	var pen := Control.new()
	pen.position = mug.position + Vector2(68, 18)
	pen.draw.connect(func():
		pen.draw_rect(Rect2(Vector2(6, 8), Vector2(28, 50)), Color8(18, 18, 20))
		pen.draw_rect(Rect2(Vector2(12, 18), Vector2(16, 36)), Color8(220, 216, 206))
		pen.draw_rect(Rect2(Vector2(2, 2), Vector2(36, 6)), Color8(18, 18, 20))
		pen.draw_rect(Rect2(Vector2(10, -6), Vector2(20, 9)), Color8(18, 18, 20))
		pen.draw_rect(Rect2(Vector2(17, 16), Vector2(6, 3)), Color8(232, 160, 40)))
	_root.add_child(pen)
	var stamp := Label.new()
	stamp.text = "ARRESTED"
	stamp.add_theme_font_override(&"font", FONT)
	stamp.add_theme_font_size_override(&"font_size", 32)
	stamp.add_theme_color_override(&"font_color", RED)
	stamp.add_theme_color_override(&"font_outline_color", Color8(20, 8, 8))
	stamp.add_theme_constant_override(&"outline_size", 6)
	stamp.size = Vector2(320, 40)
	stamp.position = Vector2(160, 110)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.pivot_offset = stamp.size / 2.0
	stamp.rotation = -0.12
	_root.add_child(stamp)
	var l := Label.new()
	var info := _info()
	l.text = str(info.get("line", LINES.pick_random())) + "\n" + str(info.get("tail", "THE CHAPTER STARTS OVER."))
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", 8)
	l.add_theme_color_override(&"font_color", CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(640, 30)
	l.position = Vector2(0, 196)
	_root.add_child(l)
	_prompt = InteractHint.new()
	_prompt.visible = false
	_root.add_child(_prompt)
	_prompt.set_hint([KeyBindings.short(&"takedown"), "ENTER"], "CONTINUE")


func _process(_delta: float) -> void:
	_prompt.position = Vector2((640.0 - _prompt.size.x) / 2.0, 300.0).floor()


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
	var press: bool = event.is_action_pressed(&"takedown") or event.is_action_pressed(&"ui_accept") \
			or event.is_action_pressed(&"shoot") or event.is_action_pressed(&"jump")
	if not press or not _ready_go or _leaving:
		return
	_leaving = true
	Sfx.ui(&"ui_select")
	RunStats.died()
	var scene := get_tree().current_scene
	get_tree().paused = false
	if scene and scene.has_method(&"arrested"):
		scene.arrested()
	else:
		get_tree().reload_current_scene()
	await get_tree().create_timer(1.0, true, false, true).timeout
	_active = false
	queue_free()


## Level môže zmeniť texty (kapitola VI – šerif v Hot Springs): metóda arrest_info() -> {dept, line, tail}
func _info() -> Dictionary:
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene and scene.has_method(&"arrest_info"):
		return scene.arrest_info()
	return {}


func _exit_tree() -> void:
	_active = false
