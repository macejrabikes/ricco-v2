extends StaticBody2D
## Zaseknutá čelná stena vozňa (kapitola VI – rail.tscn): guľky od nej odskočia, rozbije ju až dynamit
## (Explosion → skupina ship_cover → shatter). Potom sa dá prejsť cez vozeň ďalej. Uzol „Sprite“ je dieťa.
## Godot docs: classes/class_staticbody2d

signal broken

const SPLINTERS := preload("res://characters/lou/splinters.png")
const DROP := preload("res://weapons/pistol/magazine_drop.tscn")

var _dead: bool = false


func _ready() -> void:
	add_to_group(&"ship_cover")


func take_hit_at(_damage: float, dir: Vector2, pos: Vector2) -> void:
	if _dead:
		return
	Sfx.play(&"ricochet_1", pos, -8.0, 0.15)
	Burst.spawn(get_parent(), pos, -dir, Color(1.0, 0.85, 0.5), 4, 90.0, Vector2(0, 300), 0.25)


func hat_hit(_damage: float, _dir: Vector2) -> void:
	Sfx.play(&"knock", global_position, -6.0, 0.1)


func shatter(dir: Vector2 = Vector2.ZERO) -> void:
	if _dead:
		return
	_dead = true
	var scene := get_tree().current_scene
	var c: Vector2 = global_position
	Sfx.play(&"crate_break", c, 0.0, 0.05)
	Sfx.play(&"metal_crash", c, -4.0, 0.05)
	for i in 10:
		var d := DROP.instantiate()
		var at := AtlasTexture.new()
		at.atlas = SPLINTERS
		at.region = Rect2((i % 4) * 8, 0, 8, 8)
		d.texture = at
		d.silent = true
		d.life = randf_range(2.0, 3.5)
		scene.add_child(d)
		d.global_position = c + Vector2(randf_range(-4.0, 4.0), randf_range(-30.0, 30.0))
		d.velocity = Vector2(signf(dir.x if dir.x != 0.0 else 1.0) * randf_range(60.0, 180.0), randf_range(-260.0, -80.0))
		d.spin = randf_range(-16.0, 16.0)
	broken.emit()
	queue_free()
