class_name LogDrop
extends Node2D
## Vozeň s guľatinou na vedľajšej koľaji (kapitola VI – naháňačka na drezine). Kmene drží reťaz (dieťa „Chain“ –
## StaticBody2D na vrstve krytu, takže ju trafí guľka, ale postavy cez ňu prejdú). Prestrelená reťaz → kmene
## (dieťa „Logs“) sa zvalia na hlavnú koľaj pred vozňom: od tej chvíle je tam prekážka (skupina „track_block“,
## block_x = jej ľavý okraj) – Deaconova drezina, ktorá do nej narazí, sa prevráti (handcar.gd).
## Kto stojí pod padajúcimi kmeňmi, toho zrazí. Godot docs: classes/class_tween

signal dropped

@export var drop_to: Vector2 = Vector2(0, 0)   ## kam (lokálne) dopadnú kmene – ľavý horný roh obrázka kopy
@export var pile_width: float = 200.0

var blocking: bool = false
var block_x: float = 0.0
var _done: bool = false


func _ready() -> void:
	add_to_group(&"track_block")


func take_chain_hit() -> void:
	if _done:
		return
	_done = true
	Sfx.play(&"chain_rattle", global_position, 0.0)
	Sfx.play(&"beam_clang", global_position, -2.0)
	var ch := get_node_or_null(^"Chain") as Node2D
	if ch:
		ch.queue_free()
	var loaded := get_node_or_null(^"Loaded") as Sprite2D
	var empty := get_node_or_null(^"Empty") as Sprite2D
	var logs := get_node_or_null(^"Logs") as Node2D
	if loaded:
		loaded.visible = false
	if empty:
		empty.visible = true
	if logs:
		logs.visible = true
		var from: Vector2 = logs.position
		logs.position = from
		var tw := create_tween()
		tw.tween_property(logs, "position", drop_to, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(logs, "rotation", 0.0, 0.45)
		await tw.finished
	Sfx.play(&"body_thud", global_position + drop_to, 2.0)
	Sfx.play(&"knock_wood", global_position + drop_to, 0.0)
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p:
		p.set(&"shake_timer", 0.35)
		p.set(&"shake_strength", 5.0)
	blocking = true
	block_x = global_position.x + drop_to.x
	# kto je pod kopou, toho zrazí
	var x0: float = block_x
	var x1: float = block_x + pile_width
	for g in get_tree().get_nodes_in_group(&"enemies"):
		var gn := g as Gangster
		if gn and gn.state != Gangster.State.DEAD and gn.global_position.x > x0 and gn.global_position.x < x1 \
				and absf(gn.global_position.y - (global_position.y + drop_to.y + 56.0)) < 60.0:
			gn.take_hit(99.0, Vector2(0.3, -1.0).normalized())
	var solid := get_node_or_null(^"PileBody") as CollisionObject2D
	if solid:
		solid.collision_layer = 1
	dropped.emit()
