class_name Secrets
## Tajomstvá: staré fotky rodiny Vito schované mimo hlavnej cesty (vysoko na rebríkoch, za štartom, na lávkach).
## Ricco ich zoberie dotykom (world/secrets/secret_photo.gd), ukáže sa zadná strana fotky s Donovým písmom
## a fotka pribudne do denníka (JOURNAL v pause menu). Nájdené sa ukladajú navždy (Progress.secrets),
## na konci kapitoly sa ukážu ako SECRETS 2/3 a pridajú body do známky (ui/chapter_end.gd).
##
## Scény sa v leveloch nemenia – fotky sa vložia samy pri načítaní scény (ui/hud.gd → spawn_for).
## Novú fotku pridáš riadkom do LIST: id, scéna, poloha (stred fotky, ~14 px nad podlahou), kapitola, popis a text.
## Polohu najľahšie zistíš v editore: postav tam Ricca, prečítaj si jeho position a odčítaj ~14 px z y.

const PREFIX := "secret:"   ## v denníku (Progress.docs) – "secret:<id>"

## [id, scéna, poloha, kapitola, nadpis (vpredu na fotke), riadky na zadnej strane]
const LIST := [
	["ch1_opening", "res://levels/level1/level1.tscn", Vector2(1768, -206), 1,
		"OPENING DAY", ["PIZZERIA DON VITO, 1912.", "ME, MARGARET AND", "ONE BORROWED OVEN.", "- V."]],
	["ch1_sal", "res://levels/level1/level1.tscn", Vector2(-840, -62), 1,
		"COUSIN SAL", ["SAL, 1918. STILL OWES ME", "TWENTY BUCKS AND A HAT.", "HE CALLS HIMSELF", "'VELVET' NOW. HA!"]],
	["ch1_tunnels", "res://levels/level1/cellar.tscn", Vector2(2672, 338), 1,
		"THE TUNNELS", ["DUG THESE WITH MY OWN", "HANDS, 1921.", "ONE WAY IN,", "THREE WAYS OUT."]],
	["ch2_coney", "res://levels/level2/level2.tscn", Vector2(-86, -138), 2,
		"CONEY ISLAND", ["LOU AND ME, 1915.", "HE ATE NINE HOT DOGS.", "I PAID FOR TEN.", "SOME THINGS NEVER CHANGE."]],
	["ch2_pier", "res://levels/level2/docks.tscn", Vector2(-60, -30), 2,
		"PIER 13", ["FONTANA SHIPPING CO.", "MARGARET'S IDEA.", "'A QUIET BUSINESS,'", "SHE SAID."]],
	["ch2_ship", "res://levels/level2/coldstore.tscn", Vector2(3260, -142), 2,
		"THE S.S. MARGARET", ["SHE NAMED THE SHIP", "AFTER HERSELF.", "OF COURSE SHE DID.", "- V."]],
	["ch3_city", "res://levels/level3/roofs.tscn", Vector2(2469, -800), 3,
		"NEW YORK, 1924", ["M. WANTS THE WHOLE CITY.", "I TOLD HIM NO.", "HE SMILED. I DIDN'T", "LIKE THAT SMILE."]],
	["ch3_starlight", "res://levels/level3/hotel.tscn", Vector2(736, -484), 3,
		"STARLIGHT ROOM", ["NEW YEAR'S EVE, 1926.", "MARGARET DANCED WITH", "EVERYONE IN THE ROOM.", "EVERYONE BUT ME."]],
	["ch3_steel", "res://levels/level3/club_back.tscn", Vector2(-35, -324), 3,
		"IRON MIKE", ["'THE HIGHER THE STEEL,", "THE CLOSER TO GOD.'", "MIKE NEVER WAS", "MUCH OF A PRIEST."]],
	["ch4_cave", "res://levels/level4/cave.tscn", Vector2(150, 456), 4,
		"THE OLD CAVE", ["MARGARET'S FATHER RAN", "RUM THROUGH HERE", "BEFORE I WAS BORN.", "SHE NEVER FORGOT IT."]],
	["ch4_wedding", "res://levels/level4/cellar.tscn", Vector2(2060, 236), 4,
		"OUR WEDDING", ["JUNE 1910. SHE SAID", "'TILL DEATH DO US PART.'", "I SHOULD HAVE ASKED", "WHOSE DEATH."]],
	["ch4_home", "res://levels/level4/villa.tscn", Vector2(2460, 326), 4,
		"HOME", ["IF YOU FOUND THIS, KID,", "YOU'RE IN MY HOUSE.", "LOOK AFTER IT.", "- VITO"]],
	["ch5_lakeshore", "res://levels/level5/streets.tscn", Vector2(3650, -548), 5,
		"LAKESHORE, 1919", ["SALVATORE AND ME ON THE", "LAKE. HE SAID CHICAGO", "WOULD BE OURS ONE DAY.", "I SHOULD HAVE LISTENED."]],
	["ch5_bridge", "res://levels/level5/river.tscn", Vector2(2370, 56), 5,
		"THE BRIDGE", ["BENNY'S CAB, CLARK ST.", "THE BRIDGE WENT UP.", "WE DIDN'T STOP.", "BEST NIGHT OF MY LIFE."]],
	["ch5_train", "res://levels/level5/loop.tscn", Vector2(1470, -674), 5,
		"THE LAST TRAIN", ["ROCK ISLAND LINE, 1909.", "LEFT CHICAGO WITH TEN", "DOLLARS AND A GIRL", "NAMED MARGARET. - V."]],
	["ch6_water", "res://levels/level6/rail.tscn", Vector2(4300, -484), 6,
		"WATER STOP, 1909", ["SOMEWHERE IN KANSAS.", "THE TRAIN STOPPED FOR", "WATER. SHE WANTED TO", "GO BACK. I DIDN'T. - V."]],
	["ch6_rusty", "res://levels/level6/rail.tscn", Vector2(-400, -400), 6,   # visí pod mostom 2 – rail.gd ho prevesí na most
		"RUSTY, 1916", ["RUSTY DUNN. RODE EVERY", "FREIGHT FROM HERE TO", "FRISCO. NEVER PAID ONCE.", "NEITHER DID I."]],
	["ch6_springs", "res://levels/level6/springs.tscn", Vector2(2600, -634), 6,
		"HOT SPRINGS, 1913", ["MARGARET TOOK THE WATERS.", "I TOOK THE CARD TABLES.", "WE BOTH CAME HOME", "LIGHTER. - V."]],
	["ch6_dome", "res://levels/level6/springs.tscn", Vector2(9568, -1182), 6,
		"THE SOVEREIGN, 1921", ["SALVATORE AND ME UNDER", "THE GLASS ROOF. HE SAID", "'SOMEDAY, VITO, WE'LL", "OWN THE SKY.' HE MEANT IT."]],
	["ch6_club", "res://levels/level6/springs.tscn", Vector2(15000, -954), 6,
		"OZARK CLUB, 1924", ["GENTRY DEALT. I LOST", "MY WATCH, MY HAT AND", "A FIGHT WITH A COWBOY.", "BEST NIGHT IN ARKANSAS."]],
	["ch6_mill", "res://levels/level6/ozarks.tscn", Vector2(1500, -372), 6,
		"THE SAWMILL, 1905", ["FIRST JOB IN AMERICA:", "STACKING PINE FOR A", "DOLLAR A DAY. SALVATORE", "STACKED. I SUPERVISED."]],
	["ch6_crane", "res://levels/level6/ozarks.tscn", Vector2(3300, -274), 6,
		"THE MOUNTAINS, 1913", ["MARGARET WANTED TO SEE", "THE OZARKS FROM ABOVE.", "WE CLIMBED A FIRE TOWER.", "SHE WASN'T SCARED. I WAS."]],
]


static func _row(id: String) -> Array:
	for r in LIST:
		if r[0] == id:
			return r
	return []


## Vloží do scény fotky, ktoré ešte nikto nenašiel
static func spawn_for(scene: Node) -> void:
	if scene == null or scene.scene_file_path == "":
		return
	for r in LIST:
		if r[1] == scene.scene_file_path and not Progress.has_secret(r[0]):
			var p := SecretPhoto.new()
			p.secret_id = r[0]
			p.position = r[2]
			scene.add_child(p)


static func total(ch: int) -> int:
	var n: int = 0
	for r in LIST:
		if r[3] == ch:
			n += 1
	return n


static func found(ch: int) -> int:
	var n: int = 0
	for r in LIST:
		if r[3] == ch and Progress.has_secret(r[0]):
			n += 1
	return n


static func title(id: String) -> String:
	var r := _row(id)
	return "PHOTO: " + String(r[4]) if not r.is_empty() else "PHOTO"


static func chapter(id: String) -> int:
	var r := _row(id)
	return int(r[3]) if not r.is_empty() else 0


## Karta pre ReadCard: zadná strana starej fotky – zažltnutý papier, nadpis, Donovo písmo, pečiatka štúdia
static func card(id: String) -> Control:
	var r := _row(id)
	var c := PhotoCard.new()
	if not r.is_empty():
		c.heading = r[4]
		c.lines = PackedStringArray(r[5])
		c.chapter = int(r[3])
	return c


## Kreslená zadná strana fotky (Control s veľkosťou – ReadCard ju dá do stredu)
class PhotoCard extends Control:
	const FONT := preload("res://ui/fonts/tiny5.ttf")
	const PAPER := Color8(226, 212, 178)
	const PAPER_DARK := Color8(196, 176, 136)
	const INK := Color8(52, 40, 34)
	const STAMP := Color8(150, 62, 52)
	var heading: String = ""
	var lines: PackedStringArray = []
	var chapter: int = 0

	func _init() -> void:
		size = Vector2(240, 160)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2(3, 3), size), Color(0, 0, 0, 0.45))   # tieň
		# papier s ohnutým pravým horným rohom
		var outline := PackedVector2Array([Vector2.ZERO, Vector2(size.x - 18, 0), Vector2(size.x, 18), size, Vector2(0, size.y)])
		draw_colored_polygon(outline, PAPER)
		for i in 4:   # zažltnuté okraje
			var k: float = float(i)
			draw_polyline(PackedVector2Array([Vector2(k, k), Vector2(size.x - 18 - k * 0.4, k), Vector2(size.x - k, 18 + k * 0.4),
					Vector2(size.x - k, size.y - k), Vector2(k, size.y - k), Vector2(k, k)]), PAPER_DARK.lerp(PAPER, k / 4.0), 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 18, 0), Vector2(size.x, 18), Vector2(size.x - 18, 18)]), PAPER_DARK)
		# kúsky lepiacej pásky (fotka bola v albume)
		draw_rect(Rect2(Vector2(-6, 10), Vector2(24, 9)), Color(0.93, 0.9, 0.78, 0.8))
		draw_rect(Rect2(Vector2(size.x - 30, size.y - 16), Vector2(24, 9)), Color(0.93, 0.9, 0.78, 0.8))
		# nadpis a čiara
		draw_string(FONT, Vector2(16, 30), heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		draw_line(Vector2(16, 36), Vector2(size.x - 28, 36), Color(INK, 0.6), 1.0)
		# Donovo písmo – riadky mierne nakrivo, ako písané rukou
		var y: float = 56.0
		for i in lines.size():
			var x: float = 18.0 + float((i * 7) % 5)
			draw_string(FONT, Vector2(x, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(INK, 0.92))
			y += 16.0
		# pečiatka fotoateliéru (otočená)
		draw_set_transform(Vector2(size.x - 56, size.y - 34), -0.18)
		draw_rect(Rect2(Vector2(-34, -12), Vector2(68, 24)), Color(STAMP, 0.75), false, 1.0)
		draw_string(FONT, Vector2(-30, -2), "VITO FAMILY", HORIZONTAL_ALIGNMENT_LEFT, 60, 8, Color(STAMP, 0.8))
		draw_string(FONT, Vector2(-30, 8), "ALBUM  %s" % ["", "I", "II", "III", "IV", "V", "VI"][clampi(chapter, 0, 6)], HORIZONTAL_ALIGNMENT_LEFT, 60, 8, Color(STAMP, 0.8))
		draw_set_transform(Vector2.ZERO)
