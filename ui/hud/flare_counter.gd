class_name FlareCounter
extends Control
## Počítadlo svetlíc (kapitola V) nad lístkom s nábojmi vpravo dole: svetlica, „x3“ a kláves (G).
## Ukáže sa, až keď Ricco svetlicu má (ricco.gd – flares >= 0). Pri výstrele sa číslo zatrasie,
## bez svetlíc zošedne. Godot docs: tutorials/2d/custom_drawing_in_2d

const ICON := preload("res://weapons/flare/flare_gun.png")
const FONT := preload("res://ui/fonts/tiny5.ttf")
const CREAM := Color8(245, 235, 209)
const FLARE_RED := Color8(240, 110, 70)
const BG := Color(0.07, 0.06, 0.08, 0.82)
const SIZE := Vector2(62, 16)
const BOTTOM := 80.0   ## px od spodku obrazovky (nad lístkom s nábojmi a slotmi)

var _count: int = -1
var _kick: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := get_tree().get_first_node_in_group(&"player")
	if p and p.has_signal(&"flares_changed"):
		p.flares_changed.connect(_on_changed)
		_count = int(p.get(&"flares"))
	visible = _count >= 0


func _on_changed(n: int) -> void:
	if n < _count:
		_kick = 1.0
	_count = n
	visible = n >= 0
	queue_redraw()


func _process(delta: float) -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = Vector2(vp.x - SIZE.x - 120.0, vp.y - BOTTOM)
	if _kick > 0.0:
		_kick = maxf(_kick - delta * 4.0, 0.0)
		queue_redraw()


func _draw() -> void:
	if _count < 0:
		return
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _kick * 2.0
	draw_rect(Rect2(off, SIZE), BG)
	var col: Color = CREAM if _count > 0 else Color(CREAM, 0.4)
	draw_texture(ICON, off + Vector2(4, 2), Color(1, 1, 1, 1.0 if _count > 0 else 0.45))
	draw_string(FONT, off + Vector2(27, 11), "x%d" % _count, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, FLARE_RED.lerp(CREAM, 0.3) if _count > 0 else col)
	var key: String = KeyBindings.short(&"flare")
	draw_string(FONT, off + Vector2(44, 11), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(CREAM, 0.6))
