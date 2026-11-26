extends Node2D
## Vrecia sladu v sklade pivovaru (kapitola V – river.tscn) – horľavé (skupina „flammable“): zapáli ich svetlica
## (weapons/flare/flare_projectile.gd → ignite()) alebo susedná horiaca kopa. Horia burn_time sekúnd (plamene, žiara,
## dym, praskanie); kto stojí v ohni, popáli sa, mafiáni bežia preč (alebo padnú). Potom ostane zhorená kopa
## a príde signál burned – river.gd zráta zničené zásoby. Poloha uzla = stred spodku kopy (obrázok malt.png 100 × 64 je nad ním).
## Godot docs: classes/class_cpuparticles2d, classes/class_area2d

signal burned

const MALT := preload("res://levels/level5/art/river/malt.png")
const BURNT := preload("res://levels/level5/art/river/malt_burnt.png")
const FLAMES := preload("res://levels/level5/art/river/flames.png")
const ORG := Vector2(-50, -64)   ## ľavý horný roh obrázka voči uzlu
const SPREAD := 150.0   ## px – oheň preskočí na kopu do tejto vzdialenosti

@export var burnt: bool = false
@export var burn_time: float = 9.0
var flame_reach: float = 56.0   ## svetlica zapáli aj pri okraji kopy

var burning: bool = false
var _sprite: Sprite2D
var _flames: Sprite2D
var _glow: Sprite2D
var _area: Area2D
var _t: float = 0.0
var _anim: float = 0.0
var _hurt: float = 0.0
var _loop: Node
var _spread_done: bool = false


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = BURNT if burnt else MALT
	_sprite.centered = false
	_sprite.z_index = -2
	_sprite.position = ORG
	add_child(_sprite)
	if not burnt:
		add_to_group(&"flammable")


func ignite() -> void:
	if burning or burnt:
		return
	burning = true
	remove_from_group(&"flammable")
	_t = burn_time
	_flames = Sprite2D.new()
	_flames.texture = FLAMES
	_flames.hframes = 4
	_flames.centered = false
	_flames.position = ORG + Vector2(-10, -40)
	_flames.scale = Vector2(2.0, 1.4)
	_flames.z_index = 3
	add_child(_flames)
	_glow = Sprite2D.new()
	_glow.texture = preload("res://levels/level1/art/glow.png")
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.modulate = Color(1.0, 0.55, 0.2, 0.8)
	_glow.position = ORG + Vector2(50, 20)
	_glow.scale = Vector2(3.0, 2.2)
	_glow.z_index = 4
	add_child(_glow)
	_area = Area2D.new()   # oheň páli
	_area.collision_layer = 0
	_area.collision_mask = 2 | 4
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(110, 90)
	cs.shape = r
	cs.position = ORG + Vector2(50, 20)
	_area.add_child(cs)
	add_child(_area)
	var light := LightZone.new()   # oheň svieti – kto stojí pri ňom, toho vidno
	var lcs := CollisionShape2D.new()
	var lr := RectangleShape2D.new()
	lr.size = Vector2(220, 120)
	lcs.shape = lr
	light.add_child(lcs)
	light.position = ORG + Vector2(50, 10)
	add_child(light)
	_loop = Sfx.loop(&"fire_loop", self, Vector2(0, -30), -6.0, &"SFX")
	Sfx.play(&"fuse", global_position + Vector2(0, -30), -2.0)
	Gangster.noise(global_position + Vector2(0, -30), 320.0)


func _process(delta: float) -> void:
	if not burning:
		return
	_t -= delta
	_anim += delta
	if _anim > 0.09:
		_anim = 0.0
		_flames.frame = (_flames.frame + 1 + randi() % 2) % 4
	if randf() < delta * 6.0:
		Burst.spawn(get_parent(), global_position + Vector2(randf_range(-40, 40), -74), Vector2.UP, Color(0.3, 0.28, 0.26, 0.6), 2, 30.0, Vector2(0, -70), 1.6)
	if not _spread_done and _t < burn_time - 2.5:
		_spread_done = true
		for n in get_tree().get_nodes_in_group(&"flammable"):
			if n is Node2D and n.has_method(&"ignite") and (n as Node2D).global_position.distance_to(global_position) < SPREAD:
				n.ignite()
	_hurt -= delta
	if _hurt <= 0.0:
		_hurt = 0.8
		for b in _area.get_overlapping_bodies():
			if b.is_in_group(&"player") and b.has_method(&"take_damage"):
				b.take_damage(1, global_position + Vector2(0, -20))
			elif b.is_in_group(&"enemies") and b.has_method(&"take_hit"):
				b.take_hit(1.5, Vector2(signf(b.global_position.x - global_position.x) + 0.01, -0.3))
	if _t <= 0.0:
		_finish()


func _finish() -> void:
	burning = false
	burnt = true
	_sprite.texture = BURNT
	for n in [_flames, _glow, _area]:
		if is_instance_valid(n):
			n.queue_free()
	for c in get_children():
		if c is LightZone:
			c.switch_off()
			c.queue_free()
	if is_instance_valid(_loop):
		_loop.queue_free()
	burned.emit()
