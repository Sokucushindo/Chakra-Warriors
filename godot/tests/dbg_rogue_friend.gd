extends Node
## Kaçakken bağışlanmış kaçak dost: konuşunca "Kaçak!" saldırısı yok, yanlış vuruş düşmana çevirmez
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
	var pl = main.player
	Orgs._defect_apply()
	await _w(0.5)
	Hud.close_dialog()
	var fs: Dictionary = Friends.all()
	fs["rf1"] = {"name": "Kaze Ryota", "role": "nurse", "ninja": true, "look": {}, "bond": 25, "village": "konoha", "party": false, "last_talk": 0.0, "element": "katon", "clan": "", "eye": [0, 0], "rank": 1, "family": [], "status": "kaçak", "log": [], "news": "", "title": "Kaçak ninja", "rogue": true}
	var v: Villager = null
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and n.visible and not n.interior:
			v = n
			break
	if v == null:
		print("RFR köylü yok"); get_tree().quit(); return
	v.set_meta("friend_id", "rf1")
	print("RFR avcı mı=", Orgs._hunter(v), " bağışlı mı=", Orgs._spared(v))
	var n0 = Crime.inst().victims.size()
	pl.respawn(v.global_position + Vector3(0, 0.2, 1.2))
	await _w(0.3)
	Combat.hit_sphere(pl, v.global_position + Vector3.UP * 0.9, 1.5, {"dmg": 40.0, "attacker": pl})
	await _w(0.5)
	print("RFR vuruş sonrası düşman kopya=", Crime.inst().victims.size() - n0, " köylü duruyor=", is_instance_valid(v) and not v.is_queued_for_deletion())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
