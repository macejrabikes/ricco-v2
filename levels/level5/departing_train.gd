extends Node2D
## Odchádzajúci vlak na stanici LaSalle St (kapitola V – loop.gd, finále). Deti sú vozne (AnimatableBody2D so
## strechou a plošinou – jednosmerné kolízie), posledný je Manciniho súkromný vozeň THE MONARCH s vyhliadkovou plošinou.
## start() → vlak sa rozbehne (ACCEL až po max_speed – o trochu pomalšie ako Ricco, treba ho dobehnúť po nástupišti).
## Ricco naskočí na plošinu (oblasť Board v poslednom vozni) → signál boarded. Keď zadok vlaku prejde koniec nástupišťa
## (miss_x) bez Ricca → signál missed. Godot docs: classes/class_animatablebody2d

signal boarded
signal missed

@export var max_speed: float = 112.0     ## px/s (Ricco beží 140)
@export var accel: float = 18.0          ## px/s²
@export var miss_x: float = 10500.0      ## px – zadok vlaku za touto čiarou = ušiel
@export var board_path: NodePath         ## Area2D na vyhliadkovej plošine
@export var rear_path: NodePath          ## posledný vozeň (jeho x = zadok vlaku)

var speed: float = 0.0
var running: bool = false
var _done: bool = false
var _rumble: Node


func _ready() -> void:
	var b := get_node_or_null(board_path) as Area2D
	if b:
		b.body_entered.connect(func(body: Node):
			if running and not _done and body.is_in_group(&"player"):
				_done = true
				boarded.emit())


func start() -> void:
	if running:
		return
	running = true
	Sfx.play(&"train_horn", global_position + Vector2(900, -60), -2.0)
	Sfx.play(&"steam_hiss", global_position + Vector2(700, -20), -4.0)
	_rumble = Sfx.loop(&"rail_clank", self, Vector2.INF, -14.0)


func stop() -> void:
	running = false
	speed = 0.0
	if is_instance_valid(_rumble):
		_rumble.queue_free()


func _physics_process(delta: float) -> void:
	if not running:
		return
	speed = minf(max_speed, speed + accel * delta)
	for c in get_children():
		if c is Node2D:
			(c as Node2D).position.x += speed * delta
	if not _done and _rear().x > miss_x:
		_done = true
		missed.emit()


func _rear() -> Vector2:
	var r := get_node_or_null(rear_path) as Node2D
	return r.global_position if r else global_position
