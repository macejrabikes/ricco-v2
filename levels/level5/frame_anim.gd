extends Sprite2D
## Obrázok so snímkami vedľa seba (hframes), ktoré sa točia dookola – oheň v sude, blikajúca žiarovka…
## Godot docs: classes/class_sprite2d

@export var fps: float = 8.0
@export var random_order: bool = false   ## oheň nech nepulzuje pravidelne

var _t: float = 0.0


func _ready() -> void:
	_t = randf() / fps
	frame = randi() % maxi(1, hframes)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0 / fps
	if random_order and hframes > 2:
		var f: int = randi() % (hframes - 1)
		frame = f if f < frame else f + 1
	else:
		frame = (frame + 1) % hframes
