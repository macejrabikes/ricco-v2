extends Node2D
## Noviny unášané nárazom vetra (world/wind/snow.gd ich vypúšťa pri nápore) – prevaľujú sa cez obrazovku a zmiznú.

const TEX := preload("res://world/wind/art/newspaper.png")

var dir: float = 1.0
var _v: Vector2
var _spin: float
var _t: float = 0.0


func _ready() -> void:
	var s := Sprite2D.new()
	s.texture = TEX
	s.hframes = 3
	s.frame = randi() % 3
	add_child(s)
	z_index = 19
	_v = Vector2(dir * randf_range(300.0, 420.0), randf_range(-40.0, 30.0))
	_spin = randf_range(6.0, 12.0) * dir


func _process(delta: float) -> void:
	_t += delta
	position += (_v + Vector2(0, sin(_t * 7.0) * 60.0)) * delta
	rotation += _spin * delta
	(get_child(0) as Sprite2D).frame = int(_t * 10.0) % 3
	if _t > 2.6:
		queue_free()
