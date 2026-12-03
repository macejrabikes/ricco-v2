extends StaticBody2D
## Dobytčí vozeň (kapitola VI – rail.tscn): kravy za latkami. Telo je na vrstve 4 (ako nepriatelia) a trochu presahuje
## vozeň – trafí ho len Riccova guľka (mafiánske nie). Výstrel kravy splaší: kopú a búchajú do stien, vozeň sa trasie
## a kto stojí na jeho streche, ten spadne z vlaku – mafián (take_hit), Ricco sa len zapotáca (musí byť na streche
## iného vozňa, ak nechce prísť o pizzu). Uzol „Cows“ (Sprite2D, vframes 2) a „Body“ (obrázok vozňa) sú deti.
## Poloha uzla = ľavý dolný roh vozňa (koľaj). Godot docs: classes/class_staticbody2d

signal stampede

@export var width: float = 330.0

var _cows: Sprite2D
var _body: Node2D
var _done: bool = false
var _t: float = 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	_cows = get_node_or_null(^"Cows") as Sprite2D
	_body = get_node_or_null(^"Body") as Node2D
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width + 4.0, 82.0)
	cs.shape = r
	cs.position = Vector2(width / 2.0, -63.0)   # y −104 až −22 (4 px nad strechou)
	add_child(cs)
	set_process(false)


func hat_hit(_damage: float, _dir: Vector2) -> void:
	_scare()


func take_hit(_damage: float, _dir: Vector2) -> void:
	_scare()


func take_hit_at(_damage: float, _dir: Vector2, _pos: Vector2) -> void:
	_scare()


func _scare() -> void:
	if _done:
		return
	_done = true
	collision_layer = 0
	stampede.emit()
	Sfx.play(&"carcass_hit", global_position + Vector2(width / 2.0, -50.0), 0.0)
	Sfx.play(&"knock_wood", global_position + Vector2(width / 2.0, -50.0), 2.0)
	Gangster.noise(global_position + Vector2(width / 2.0, -50.0), 300.0)
	if _cows:
		_cows.frame = 1
	set_process(true)
	var a: float = global_position.x
	for g in get_tree().get_nodes_in_group(&"enemies"):
		var gn := g as Gangster
		if gn and gn.state != Gangster.State.DEAD and gn.global_position.x > a - 6.0 and gn.global_position.x < a + width + 6.0 \
				and gn.global_position.y < global_position.y - 20.0:
			gn.take_hit(99.0, Vector2(-0.4, -1.0).normalized())
	var p := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if p and p.global_position.x > a and p.global_position.x < a + width and p.global_position.y < global_position.y - 90.0:
		p.velocity = Vector2(randf_range(-80.0, 80.0), -180.0)   # Ricca to na streche nadhodí
		p.set(&"shake_timer", 0.6)


func _process(delta: float) -> void:
	_t += delta
	if _body:
		_body.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) if _t < 2.5 else Vector2.ZERO
	if _cows:
		_cows.frame = 1 if int(_t * 8.0) % 2 == 0 or _t > 6.0 else 0
		_cows.position.x = sin(_t * 9.0) * 3.0 if _t < 6.0 else 0.0
	if _t > 6.0:
		set_process(false)
