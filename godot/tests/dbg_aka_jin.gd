extends Node
## Akatsuki üyesi jinchūriki olunca kovulur; jinchūriki davet alamaz; canavar taşıyan NPC üye kovulur
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var A = WorldAkatsuki
	Game.profile["rank"] = 2
	Game.profile["level"] = 120
	Orgs._defect_apply()
	await _w(1.0)
	if not A.exists():
		var ws = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
		var d = A.D()
		var sl = []
		sl.resize(10)
		sl.fill("")
		for i in 4:
			sl[i * 2] = String(ws[i]["id"])
		d["leader"] = String(ws[0]["id"])
		d["slots"] = sl
	print("AJ var %s uye %d" % [str(A.exists()), A.members().size()])
	if not A.exists():
		get_tree().quit()
		return
	A._join()
	await _w(1.0)
	print("AJ katildi %s" % str(A.player_in()))
	# NPC üye: birine canavar ver
	var ms = A.members().filter(func(q): return String(q["id"]) != String(A.D().get("leader", "")))
	var npc_id = ""
	if not ms.is_empty():
		var q: Dictionary = ms[0]
		npc_id = String(q["id"])
		var bs: Dictionary = LazyFx.g("WorldAmbition")._bs()
		var bid = String(bs.keys()[0])
		bs[bid]["state"] = "host"
		bs[bid]["host"] = {"wp": npc_id}
		q["beast"] = bid
	Game.profile["jinchuriki"] = "shukaku"
	await _w(5.0)
	print("AJ jin sonrasi uye %s davet %s npc uye %s" % [str(A.player_in()), str(A.can_invite()), str(A.is_member(WorldPeople.get_p(npc_id))) if npc_id != "" else "-"])
	get_tree().quit()
