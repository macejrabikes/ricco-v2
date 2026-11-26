extends StaticBody2D
## Sud s petrolejom v sklade pivovaru (kapitola V – river.tscn): guľka ho prerazí a vzbĺkne – zapáli všetko horľavé
## (skupina „flammable“, napr. vrecia sladu – malt_stack.gd) do FIRE_RADIUS a zraní mafiánov tesne pri ňom.
## Keď Riccovi dôjdu svetlice, sklad sa dá podpáliť aj takto. Vrstva 4 ako nepriatelia (Riccova guľka áno, mafiánske nie).
## Poloha uzla = stred spodku sudu. Godot docs: classes/class_staticbody2d

const DRUM := preload("res://levels/level5/art/river/drum.png")
const BURST := preload("res://levels/level5/art/river/drum_burst.png")
const FIRE_RADIUS := 170.0

var _sprite: Sprite2D
var _done: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	_sprite = Sprite2D.new()
	_sprite.texture = DRUM
	_sprite.centered = false
	_sprite.position = Vector2(-13, -36)
	_sprite.z_index = -1
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 34)
	cs.shape = r
	cs.position = Vector2(0, -17)
	add_child(cs)


func hat_hit(_damage: float, _dir: Vector2) -> void:
	Sfx.play(&"knock", global_position + Vector2(0, -18), -6.0, 0.1)


func take_hit(_damage: float, _dir: Vector2) -> void:
	if _done:
		return
	_done = true
	_sprite.texture = BURST
	var c: Vector2 = global_position + Vector2(0, -18)
	Sfx.play(&"explosion", c, -4.0)
	Burst.spawn(get_parent(), c, Vector2.UP, Color(1.0, 0.6, 0.2), 22, 200.0, Vector2(0, 300), 0.7)
	for n in get_tree().get_nodes_in_group(&"flammable"):
		if n is Node2D and n.has_method(&"ignite") and (n as Node2D).global_position.distance_to(global_position) < FIRE_RADIUS:
			n.ignite()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is Node2D and (e as Node2D).global_position.distance_to(global_position) < 70.0 and e.has_method(&"take_hit"):
			e.take_hit(4.0, Vector2(signf((e as Node2D).global_position.x - global_position.x) + 0.01, -0.5))
	Gangster.noise(c, 420.0)
	collision_layer = 0
