class_name RunStats
## Štatistiky práve hranej kapitoly pre obrazovku na konci kapitoly (ui/chapter_end.gd):
## čas, zabití, tiché zneškodnenia, presnosť, smrti, koľkokrát si ťa všimli a nájdené tajomstvá.
## Všetko statické – prežije smrť (reload scény) aj prechod medzi časťami kapitoly.
## Začína sa v HUD (ui/hud.gd → begin), vynuluje ho úvodné menu a koniec kapitoly.
##
## Kto čo hlási:
##   ricco.gd     _shoot → shot(), _die → died()
##   bullet.gd    zásah tela Riccovou guľkou → hit(shot_id)
##   gangster.gd  _die → kill(quiet), _alert (všimol si Ricca) → alerted()
##   hud.gd       _process → tick(delta)
##   secret_photo.gd  nájdené tajomstvo → secret()

static var chapter: int = 0        ## 0 = nič sa neráta (menu, strelnica)
static var partial: bool = false   ## kapitola sa nezačala od začiatku (CONTINUE / výber kapitoly do stredu)
static var time: float = 0.0       ## s skutočného času (spomalenie sa nepočíta pomalšie), bez pauzy
static var kills: int = 0
static var takedowns: int = 0      ## z toho potichu (zozadu, omráčený klobúkom)
static var shots: int = 0          ## stlačenia spúšte (brokovnica = 1 výstrel)
static var hits: int = 0           ## výstrely, ktoré niekoho trafili
static var deaths: int = 0
static var alerts: int = 0         ## koľkokrát si ťa niekto všimol
static var secrets: int = 0        ## tajomstvá nájdené v tejto kapitole teraz
static var cops: int = 0           ## zabití policajti (kapitola V – sú podplatení, ale stále sú to policajti: znižuje známku)

static var _last_hit_shot: int = -1


static func reset() -> void:
	chapter = 0
	partial = false
	time = 0.0
	kills = 0
	takedowns = 0
	shots = 0
	hits = 0
	deaths = 0
	alerts = 0
	secrets = 0
	cops = 0
	_last_hit_shot = -1


## Scéna kapitoly ch sa načítala (aj po smrti). Iná kapitola = nové počítanie.
static func begin(ch: int, checkpoint: int) -> void:
	if ch == chapter:
		return
	reset()
	chapter = ch
	partial = checkpoint > 0


static func tick(delta: float) -> void:
	if chapter > 0:
		time += delta / maxf(Engine.time_scale, 0.05)


static func shot() -> int:
	shots += 1
	return shots


## Guľka z výstrelu shot_id niekoho trafila – brokovnica s piatimi brokmi je stále jeden zásah
static func hit(shot_id: int) -> void:
	if shot_id <= 0 or shot_id == _last_hit_shot:
		return
	_last_hit_shot = shot_id
	hits += 1


static func kill(quiet: bool) -> void:
	kills += 1
	if quiet:
		takedowns += 1


static func cop_killed() -> void:
	cops += 1


static func died() -> void:
	deaths += 1


static func alerted() -> void:
	alerts += 1


static func secret() -> void:
	secrets += 1


static func accuracy() -> float:
	return float(hits) / float(shots) if shots > 0 else 0.0
