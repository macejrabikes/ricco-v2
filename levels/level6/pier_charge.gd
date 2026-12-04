class_name PierCharge
extends Node2D
## Označená podpera mosta (kapitola VI – boss Deacon Ames, ozarks.gd): červený kríž na tráme. Výbuch dynamitu
## blízko (Explosion → skupina „ship_cover“ → shatter) ju rozbije – signál blown. Keď sú rozbité obe, most sa zrúti.
## Kým nie je armed, výbuch ju nerozbije (ostrý boj s Deaconom – most sa nesmie zrútiť skôr).
## Uzol je na mostovke (y = vrch mosta) nad podperou. Godot docs: classes/class_node2d

signal blown

var armed: bool = false
var done: bool = false


func _ready() -> void:
	add_to_group(&"ship_cover")


func shatter(_dir: Vector2 = Vector2.ZERO) -> void:
	if done or not armed:
		return
	done = true
	name = StringName("Blown" + String(name))   # cieľ v HUD (objectives.gd) prejde na druhú podperu
	var mark := get_node_or_null(^"Mark") as CanvasItem
	if mark:
		var tw := create_tween()
		tw.tween_property(mark, "modulate", Color(0.25, 0.2, 0.2), 0.2)
	var scene := get_tree().current_scene
	Burst.spawn(scene, global_position + Vector2(0, 40), Vector2.DOWN, Color(0.45, 0.32, 0.2), 16, 200.0, Vector2(0, 500), 1.2)
	Sfx.play(&"crate_break", global_position, 0.0)
	Sfx.play(&"plank_creak", global_position, 0.0)
	blown.emit()
