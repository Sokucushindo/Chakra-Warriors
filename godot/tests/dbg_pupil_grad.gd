extends Node
## 2026-12-10 Discord: öğrenciler chūnin olunca takım dağılır, yeni üç genin gelir; chūnin olan göreve gelmez
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 94, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var p = Game.profile
	p["rank"] = 3
	p.erase("pupils")
	await _w(1.5)
	Hud.close_dialog()
	var F = LazyFx.g("Friends")
	print("PG kuruldu ids=%s state=%s" % [str(PupilSquad.ids()), String(p.get("pupils", {}).get("state", ""))])
	# biri chūnin olsun: takımda 2 kalır
	var f0: Dictionary = F.all()[PupilSquad.ids()[0]]
	PupilSquad._grow(f0, 30.0)
	await _w(1.0)
	var in_team = PupilSquad.ids().filter(func(i): return PupilSquad._in_team(F.all().get(i, {})))
	print("PG biri chunin: takimda=%d eski0_pupil=%s baslik=%s" % [in_team.size(), str(f0.get("pupil")), String(f0.get("title", ""))])
	var old: Array = PupilSquad.ids().duplicate()
	for id in old:
		PupilSquad._grow(F.all()[id], 30.0)
	await _w(1.5)
	var nids: Array = PupilSquad.ids()
	print("PG hepsi chunin: yeni ids=%s state=%s gen=%d yeni_var=%s eski_pupil=%s" % [str(nids), String(p["pupils"]["state"]), int(p["pupils"].get("gen", 0)),
		str(nids.all(func(i): return F.all().has(i) and PupilSquad._in_team(F.all()[i]))), str(old.map(func(i): return F.all()[i].get("pupil", false)))])
	print("PG diyalog=%s" % str(Hud.has_method("dialog_open")))
	get_tree().quit()
