class_name Objectives
## Aktuálny cieľ (vpravo hore v HUD – ui/hud/objective_box.gd) a kam ukazuje šípka „kam ďalej“ (ui/hud/guide_arrow.gd).
## Ciele sa nezapisujú v leveloch – vyberajú sa podľa toho, čo už levely ukladajú: checkpoint kapitoly
## (Level1–5.checkpoint) a pár príznakov (Level2.clue_found, ledger_read, escape_stage…). Platí POSLEDNÉ pravidlo, ktoré sedí.
##
## Pravidlo: [od_checkpointu, podmienka (Callable alebo null), text, ciele]
## Ciele = mená uzlov v scéne, skúšajú sa po poradí, prvý nájdený vyhráva:
##   "@next"        → najbližší ďalší checkpoint v scéne (Checkpoint{n+1}, …Up, …Roof)
##   "@spot:READ"   → InteractSpot s týmto slovom, ktorý sa ešte dá použiť
##   "MenoUzla"     → ľubovoľný uzol (find_child), napr. ExitDoor
## Prázdne ciele = šípka sa neukáže (boss, naháňačka).
## Nový cieľ = nový riadok v _rules().

const NEXT := "@next"


## Text a cieľový uzol pre aktuálnu scénu ({} = žiadny cieľ – úvod, menu, cutscéna)
static func current(scene: Node) -> Dictionary:
	if scene == null:
		return {}
	var cp: int = _checkpoint(scene)
	if cp < 0:
		return {}
	var pick: Array = []
	for r in _rules(scene):
		if cp >= int(r[0]) and (r[1] == null or (r[1] as Callable).call()):
			pick = r
	if pick.is_empty():
		return {}
	return {"text": pick[2], "targets": pick[3], "cp": cp}


static func _checkpoint(scene: Node) -> int:
	if scene is Level1:
		return Level1.checkpoint
	if scene is Level2:
		return Level2.checkpoint
	if scene is Level3:
		return Level3.checkpoint
	if scene is Level4:
		return Level4.checkpoint
	if scene is Level5:
		return Level5.checkpoint
	if scene is Level6:
		return Level6.checkpoint
	return -1


static func _rules(scene: Node) -> Array:
	if scene is Level1:
		return [
			[0, null, "Get inside Don Vito's pizzeria", ["WindowEnter"]],
			[1, null, "Sneak through the back of the restaurant", [NEXT]],
			[2, null, "Find the Don - he's somewhere downstairs", [NEXT]],
			[3, null, "Follow the blood trail through the tunnels", ["TunnelCheckpoint", "DonTrigger"]],
			[4, null, "Follow the blood trail to the Don", ["DonTrigger"]],
			[5, null, "Fight your way out of the cellar", ["CellarExit"]],
		]
	if scene is Level2:
		return [
			[0, null, "Get into the cemetery", ["InsideGate"]],
			[0, func(): return Level2.street_done, "Sneak through the cemetery", ["@spot:TAKE", NEXT]],
			[1, null, "Find the Don's funeral", [NEXT]],
			[2, null, "Watch the funeral from the shadows", [NEXT]],
			[2, func(): return Level2.funeral_seen and not Level2.clue_found, "Find what the mobster threw away", ["@spot:PICK UP"]],
			[0, func(): return Level2.clue_found and Level2.checkpoint < 4, "Get to the crypt - it leads to the docks", ["CryptExit"]],
			[4, null, "Find Pier 13", [NEXT, "ExitDoor"]],
			[7, null, "Find Big Lou's office in the cold store", [NEXT, "@spot:READ"]],
			[7, func(): return Level2.ledger_read, "Get to the S.S. Margaret before 2:00", ["ExitDoor"]],
			[11, null, "Take down Big Lou", []],
			[11, func(): return Level2.escape_stage >= 1, "Search Lou's cabin under the bridge", ["@spot:ENTER", "@spot:READ"]],
			[11, func(): return Level2.escape_stage >= 2, "Get to the lifeboat - the ship is going down!", ["@spot:LOWER"]],
		]
	if scene is Level3:
		return [
			[0, null, "Climb up to the promenade", [NEXT]],
			[1, null, "Head up to the rooftops", [NEXT]],
			[3, null, "Cross the rooftops of the Lower East Side", [NEXT]],
			[5, null, "Reach the El station at Delancey St", [NEXT]],
			[9, null, "Make your way to the front car", [NEXT]],
			[14, null, "Get backstage at The Blue Canary", [NEXT]],
			[17, null, "Find Velvet Sal", [NEXT]],
			[22, null, "Find a way up to the Starlight Room", [NEXT]],
			[22, func(): return Level3.checkpoint >= 25 and not Level3.lift_key, "Find the freight elevator key", ["@spot:TAKE", NEXT]],
			[26, null, "Crash M.'s gala", [NEXT]],
			[28, null, "Get to the roof", [NEXT]],
			[30, null, "Climb Iron Mike's tower", [NEXT]],
			[32, null, "Take down Iron Mike", []],
			[33, null, "Stay on the taxi - follow the airship", []],
			[34, null, "Cross the Queensboro Bridge", [NEXT]],
			[36, null, "Take down Chief Murphy", []],
		]
	if scene is Level4:
		return [
			[0, null, "Sneak along the old pier", [NEXT]],
			[1, null, "Get through the smugglers' cave", [NEXT]],
			[3, null, "Take the freight elevator up to the villa", [NEXT, "@spot:GO UP"]],
			[5, null, "Climb up through the villa cellars", [NEXT]],
			[8, null, "Reach the mirror hall at the top of the villa", [NEXT]],
			[11, null, "Face Margaret Vito", []],
			[12, null, "Get out of the burning villa!", [NEXT]],
		]
	if scene is Level5:
		return [
			[0, null, "Find Benny on Canal Street", [NEXT]],
			[3, func(): return not Level5.benny_met, "Find Benny", ["@spot:TALK"]],
			[3, func(): return Level5.benny_met, "Follow the beer trucks to Lower Wacker", [NEXT]],
			[6, null, "Follow the beer trucks", [NEXT, "@spot:READ"]],
			[6, func(): return Level5.waybill_read, "Hop on the last beer truck", ["@spot:HOP ON"]],
			[8, null, "Cross the river", [NEXT]],
			[10, null, "Wreck the brewery - burn the malt, burst the kettles", [NEXT]],
			[10, func(): return Level5.brewery_wrecked, "Search Mancini's office", ["@spot:READ", NEXT]],
			[12, func(): return Level5.ledgers_known and not Level5.brewery_wrecked, "Finish wrecking the brewery", []],
			[12, func(): return Level5.ledgers_known and Level5.brewery_wrecked, "Get to the roof", ["ExitRoof"]],
			[14, null, "Steal the ledgers - over the roofs to the Board of Trade", [NEXT]],
			[16, null, "Steal the ledgers from Vault 7", [NEXT]],
			[18, func(): return not Level5.ledgers_taken, "Steal the ledgers", ["LedgerSpot"]],
			[18, func(): return Level5.ledgers_taken, "Get out through the east window", ["WindowSpot"]],
			[18, func(): return Level5.out_of_bot, "Find the Brennans at the Castile Ballroom", [NEXT]],
			[19, null, "Survive the Brennans", []],
			[20, null, "Catch the train!", ["Monarch"]],
		]
	if scene is Level6:
		return [
			[0, null, "Follow the tracks south", [NEXT]],
			[2, func(): return not Level6.lever_pulled, "Pull the switch lever - stop the next freight", ["@spot:PULL"]],
			[2, func(): return Level6.lever_pulled, "Climb the water tower and jump on the freight", ["Board"]],
			[3, null, "Ride the freight south - work your way up to the engine", [NEXT]],
			[4, func(): return not Level6.rusty_met, "Find out who's riding in the coal car", ["@spot:TALK", NEXT]],
			[5, func(): return Level6.rusty_met and scene.get(&"door_blown") != true, "Blow the jammed door with dynamite", ["JammedDoor"]],
			[5, func(): return Level6.rusty_met and scene.get(&"door_blown") == true, "Get to the engine", [NEXT]],
			[6, null, "Get to the engine", [NEXT]],
			[7, null, "Pull the brake in the engine cab", ["@spot:BRAKE"]],
			[8, null, "Get through Hot Springs - no shooting in town", [NEXT]],
			[11, null, "Find a way past the sheriff's roadblock", [NEXT]],
			[12, null, "Find Mancini in the Sovereign bathhouse", [NEXT]],
			[14, func(): return not Level6.eavesdropped, "Listen in from the air vent above Cabin 7", ["VentListen"]],
			[14, func(): return Level6.eavesdropped, "Read Mancini's note, then head up the hill", ["NoteSpot", NEXT]],
			[15, null, "Sneak into the Ozark Club", [NEXT]],
			[16, func(): return not Level6.gentry_met, "Find the owner's office upstairs", ["@spot:TALK"]],
			[16, func(): return Level6.gentry_met, "Take the staff elevator down", ["@spot:RIDE DOWN"]],
			[17, func(): return not Level6.vault_open, "Blow open Mancini's vault", ["VaultDoor"]],
			[17, func(): return Level6.vault_open, "Chase Mancini through the mine tunnel", ["ExitTunnel"]],
			[19, null, "Follow Mancini's trail through the sawmill", [NEXT]],
			[20, null, "Cross the log pond - or take the crane", [NEXT]],
			[21, null, "Get to the handcar at the depot", ["@spot:PUMP"]],
			[22, func(): return scene.get(&"_chase") == true, "Chase Mancini's train down the line", [NEXT]],
			[23, null, "Take down Deacon Ames on the bridge", ["Deacon"]],
			[23, func(): return Level6.deacon_phase >= 3, "Blow the two marked piers - bring the bridge down", ["PierA", "PierB"]],
			[24, null, "Talk to Mancini", ["@spot:TALK"]],
		]
	return []


## Prvý cieľ zo zoznamu, ktorý v scéne existuje (null = nič)
static func find_target(scene: Node, targets: Array, cp: int) -> Node2D:
	for t in targets:
		var s: String = t
		var n: Node2D = null
		if s == NEXT:
			for suffix in ["", "Up", "Roof"]:
				n = scene.find_child("Checkpoint%d%s" % [cp + 1, suffix], true, false) as Node2D
				if n:
					break
			if n == null:   # ďalší checkpoint je až v ďalšej časti kapitoly → východ z tejto (ExitRoof, ExitBoathouse…)
				n = _exit(scene)
		elif s.begins_with("@spot:"):
			n = _spot(scene, s.substr(6))
		else:
			n = scene.find_child(s, true, false) as Node2D
		if n and n.is_inside_tree():
			return n
	return null


static func _spot(scene: Node, verb: String) -> Node2D:
	for n in scene.find_children("*", "Area2D", true, false):
		var s := n as InteractSpot
		if s and s.verb == verb and s.glow_state() != InteractGlow.OFF:
			return s
	return null


static func _exit(scene: Node) -> Node2D:
	for n in scene.get_children():
		if n is Node2D and String(n.name).begins_with("Exit"):
			return n
	return null
