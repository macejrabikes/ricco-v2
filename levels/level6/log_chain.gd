extends StaticBody2D
## Reťaz na vozni s guľatinou (log_drop.gd): guľka ju pretrhne. Vrstva krytu – postavy cez ňu prejdú.

func take_hit_at(_damage: float, _dir: Vector2, _pos: Vector2) -> void:
	var d := get_parent()
	if d and d.has_method(&"take_chain_hit"):
		d.take_chain_hit()


func take_hit(_damage: float, _dir: Vector2) -> void:
	take_hit_at(_damage, _dir, global_position)
