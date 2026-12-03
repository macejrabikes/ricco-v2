extends StaticBody2D
## Cisterna s petrolejom (kapitola VI – rail.tscn). Telo na vrstve 4 (trafí ho len Riccova guľka), trochu väčšie
## ako cisterna. Prvá guľka ju prederaví – petrolej tečie na rám vozňa (mláka). Ďalšia guľka, svetlica alebo výbuch
## mláku zapáli: oheň po celej dĺžke vozňa ~7 s – mafiánov na cisterne a pri nej zabije, Ricca páli (pizza).
## Skupiny: flammable (svetlica – ignite()), ship_barrel (dynamit – ignite(delay)). Poloha = ľavý dolný roh vozňa.
## Godot docs: classes/class_staticbody2d, classes/class_cpuparticles2d

signal leaking
signal burning

const GLOW := preload("res://levels/level1/art/glow.png")
const BURN_TIME := 7.0

@export var width: float = 330.0
@export var top: float = -85.0        ## vrch cisterny (lokálne y)

var flame_reach: float = 160.0        ## svetlica ju zapáli aj pri okraji (flare_projectile.gd _reach)
var _leak: bool = false
var _fire: bool = false
var _burn: float = 0.0
var _hole: Vector2
var _stream: Line2D
var _puddle: Polygon2D
var _flames: CPUParticles2D
var _glow: Sprite2D
var _hurt_t: float = 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group(&"flammable")
	add_to_group(&"ship_barrel")
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width - 16.0, -top - 22.0)
	cs.shape = r
	cs.position = Vector2(width / 2.0, (top - 2.0 + (-24.0)) / 2.0)
	add_child(cs)
	set_process(false)


func take_hit_at(_damage: float, _dir: Vector2, pos: Vector2) -> void:
	_hit(pos)


func take_hit(_damage: float, _dir: Vector2) -> void:
	_hit(global_position + Vector2(width / 2.0, top / 2.0))


func hat_hit(_damage: float, _dir: Vector2) -> void:
	Sfx.play(&"knock", global_position + Vector2(width / 2.0, top / 2.0), -6.0, 0.1)


func _hit(pos: Vector2) -> void:
	if _fire:
		return
	if _leak:
		ignite()
		return
	_leak = true
	leaking.emit()
	_hole = to_local(pos)
	Sfx.play(&"ricochet_2", pos, -4.0, 0.1)
	Sfx.play(&"splash", pos, -14.0, 0.1)
	_stream = Line2D.new()
	_stream.width = 2.0
	_stream.default_color = Color(0.55, 0.5, 0.32, 0.9)
	_stream.points = PackedVector2Array([_hole, Vector2(_hole.x + 3.0, -28.0)])
	_stream.z_index = 2
	add_child(_stream)
	_puddle = Polygon2D.new()
	_puddle.color = Color(0.32, 0.28, 0.2, 0.85)
	_puddle.z_index = 2
	_puddle.polygon = PackedVector2Array([Vector2(_hole.x - 4, -27), Vector2(_hole.x + 4, -27), Vector2(_hole.x + 4, -24), Vector2(_hole.x - 4, -24)])
	add_child(_puddle)
	var tw := create_tween()
	tw.tween_method(func(w: float):
		_puddle.polygon = PackedVector2Array([Vector2(maxf(4.0, _hole.x - w), -27), Vector2(minf(width - 4.0, _hole.x + w), -27),
				Vector2(minf(width - 4.0, _hole.x + w), -24), Vector2(maxf(4.0, _hole.x - w), -24)]), 4.0, width, 3.0)


## Zapáli mláku (alebo rovno cisternu – dynamit, svetlica)
func ignite(_delay: float = 0.0) -> void:
	if _fire:
		return
	_fire = true
	burning.emit()
	var c: Vector2 = global_position + Vector2(width / 2.0, -40.0)
	Sfx.play(&"explosion", c, -2.0)
	_flames = CPUParticles2D.new()
	_flames.amount = 90
	_flames.lifetime = 0.7
	_flames.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_flames.emission_rect_extents = Vector2(width / 2.0 - 6.0, 3.0)
	_flames.position = Vector2(width / 2.0, -26.0)
	_flames.direction = Vector2(0, -1)
	_flames.spread = 15.0
	_flames.gravity = Vector2(-60, -120)   # vietor od jazdy fúka plamene dozadu
	_flames.initial_velocity_min = 30.0
	_flames.initial_velocity_max = 90.0
	_flames.scale_amount_min = 2.0
	_flames.scale_amount_max = 4.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.9, 0.5, 1))
	ramp.set_color(1, Color(0.8, 0.2, 0.05, 0))
	_flames.color_ramp = ramp
	_flames.z_index = 5
	add_child(_flames)
	_glow = Sprite2D.new()
	_glow.texture = GLOW
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.modulate = Color(1.0, 0.55, 0.2, 0.8)
	_glow.scale = Vector2(width / 40.0, 2.0)
	_glow.position = Vector2(width / 2.0, -50.0)
	_glow.z_index = 4
	add_child(_glow)
	if _stream:
		_stream.visible = false
	Gangster.noise(c, 420.0)
	_burn = BURN_TIME
	set_process(true)


func _process(delta: float) -> void:
	_burn -= delta
	_glow.modulate.a = 0.8 * clampf(_burn / 1.5, 0.0, 1.0) * randf_range(0.85, 1.1)
	_flames.emitting = _burn > 0.7
	var a: float = global_position.x
	for g in get_tree().get_nodes_in_group(&"enemies"):
		var gn := g as Gangster
		if gn and gn.state != Gangster.State.DEAD and gn.global_position.x > a - 10.0 and gn.global_position.x < a + width + 10.0 \
				and gn.global_position.y > global_position.y + top - 20.0:
			gn.take_hit(10.0, Vector2(-0.3, -1.0).normalized())
	_hurt_t -= delta
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p and _hurt_t <= 0.0 and _burn > 0.7 and p.global_position.x > a and p.global_position.x < a + width \
			and p.global_position.y > global_position.y + top - 20.0:
		_hurt_t = 0.8
		p.take_damage(1, p.global_position + Vector2(0, 10))
	if _burn <= 0.0:
		if _puddle:
			_puddle.color = Color(0.1, 0.08, 0.08, 0.7)
		_glow.visible = false
		set_process(false)
