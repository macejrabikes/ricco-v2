class_name FlareShot
extends Node2D
## Svetlica (kapitola V – špeciálna zbraň Chicaga). Ricco ju vystrelí ako náboj (WeaponData.projectile – ricco.gd _shoot),
## ale letí v oblúku (gravitácia) a vietor ju stáča (world/wind/wind_zone.gd). Za letu svieti a sype iskry.
##   - trafí mafiána → popáli ho a omráči (ako klobúk – hat_hit), padne mu k nohám a dohorí tam
##   - trafí stenu / zem → zapichne sa a ~12 s horí: rozsvieti tmu (PointLight2D – aj v tme s CanvasModulate),
##     mafiáni si idú pozrieť, čo to syčí (Gangster.noise – odlákanie), a kto stojí v jej svetle, toho vidno
##     (LightZone – aj Ricca!). Čo je v skupine „flammable“ (sud, záves, sklad sladu) do FIRE_RADIUS, to zapáli (ignite()).
## Rovnaké premenné ako weapons/pistol/bullet.gd (Ricco ich nastavuje každej guľke).
## Godot docs: classes/class_pointlight2d, classes/class_cpuparticles2d, tutorials/physics/ray-casting

const BALL := preload("res://weapons/flare/flare_ball.png")
const STICK := preload("res://weapons/flare/flare_stick.png")
const GLOW := preload("res://levels/level1/art/glow.png")
const GRAVITY := 300.0        ## px/s² – oblúk (náboj z pištole letí rovno)
const WIND_PULL := 0.9        ## koľko z vetra (px/s) pridá za sekundu k rýchlosti
const BURN_TIME := 12.0       ## s – ako dlho horí zapichnutá
const LIGHT_RADIUS := 78.0    ## px – v tomto okruhu ju vidno ako svetlo (LightZone)
const LURE_RADIUS := 300.0    ## px – mafiáni do tejto vzdialenosti sa idú pozrieť
const FIRE_RADIUS := 30.0     ## px – zapáli horľavé veci takto blízko
const LIGHT_COL := Color(1.0, 0.42, 0.28)

# --- rovnaké ako bullet.gd (ricco.gd ich nastaví) ---
var speed: float = 360.0
var damage: float = 2.0
var lifetime: float = 3.0
var effective_range: float = 0.0
var falloff_range: float = 1.0
var pierce_chance: float = 0.0
var direction: Vector2 = Vector2.RIGHT
var shooter: CollisionObject2D = null
var origin: Vector2 = Vector2.INF
var shot_id: int = 0
@export_flags_2d_physics var hit_mask: int = 1 | 4 | 32 | 64

var _vel: Vector2
var _stuck: bool = false
var _burn: float = BURN_TIME
var _sprite: Sprite2D
var _glow: Sprite2D
var _light: PointLight2D
var _sparks: CPUParticles2D
var _zone: Area2D
var _hiss: Node


func _ready() -> void:
	z_index = 4
	_vel = direction * speed * 0.62   # svetlica letí pomalšie než guľka (hodnota z WeaponData = 1.0)
	_sprite = Sprite2D.new()
	_sprite.texture = BALL
	add_child(_sprite)
	_glow = Sprite2D.new()
	_glow.texture = GLOW
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.modulate = Color(LIGHT_COL, 0.8)
	_glow.scale = Vector2.ONE * 0.9
	add_child(_glow)
	_light = PointLight2D.new()
	_light.texture = GLOW
	_light.color = LIGHT_COL
	_light.energy = 1.3
	_light.texture_scale = 3.2
	add_child(_light)
	_sparks = CPUParticles2D.new()
	_sparks.amount = 26
	_sparks.lifetime = 0.5
	_sparks.local_coords = false
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 70.0
	_sparks.gravity = Vector2(0, 220)
	_sparks.initial_velocity_min = 20.0
	_sparks.initial_velocity_max = 60.0
	_sparks.scale_amount_min = 1.0
	_sparks.scale_amount_max = 2.0
	_sparks.color = Color(1.0, 0.75, 0.35)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.95, 0.7, 1))
	ramp.set_color(1, Color(0.9, 0.25, 0.1, 0))
	_sparks.color_ramp = ramp
	add_child(_sparks)


func _physics_process(delta: float) -> void:
	if _stuck:
		_burn_tick(delta)
		return
	lifetime -= delta
	_vel.y += GRAVITY * delta
	_vel += WindZone.force_at(global_position) * WIND_PULL * delta
	var from: Vector2 = global_position
	var to: Vector2 = from + _vel * delta
	var first: bool = origin != Vector2.INF
	if first:
		from = origin
		origin = Vector2.INF
	var q := PhysicsRayQueryParameters2D.create(from, to, hit_mask)
	q.hit_from_inside = first
	if shooter:
		q.exclude = [shooter.get_rid()]
	var hit := Gangster.solid_ray(get_world_2d().direct_space_state, q)
	rotation = _vel.angle()
	if hit.is_empty():
		global_position = to
		if lifetime <= 0.0:
			_stick(global_position, Vector2.UP, null)
		return
	var target: Object = hit.collider
	if target.has_method(&"hat_hit") or target.has_method(&"take_hit"):
		if shot_id > 0 and target is CharacterBody2D:
			RunStats.hit(shot_id)
		if target.has_method(&"hat_hit"):
			target.hat_hit(damage, _vel.normalized())   # popáli a omráči (zhodí mu klobúk)
		else:
			target.take_hit(damage, _vel.normalized())
		Burst.spawn(get_parent(), hit.position, -_vel.normalized(), Color(1.0, 0.6, 0.3), 14, 120.0)
		# padne k jeho nohám a dohorí tam
		var floor_q := PhysicsRayQueryParameters2D.create(hit.position, hit.position + Vector2(0, 160), 1)
		var f := get_world_2d().direct_space_state.intersect_ray(floor_q)
		_stick(f.position if not f.is_empty() else hit.position, Vector2.UP, null)
		return
	_stick(hit.position, hit.normal, target)


## Zapichne sa a horí: svetlo, syčanie, odlákanie, zapálenie horľavých vecí
func _stick(at: Vector2, normal: Vector2, _what: Object) -> void:
	_stuck = true
	global_position = at + normal * 2.0
	rotation = normal.angle() + PI / 2.0
	_sprite.texture = STICK
	_sprite.offset = Vector2(0, -3)
	_glow.scale = Vector2.ONE * 1.6
	_light.texture_scale = 4.2
	_sparks.amount = 40
	_sparks.initial_velocity_max = 80.0
	Sfx.play(&"steam_hiss", global_position, -6.0)
	_hiss = Sfx.loop(&"fuse", self, global_position, -9.0, &"SFX")
	_zone = Area2D.new()
	_zone.set_script(load("res://world/stealth/light_zone.gd"))
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = LIGHT_RADIUS
	cs.shape = c
	_zone.add_child(cs)
	_zone.top_level = true
	add_child(_zone)
	_zone.global_position = global_position
	Gangster.noise(global_position, LURE_RADIUS)
	for n in get_tree().get_nodes_in_group(&"flammable"):
		if n is Node2D and n.has_method(&"ignite") and (n as Node2D).global_position.distance_to(global_position) < FIRE_RADIUS + _reach(n):
			n.ignite()


## Horľavá vec môže povedať, aká je veľká (flame_reach), aby ju zapálila aj svetlica pri jej okraji
func _reach(n: Node) -> float:
	var r = n.get(&"flame_reach")
	return float(r) if r != null else 0.0


func _burn_tick(delta: float) -> void:
	_burn -= delta
	var k: float = clampf(_burn / 2.0, 0.0, 1.0)   # posledné 2 s dohasína
	var flick: float = randf_range(0.85, 1.15)
	_light.energy = 1.5 * k * flick
	_glow.modulate.a = 0.85 * k * flick
	_sparks.emitting = _burn > 0.6
	if _burn <= 0.0:
		if _zone:
			(_zone as LightZone).switch_off()
		queue_free()
