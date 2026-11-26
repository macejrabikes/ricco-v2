extends StaticBody2D
## Medený varný kotol v pivovare Lakeshore Ice & Malt (kapitola V – river.tscn). Vrstva 4 ako nepriatelia – trafí ho
## Riccova guľka (mafiánske guľky nie), klobúk len zazvoní. Každý zásah: iskry, syčanie, ručička manometra poskočí.
## Po health zásahoch kotol praskne: výbuch horúcej pary a piva (mafiáni do BLAST_RADIUS padnú, Ricco blízko sa popáli),
## obrázok sa vymení za roztrhnutý kotol a príde signál burst – river.gd zráta kotly a pustí stúpajúce pivo (beer_flood.gd).
## Poloha uzla = ľavý horný roh obrázka kettle.png (170 × 240). Ricco kotlom prechádza (je v rade pri stene),
## na kupolu sa dá vyskočiť (jednosmerná plošina – pridá ju build).
## Godot docs: classes/class_staticbody2d, classes/class_cpuparticles2d

signal burst

const WHOLE := preload("res://levels/level5/art/river/kettle.png")
const BROKEN := preload("res://levels/level5/art/river/kettle_broken.png")
const BLAST_RADIUS := 110.0

@export var health: int = 6
@export var broken: bool = false      ## už roztrhnutý (po smrti Ricca – Level5.brewery_wrecked)

var _sprite: Sprite2D
var _fire: Sprite2D
var _hiss: Node


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group(&"kettles")
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = BROKEN if broken else WHOLE
	_sprite.z_index = -4
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(150, 170)
	cs.shape = r
	cs.position = Vector2(85, 70 + 85)
	add_child(cs)
	if not broken:
		_fire = Sprite2D.new()   # žiara ohniska pod kotlom
		_fire.texture = preload("res://levels/level1/art/glow.png")
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_fire.material = m
		_fire.modulate = Color(1.0, 0.5, 0.2, 0.6)
		_fire.position = Vector2(85, 218)
		_fire.scale = Vector2(1.6, 0.8)
		_fire.z_index = 2
		_fire.set_script(preload("res://world/fx/flicker.gd"))
		add_child(_fire)


func hat_hit(_damage: float, _dir: Vector2) -> void:
	Sfx.play(&"beam_clang", global_position + Vector2(85, 120), -8.0, 0.1)


func take_hit(_damage: float, dir: Vector2) -> void:
	if broken:
		return
	health -= 1
	Sfx.play(&"ricochet_1" if randf() < 0.5 else &"ricochet_2", global_position + Vector2(85, 140), -6.0)
	Burst.spawn(get_parent(), global_position + Vector2(85 - dir.x * 70.0, 120 + randf_range(-30, 40)), -dir, Color(1.0, 0.75, 0.4), 6, 90.0)
	var tw := create_tween()   # kotol sa zatrasie
	tw.tween_property(_sprite, "position:x", 2.0, 0.04)
	tw.tween_property(_sprite, "position:x", -2.0, 0.06)
	tw.tween_property(_sprite, "position:x", 0.0, 0.04)
	if health <= 2 and _hiss == null:   # tlak uniká – syčí a stúpa para
		_hiss = Sfx.loop(&"steam_hiss", self, Vector2(160, 110), -10.0, &"SFX")
	if health <= 0:
		_burst()


func _burst() -> void:
	broken = true
	_sprite.texture = BROKEN
	if is_instance_valid(_hiss):
		_hiss.queue_free()
	if _fire:
		_fire.queue_free()
	var c: Vector2 = global_position + Vector2(85, 130)
	Sfx.play(&"explosion", c, 0.0)
	Sfx.play(&"steam_hiss", c, 0.0)
	Burst.spawn(get_parent(), c, Vector2.UP, Color(0.95, 0.65, 0.2), 28, 260.0, Vector2(0, 420), 0.9)
	Burst.spawn(get_parent(), c + Vector2(0, -40), Vector2.UP, Color(0.92, 0.92, 0.95, 0.6), 18, 90.0, Vector2(0, -80), 1.6)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is Node2D and (e as Node2D).global_position.distance_to(c + Vector2(0, 90)) < BLAST_RADIUS and e.has_method(&"take_hit"):
			e.take_hit(99.0, Vector2(signf((e as Node2D).global_position.x - c.x) + 0.01, -0.5))
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p and p.global_position.distance_to(c + Vector2(0, 90)) < BLAST_RADIUS * 0.7 and p.has_method(&"take_damage"):
		p.take_damage(1, c)
	if p and p.get(&"shake_timer") != null:
		p.shake_timer = 0.35
	Gangster.noise(c, 600.0)
	burst.emit()
