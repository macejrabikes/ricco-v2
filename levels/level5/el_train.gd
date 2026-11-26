extends Node2D
## Vlak nadzemky v Chicagu (kapitola V – streets.tscn): na koľajach za nástupišťom Lake St každú chvíľu prehrmí
## súprava (vozne el_car.png za sebou). Je v pozadí – Ricca nezrazí, ale zahrmí a jemne zatrasie kamerou.
## Pred príchodom cinká zvonček na stanici. Poloha uzla = koľaj (spodok kolies) na ľavom konci trate.
## Godot docs: classes/class_sprite2d, classes/class_tween

const CAR := preload("res://levels/level5/art/city/el_car.png")

@export var length: float = 2200.0         ## px – dĺžka trate (vlak ide od x 0 do x length a ďalej za okraj)
@export var cars: int = 4
@export var speed: float = 620.0           ## px/s
@export var period: Vector2 = Vector2(16.0, 22.0)   ## s – medzi vlakmi
@export var first_delay: float = 5.0
@export var direction: float = 1.0         ## +1 = zľava doprava
@export var bell_at: float = 1400.0        ## x (lokálne), kde je stanica – tam cinká zvonček

var _train: Node2D
var _t: float = 0.0
var _running: bool = false
var _belled: bool = false
var _rumble: Node


func _ready() -> void:
	_train = Node2D.new()
	_train.visible = false
	add_child(_train)
	for i in cars:
		var s := Sprite2D.new()
		s.texture = CAR
		s.centered = false
		s.position = Vector2(i * (CAR.get_width() + 6), -CAR.get_height())
		s.flip_h = direction < 0.0
		_train.add_child(s)
		var lit := Sprite2D.new()   # žiara okien (aditívna)
		lit.texture = preload("res://levels/level1/art/glow.png")
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		lit.material = m
		lit.modulate = Color(1.0, 0.8, 0.45, 0.35)
		lit.scale = Vector2(2.2, 0.5)
		lit.position = s.position + Vector2(CAR.get_width() / 2.0, 20)
		_train.add_child(lit)
	_t = first_delay


func _train_width() -> float:
	return cars * (CAR.get_width() + 6)


func _process(delta: float) -> void:
	if not _running:
		_t -= delta
		if _t <= 0.0:
			_start()
		return
	_train.position.x += speed * direction * delta
	var cam := get_viewport().get_camera_2d()
	var head_x: float = _train.position.x + (_train_width() if direction > 0.0 else 0.0)
	if not _belled and ((direction > 0.0 and head_x > bell_at - 900.0) or (direction < 0.0 and head_x < bell_at + 900.0)):
		_belled = true
		Sfx.play(&"train_bell", to_global(Vector2(bell_at, -40)), -8.0)
	if is_instance_valid(_rumble):
		(_rumble as Node2D).position = _train.position + Vector2(_train_width() / 2.0, -30)
	if cam:
		var d: float = absf(cam.get_screen_center_position().x - to_global(_train.position + Vector2(_train_width() / 2.0, 0)).x)
		var p := get_tree().get_first_node_in_group(&"player")
		if d < 420.0 and p and p.get(&"shake_timer") != null:
			p.shake_timer = maxf(p.shake_timer, 0.04)
	var gone: bool = (direction > 0.0 and _train.position.x > length + 200.0) or (direction < 0.0 and _train.position.x + _train_width() < -200.0)
	if gone:
		_running = false
		_train.visible = false
		_t = randf_range(period.x, period.y)
		if is_instance_valid(_rumble):
			_rumble.queue_free()


func _start() -> void:
	_running = true
	_belled = false
	_train.visible = true
	_train.position.x = -_train_width() - 200.0 if direction > 0.0 else length + 200.0
	_rumble = Sfx.loop(&"rail_clank", self, _train.position, -2.0, &"SFX")
	Sfx.play(&"train_horn", to_global(_train.position), -10.0)
