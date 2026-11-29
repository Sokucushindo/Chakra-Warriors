extends Node
## Köydeki üniformalı NPC'ler (genin / chūnin / jōnin) ninja sayılıyor mu (kan alarmında kaçmaz, saldırır)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	await _w(4.0)
	var by := {}
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and not n.interior:
			var k = "%s|%s" % [n.oarch, "ninja" if Friends.is_ninja(n) else "sivil"]
			by[k] = int(by.get(k, 0)) + 1
			if String(n.oarch) == "":
				print("NF boş: rol=", n.role, " ad=", n.display, " bant=", n.look.get("band"), " tarz=", n.look.get("band_style"), " yelek=", n.look.get("vest") != null, " kişi=", n.get_meta("world_person", ""), " dost=", n.get_meta("friend_id", ""), " ninja=", Friends.is_ninja(n))
	var keys = by.keys()
	keys.sort()
	for k in keys:
		print("NF ", k, " = ", by[k])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
