extends Node
## Takım arkadaşına silah ver (2026-12-08): pencere, çantadan çıkma, yanındaki arkadaşın yeni silahla dövüşmesi, geri alma
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	var pl = main.player
	Gear.grant(Game.profile, "katana", "", null, null, {})
	var v := Villager.new()
	get_tree().current_scene.add_child(v)
	v.global_position = pl.global_position + Vector3(3, 0, 0)
	await _w(1.0)
	Friends._meet(v, "", true)
	Hud.close_dialog()
	var id := String(v.get_meta("friend_id"))
	var fi = Friends.inst()
	Friends.all()[id]["party"] = true
	fi.members.append({"id": id, "node": null, "down": 0.0})
	await _w(4.0)
	var m = fi.members.filter(func(q): return String(q["id"]) == id)[0]
	print("GW önce: düğüm=%s silah=%s" % [str(m["node"] != null), str(Gear.weapon_of(m["node"]).get("style", "?")) if m["node"] else "-"])
	var n0 := Gear.owned_ids(Game.profile).count("katana")
	Friends.weapon_dialog("X", Friends.all()[id], func(): Friends._rearm(id))
	var opt = Hud.last_options.filter(func(o): return String(o["label"]).contains("atana"))
	print("GW pencere seçenek=%d katana=%s" % [Hud.last_options.size(), str(not opt.is_empty())])
	Hud.close_dialog()
	opt[0]["cb"].call()
	await _w(3.0)
	print("GW sonra: çantada katana %d -> %d, kayıt=%s, düğüm silahı=%s stil=%s" % [n0, Gear.owned_ids(Game.profile).count("katana"), Friends.all()[id].get("weapon"), str(m["node"].look.get("weapon_r")) if is_instance_valid(m["node"]) else "yok", str(Gear.weapon_of(m["node"]).get("style")) if is_instance_valid(m["node"]) else "-"])
	Friends.weapon_dialog("X", Friends.all()[id], func(): Friends._rearm(id))
	Hud.last_options.back()["cb"].call()
	await _w(2.0)
	print("GW geri al: çantada katana %d, kayıt=%s, düğüm silahı=%s" % [Gear.owned_ids(Game.profile).count("katana"), str(Friends.all()[id].get("weapon")), str(m["node"].look.get("weapon_r")) if is_instance_valid(m["node"]) else "yok"])
	get_tree().quit()
