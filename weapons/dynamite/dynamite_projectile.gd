class_name DynamiteShot
extends Node2D
## Dynamit (kapitola VI – dar tuláka Rustyho). Ricco hodí zapálenú palicu (ricco.gd _throw_dynamite, kláves T):
## letí oblúkom, od stien a stropu sa odrazí, na zemi sa zastaví a syčí (mafiáni v okolí počujú a idú sa pozrieť).
## FUSE_TIME po hode vybuchne – Explosion.spawn: zabije mafiánov v dosahu, rozbije debny a zaseknuté dvere (skupina
## ship_cover → shatter), odpáli sudy a cisterny (ship_barrel → ignite) a zraní aj Ricca, ak stojí blízko.
## Godot docs: tutorials/physics/ray-casting, classes/class_cpuparticles2d

const STICK := preload("res://weapons/dynamite/dynamite_stick.png")
const GLOW := preload("res://levels/level1/art/glow.png")
const GRAVITY := 720.0       ## px/s²
const FUSE_TIME := 2.0       ## s – „hoď a počítaj do dvoch“
const BOUNCE := 0.35         ## koľko rýchlosti ostane po odraze od steny
const RADIUS := 56.0         ## px – dosah výbuchu
const HISS_RADIUS := 130.0   ## px – mafiáni počujú syčiacu zápalnicu

var velocity: Vector2 = Vector2.ZERO
var shooter: CollisionObject2D = null

var _fuse: float = FUSE_TIME
var _landed: bool = false
var _sprite: Sprite2D
var _spark: Sprite2D
var _sparks: CPUParticles2D
var _hiss: Node


func _ready() -> void:
	z_index = 4
	_sprite = Sprite2D.new()
	_sprite.texture = STICK
	_sprite.offset = Vector2(0, -7)
	add_child(_sprite)
	_spark = Sprite2D.new()
	_spark.texture = GLOW
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_spark.material = m
	_spark.modulate = Color(1.0, 0.7, 0.3, 0.7)
	_spark.scale = Vector2.ONE * 0.25
	_spark.position = Vector2(0, -14)
	add_child(_spark)
	_sparks = CPUParticles2D.new()
	_sparks.amount = 12
	_sparks.lifetime = 0.35
	_sparks.local_coords = false
	_sparks.position = Vector2(0, -14)
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 80.0
	_sparks.gravity = Vector2(0, 260)
	_sparks.initial_velocity_min = 20.0
	_sparks.initial_velocity_max = 50.0
	_sparks.color = Color(1.0, 0.8, 0.4)
	add_child(_sparks)
	_hiss = Sfx.loop(&"fuse", self, Vector2.INF, -10.0, &"SFX")


func _physics_process(delta: float) -> void:
	_fuse -= delta
	_spark.scale = Vector2.ONE * randf_range(0.2, 0.32)
	if _fuse <= 0.0:
		_explode()
		return
	if _landed:
		return
	velocity.y += GRAVITY * delta
	var from: Vector2 = global_position
	var to: Vector2 = from + velocity * delta
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	if shooter:
		q.exclude = [shooter.get_rid()]
	var hit := Gangster.solid_ray(get_world_2d().direct_space_state, q)
	rotation += velocity.x * delta * 0.05
	if hit.is_empty():
		global_position = to
		return
	var n: Vector2 = hit.normal
	global_position = hit.position + n * 1.5
	if n.y < -0.6 and velocity.y > 0.0:
		if velocity.length() > 160.0:   # odrazí sa ešte raz a skotúľa
			velocity = Vector2(velocity.x * 0.4, -velocity.y * 0.25)
			Sfx.play(&"knock_wood", global_position, -14.0, 0.2)
			return
		_landed = true
		rotation = 0.0
		Sfx.play(&"knock_wood", global_position, -12.0, 0.2)
		Gangster.noise(global_position, HISS_RADIUS)
		return
	velocity = velocity.bounce(n) * BOUNCE
	Sfx.play(&"knock_wood", global_position, -14.0, 0.2)


func _explode() -> void:
	var at: Vector2 = global_position
	var scene := get_tree().current_scene
	Explosion.spawn(scene, at, 1.0, 2, 3.0, RADIUS)
	Gangster.noise(at, 520.0)
	queue_free()
