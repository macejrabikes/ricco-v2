class_name Sweeper
extends Node2D
## Vec pri trati, ktorú vlak míňa (kapitola VI – rail.gd): cestný most, ústie tunela. Vozne stoja, takže ide ona –
## doľava rýchlosťou vlaku (train_speed scény). Vytvára ju rail.gd kúsok pred Riccom; keď prejde za koniec vlaku
## (end_x), zmizne.
## Nízky most (low = true): spodok mostovky je bottom (30 px nad strechou vozňa). Kto pod ním stojí na streche
## (nie je prikrčený – šmyk po bruchu), toho zhodí: Ricco → signál hit_player (rail.gd: pád z vlaku = checkpoint),
## mafián na streche → spadne (take_hit). Godot docs: classes/class_node2d

signal hit_player
signal knocked(enemy: Node2D)

@export var span: Vector2 = Vector2(0, 200)   ## lokálne x od – do nízkej časti (mostovky)
@export var bottom: float = -130.0             ## spodok mostovky (globálne y)
@export var low: bool = true
@export var end_x: float = 4300.0              ## px – za touto čiarou (koniec vlaku) zmizne

var source: Node                               ## scéna (train_speed)
var _player_done: bool = false


func _physics_process(delta: float) -> void:
	var v: float = float(source.get(&"train_speed")) if source else 360.0
	position.x -= v * delta
	if low:
		_sweep()
	if global_position.x + span.y < end_x:
		queue_free()


func x0() -> float:
	return global_position.x + span.x


func x1() -> float:
	return global_position.x + span.y


func _sweep() -> void:
	var a: float = x0()
	var b: float = x1()
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p and not _player_done and int(p.get(&"state")) != 3:
		var px: float = p.global_position.x
		if px + 9.0 > a and px - 9.0 < b:
			var low_pose: bool = int(p.get(&"state")) == 4 or bool(p.get(&"ducked"))   # šmyk / plazenie, alebo prikrčený za krytom
			var h: float = 22.0 if low_pose else 38.0
			if p.global_position.y - h < bottom and p.global_position.y > bottom - 80.0:
				_player_done = true
				hit_player.emit()
	for g in get_tree().get_nodes_in_group(&"enemies"):
		var gn := g as Gangster
		if gn == null or gn.state == Gangster.State.DEAD:
			continue
		var gx: float = gn.global_position.x
		if gx + 8.0 > a and gx - 8.0 < b and gn.global_position.y < bottom + 50.0 and gn.global_position.y > bottom - 80.0:
			gn.take_hit(99.0, Vector2(-1.0, -0.6).normalized())
			knocked.emit(gn)
