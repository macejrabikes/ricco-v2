class_name Journal
## Denník v pause menu (JOURNAL): dokumenty, ktoré už Ricco v hre čítal, sa dajú pozrieť znova.
## Zapisuje ich ReadCard.open / open_card (ui/dialog/read_card.gd) do Progress.docs (cesta k obrázku alebo meno karty).
## Nový dokument netreba pridávať sem – ukáže sa aj sám (názov z mena súboru); tu mu stačí dať pekný názov.

const MATCHBOOK := "matchbook"   ## zápalky Fontana Shipping (kreslená karta s nápismi – Level2.matchbook_card)

## cesta / meno → [názov v denníku, kapitola]
const ENTRIES := {
	"res://levels/level2/art/street/newspaper.png": ["THE MORNING PAPER", "II"],
	MATCHBOOK: ["FONTANA MATCHBOOK", "II"],
	"res://levels/level2/art/cold/ledger_big.png": ["BIG LOU'S LEDGER", "II"],
	"res://levels/level2/art/ship/letter_big.png": ["LETTER FROM THE SHIP", "II"],
	"res://levels/level3/art/club_back/telegram_big.png": ["TELEGRAM", "III"],
	"res://levels/level3/art/club_back/invite_big.png": ["GALA INVITATION", "III"],
	"res://levels/level3/art/club_back/photo_big.png": ["PHOTOGRAPH", "III"],
	"res://levels/level3/art/hotel/menu_big.png": ["HOTEL MENU", "III"],
	"res://levels/level3/art/hotel/key_big.png": ["ELEVATOR KEY", "III"],
	"res://levels/level3/art/gala/place_card_big.png": ["PLACE CARD", "III"],
	"res://levels/level4/art/ledger_big.png": ["SMUGGLERS' LEDGER", "IV"],
	"res://levels/level4/art/letter_big.png": ["LETTER IN THE VILLA", "IV"],
	"res://levels/level5/art/station/ticket_big.png": ["TRAIN TICKET", "V"],
	"res://levels/level5/art/city/benny_card_big.png": ["BENNY'S CARD", "V"],
	"res://levels/level5/art/tunnel/waybill_big.png": ["CONVOY WAYBILL", "V"],
	"res://levels/level5/art/river/telegram_big.png": ["TELEGRAM FROM S.M.", "V"],
	"res://levels/level5/art/loop/ledger1_big.png": ["MANCINI'S BOOKS (1)", "V"],
	"res://levels/level5/art/loop/ledger2_big.png": ["MANCINI'S BOOKS (2)", "V"],
	"res://levels/level6/art/rail/hobo_map_big.png": ["HOBO'S MAP", "VI"],
	"res://levels/level6/art/springs/wanted_big.png": ["WANTED POSTER", "VI"],
	"res://levels/level6/art/springs/ticket_big.png": ["BATHHOUSE TICKET", "VI"],
	"res://levels/level6/art/springs/note_big.png": ["MANCINI'S NOTE", "VI"],
	"res://levels/level6/art/ozarks/invite_big.png": ["THE INVITATION", "VI"],
}


## Prečítané dokumenty, ktoré sa dajú ukázať (v poradí čítania)
static func available() -> PackedStringArray:
	Progress.ensure_loaded()
	var out := PackedStringArray()
	for id in Progress.docs:
		if id == MATCHBOOK or id.begins_with(Secrets.PREFIX) or ResourceLoader.exists(id):
			out.append(id)
	return out


static func title(id: String) -> String:
	if id.begins_with(Secrets.PREFIX):   # nájdená fotka (world/secrets/secrets.gd)
		return Secrets.title(id.trim_prefix(Secrets.PREFIX))
	if ENTRIES.has(id):
		return ENTRIES[id][0]
	return id.get_file().get_basename().trim_suffix("_big").replace("_", " ").to_upper()


static func chapter(id: String) -> String:
	if id.begins_with(Secrets.PREFIX):
		return ["", "I", "II", "III", "IV", "V", "VI"][clampi(Secrets.chapter(id.trim_prefix(Secrets.PREFIX)), 0, 6)]
	if ENTRIES.has(id):
		return ENTRIES[id][1]
	const ROMAN := ["I", "II", "III", "IV", "V", "VI"]
	for i in ROMAN.size():   # levels/level3/… → III
		if id.contains("/level%d/" % (i + 1)):
			return ROMAN[i]
	return ""


## Ukáže dokument znova (nezapíše sa druhý raz), hra po zatvorení ostane v pauze
static func open(parent: Node, id: String) -> ReadCard:
	var c: ReadCard
	if id == MATCHBOOK:
		c = ReadCard.open_card(parent, Level2.matchbook_card())
	elif id.begins_with(Secrets.PREFIX):
		c = ReadCard.open_card(parent, Secrets.card(id.trim_prefix(Secrets.PREFIX)))
	elif ResourceLoader.exists(id):
		c = ReadCard.open(parent, load(id) as Texture2D, false)
	if c:
		c.keep_paused = true
	return c
