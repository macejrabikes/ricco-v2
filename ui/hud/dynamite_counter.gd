class_name DynamiteCounter
extends Control
## Počítadlo dynamitu (kapitola VI) vľavo od počítadla svetlíc (ui/hud/flare_counter.gd): palice, „x3“ a kláves (T).
## Ukáže sa, až keď Ricco dynamit má (ricco.gd – dynamite >= 0). Pri hode sa číslo zatrasie, bez dynamitu zošedne.
## Godot docs: tutorials/2d/custom_drawing_in_2d

const ICON := preload("res://weapons/dynamite/dynamite_hud.png")
const FONT := preload("res://ui/fonts/tiny5.ttf")
const CREAM := Color8(245, 235, 209)
const FLARE_RED := Color8(226, 80, 60)
const BG := Color(0.07, 0.06, 0.08, 0.82)
const SIZE := Vector2(62, 16)
const BOTTOM := 80.0   ## px od spodku obrazovky (nad lístkom s nábojmi a slotmi)

var _count: int = -1
var _kick: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := get_tree().get_first_node_in_group(&"player")
	if p and p.has_signal(&"dynamite_changed"):
		p.dynamite_changed.connect(_on_changed)
		_count = int(p.get(&"dynamite"))
	visible = _count >= 0


func _on_changed(n: int) -> void:
	if n < _count:
		_kick = 1.0
	_count = n
	visible = n >= 0
	queue_redraw()


func _process(delta: float) -> void:
	var vp: Vector2 = get_viewport_rect().size
	position = Vector2(vp.x - SIZE.x * 2.0 - 124.0, vp.y - BOTTOM)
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
	var key: String = KeyBindings.short(&"dynamite")
	draw_string(FONT, off + Vector2(44, 11), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(CREAM, 0.6))
