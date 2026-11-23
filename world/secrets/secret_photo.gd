class_name SecretPhoto
extends Area2D
## Tajomstvo v leveli: malá stará fotka, ktorá sa jemne vznáša a trbliece (zoznam a texty: world/secrets/secrets.gd).
## Ricco ju zoberie dotykom – zaznie zvuk, hra sa zastaví a ukáže sa zadná strana fotky (ReadCard),
## fotka sa zapíše do denníka a do Progress.secrets (už sa neukáže) a zaráta sa do štatistík kapitoly (RunStats).

const SEPIA := Color8(150, 112, 74)
const SEPIA_DARK := Color8(96, 68, 44)
const BORDER := Color8(236, 226, 200)
const GLOW := Color(1.0, 0.86, 0.5)

var secret_id: String = ""
var _t: float = 0.0
var _taken: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2   # Ricco
	monitorable = false
	z_index = 4
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 14.0
	shape.shape = c
	add_child(shape)
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if not _taken:   # nie body_entered – keby vošiel mŕtvy alebo v cutscéne, zoberie ju hneď, ako sa dá
		for b in get_overlapping_bodies():
			_on_body(b)


func _draw() -> void:
	var bob: float = sin(_t * 2.2) * 2.0
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.1)
	# žiara pod fotkou
	for i in 4:
		draw_circle(Vector2(0, bob), 14.0 - i * 3.0, Color(GLOW, 0.05 + 0.05 * i + 0.04 * pulse))
	# fotka nakrivo: biely okraj, sépiový obrázok, tmavá postavička
	draw_set_transform(Vector2(0, bob), -0.2 + sin(_t * 1.3) * 0.05)
	draw_rect(Rect2(-6, -7, 12, 14), BORDER)
	draw_rect(Rect2(-5, -6, 10, 9), SEPIA)
	draw_rect(Rect2(-5, 0, 10, 3), SEPIA_DARK)
	draw_rect(Rect2(-1, -4, 2, 5), SEPIA_DARK)
	draw_rect(Rect2(-2, -5, 4, 2), SEPIA_DARK)
	draw_set_transform(Vector2.ZERO)
	# trblietka – raz za čas preletí krížik
	var s: float = fposmod(_t * 0.7, 1.0)
	if s < 0.25:
		var a: float = sin(s / 0.25 * PI)
		var p := Vector2(5, -8 + bob)
		draw_line(p - Vector2(3, 0) * a, p + Vector2(3, 0) * a, Color(1, 1, 0.9, a))
		draw_line(p - Vector2(0, 3) * a, p + Vector2(0, 3) * a, Color(1, 1, 0.9, a))


func _on_body(body: Node) -> void:
	if _taken or not body.is_in_group(&"player"):
		return
	if body.get(&"state") == 3 or body.get(&"in_cutscene"):   # mŕtvy alebo v cutscéne – počká
		return
	_taken = true
	set_deferred(&"monitoring", false)
	if Progress.find_secret(secret_id):
		RunStats.secret()
	Sfx.play(&"pickup_ammo", global_position, 0.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.8, 1.8), 0.18)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	await tw.finished
	visible = false
	var card := ReadCard.open_card(get_tree().current_scene, Secrets.card(secret_id), Secrets.PREFIX + secret_id)
	await card.closed
	queue_free()
