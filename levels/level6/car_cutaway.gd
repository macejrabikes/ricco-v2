extends Area2D
## Vnútro vozňa (kapitola VI): keď je Ricco dnu, bočná stena (target – obrázok vozňa) priesvitne zmizne a vidno
## vnútro so všetkým, čo v ňom je. Tvar (CollisionShape2D) je dieťa. Godot docs: classes/class_area2d, classes/class_tween

@export var target: NodePath
@export var inside_alpha: float = 0.12

var _tw: Tween


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(func(b: Node): if b.is_in_group(&"player"): _fade(inside_alpha))
	body_exited.connect(func(b: Node): if b.is_in_group(&"player"): _fade(1.0))


func _fade(a: float) -> void:
	var t := get_node_or_null(target) as CanvasItem
	if t == null:
		return
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(t, "modulate:a", a, 0.25)
