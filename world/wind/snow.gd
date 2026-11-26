class_name Snow
extends CPUParticles2D
## Sneh nad Chicagom – vločky padajú po celej obrazovke a sleduje kameru (ako world/fx/rain.gd).
## Vo vetre (world/wind/wind_zone.gd) letia šikmo až vodorovne a pri nápore preletí ulicou aj pár novín
## (world/wind/newspaper.gd) – hráč vidí, že ide náraz, skôr než ho to strhne.
## heavy = hustá fujavica (most, rieka), inak riedke vločky (ulica). Godot docs: classes/class_cpuparticles2d

const FLAKE := preload("res://world/wind/art/snowflake.png")
const PAPER := preload("res://world/wind/newspaper.gd")

@export var heavy: bool = false
@export var papers: bool = true    ## pri nápore letia noviny (v tuneli / vnútri vypnúť)

var _wind: float = 0.0
var _paper_t: float = 1.0


func _ready() -> void:
	texture = FLAKE
	amount = 260 if heavy else 150
	lifetime = 3.2
	preprocess = 3.0
	local_coords = false
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(560, 4)
	direction = Vector2(0.1, 1.0)
	spread = 12.0
	gravity = Vector2(0, 6)
	initial_velocity_min = 38.0
	initial_velocity_max = 70.0
	scale_amount_min = 0.5
	scale_amount_max = 1.0
	color = Color(0.92, 0.95, 1.0, 0.85)
	z_index = 20


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c: Vector2 = cam.get_screen_center_position()
	var target: float = WindZone.level_at(c)
	_wind = move_toward(_wind, target, delta * 1.5)
	# vietor ťahá vločky do strany (gravitácia častíc pôsobí aj na tie, čo už letia)
	gravity = Vector2(_wind * 520.0, 8.0)
	# zdroj sa posúva proti vetru, aby bola zaplnená celá obrazovka
	global_position = c + Vector2(-_wind * 360.0 - 20.0, -210.0)
	emission_rect_extents = Vector2(560 + absf(_wind) * 300.0, 4)
	if papers and absf(_wind) > 0.55:
		_paper_t -= delta
		if _paper_t <= 0.0:
			_paper_t = randf_range(0.5, 1.3)
			var p := Node2D.new()
			p.set_script(PAPER)
			p.set(&"dir", signf(_wind))
			get_parent().add_child(p)
			p.global_position = c + Vector2(-signf(_wind) * 340.0, randf_range(-150.0, 120.0))
