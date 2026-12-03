extends CanvasLayer
## HUD (náboje, spomalenie a plagát bežia aj počas pauzy, aby bolo vidno zmenu nastavení) – náboje (ui/ammo_panel.gd), spomalenie (ui/focus_meter.gd), zdravie – plagát WANTED (ui/health_poster.gd),
## dočasný zoznam ovládania (ui/controls_help.gd). Neskôr: štýl/combo, reputácia u Dona.


## Doplnky HUD (vytvorené v kóde, netreba meniť hud.tscn): varovania pri málo zdraví a nábojoch,
## aktuálny cieľ + pečiatka CHECKPOINT vpravo hore, šípka „kam ďalej“, počet svetlíc v kapitole V a dynamitu v kapitole VI (ui/hud/*.gd)
func _ready() -> void:
	for extra: Control in [LowWarnings.new(), ObjectiveBox.new(), GuideArrow.new(), FlareCounter.new(), DynamiteCounter.new()]:
		add_child(extra)
		move_child(extra, 0)   # pod pause menu a retro filter
	_start_level.call_deferred()


## Štatistiky kapitoly (settings/run_stats.gd) a tajné fotky (world/secrets/secrets.gd) – až keď je scéna celá v strome
func _start_level() -> void:
	var scene := get_tree().current_scene
	var ch: int = int(ObjectiveBox._chapter(scene)) if ObjectiveBox._chapter(scene) != "?" else 0
	if ch > 0:
		RunStats.begin(ch, Objectives._checkpoint(scene))
	Secrets.spawn_for(scene)


func _process(delta: float) -> void:
	RunStats.tick(delta)   # hra v pauze sem nechodí – čas pauzy sa nepočíta
