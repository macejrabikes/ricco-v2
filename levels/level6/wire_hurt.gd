extends Area2D
## Ostnatý drôt na streche vozňa (kapitola VI – rail.tscn): Ricco v ňom stráca pizzu a zapotáca sa späť.
## Tvar (CollisionShape2D) je dieťa. Godot docs: classes/class_area2d

@export var push: float = 140.0   ## px/s – odhodí Ricca späť (doľava)

var _p: CharacterBody2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(func(b: Node): if b.is_in_group(&"player"): _p = b as CharacterBody2D)
	body_exited.connect(func(b: Node): if b == _p: _p = null)


func _physics_process(_delta: float) -> void:
	if _p == null or int(_p.get(&"state")) == 3:
		return
	if float(_p.get(&"invulnerable_timer")) <= 0.0:
		_p.take_damage(1, _p.global_position + Vector2(20, 0))
		_p.velocity = Vector2(-push, -120.0)
		Sfx.play(&"chain_rattle", _p.global_position, -8.0, 0.1)
