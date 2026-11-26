extends Node2D
## Stúpajúce pivo vo varni pivovaru (kapitola V – river.tscn): keď praskne kotol, pivo zaleje varňu a hladina stúpa
## (rise()) až po top_y – Ricco musí hore po lávkach a rebríkoch. V pive sa pláva (WaterZone), sudy na ňom plávajú
## (skupina „floaters“). Kto je príliš dlho celý pod hladinou (DROWN_TIME), topí sa – raz za DROWN_EVERY ho to zraní.
## Poloha uzla = ľavý horný roh oblasti; rect = celá oblasť (spodok = dno varne), hladina začína na start_y (globálne).
## Godot docs: classes/class_tween (tween_method), classes/class_sprite2d (region)

const BEER := preload("res://levels/level5/art/river/beer.png")
const TOP := preload("res://levels/level5/art/river/beer_top.png")
const DROWN_TIME := 5.0
const DROWN_EVERY := 1.6

@export var width: float = 1400.0
@export var bottom_y: float = 0.0        ## globálne – dno
@export var start_y: float = 0.0         ## globálne – hladina na začiatku (= dno → žiadne pivo)
@export var top_y: float = -260.0        ## globálne – kam hladina vystúpi
@export var rise_time: float = 34.0

var level: float
var _wz: WaterZone
var _deep: Sprite2D
var _top: Sprite2D
var _under: float = 0.0
var _hurt: float = 0.0
var _rising: bool = false
var _gurgle: Node


func _ready() -> void:
	_wz = WaterZone.new()
	_wz.rects = [Rect2(0, 0, width, 0)]
	_wz.open_top = [true]
	add_child(_wz)
	_wz.position = Vector2.ZERO
	_deep = Sprite2D.new()
	_deep.texture = BEER
	_deep.centered = false
	_deep.region_enabled = true
	_deep.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_deep.z_index = 6
	_deep.modulate = Color(1, 1, 1, 0.82)
	add_child(_deep)
	_top = Sprite2D.new()
	_top.texture = TOP
	_top.centered = false
	_top.region_enabled = true
	_top.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_top.region_rect = Rect2(0, 0, width, 10)
	_top.z_index = 7
	add_child(_top)
	set_level(start_y)


## Pivo hneď na úrovni y (po smrti, keď už je varňa zaliata)
func set_level(y: float) -> void:
	level = clampf(y, top_y, bottom_y)
	var depth: float = bottom_y - level
	_wz.rects[0] = Rect2(0, level - global_position.y, width, depth)
	_deep.position = Vector2(0, level - global_position.y + 6)
	_deep.region_rect = Rect2(0, 0, width, maxf(0.0, depth - 6))
	_deep.visible = depth > 6.0
	_top.position = Vector2(0, level - global_position.y - 4)
	_top.visible = depth > 1.0
	for b in get_tree().get_nodes_in_group(&"floaters"):
		var n := b as Node2D
		if n and n.global_position.x > global_position.x and n.global_position.x < global_position.x + width:
			b.set_base(minf(level - 4.0, b.get_meta(&"rest_y", bottom_y - 10.0)), level - 4.0 < b.get_meta(&"rest_y", bottom_y - 10.0))


## Spustí stúpanie (už stúpajúce pivo sa nezrýchli)
func rise() -> void:
	if _rising or level <= top_y:
		return
	_rising = true
	_gurgle = Sfx.loop(&"wave_crash", self, Vector2(width / 2.0, bottom_y - global_position.y), -14.0, &"SFX") if ResourceLoader.exists("res://audio/sfx/wave_crash.wav") else null
	var tw := create_tween()
	tw.tween_method(set_level, level, top_y, rise_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_rising = false
		if is_instance_valid(_gurgle):
			_gurgle.queue_free())


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group(&"player")
	if p == null or not bool(p.get(&"submerged")) or _wz.find((p as Node2D).global_position + Vector2(0, -20)) < 0:
		_under = 0.0
		return
	_under += delta
	if _under > DROWN_TIME:
		_hurt -= delta
		if _hurt <= 0.0:
			_hurt = DROWN_EVERY
			p.take_damage(1, (p as Node2D).global_position + Vector2(0, -40))
