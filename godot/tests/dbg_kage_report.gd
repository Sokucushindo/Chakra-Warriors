extends Node
## Kage görev raporu: takım görevi bitirir → lider oyuncuyu köyde bulur, raporu verir; seçim moral değiştirir, rapor silinir.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "nara", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	Game.profile["rank"] = 6
	Kage._ensure_squads()
	Kage._gen_requests()
	if Interiors.inst != null and Interiors.inst.inside != "":
		Interiors.inst.exit()
	await get_tree().create_timer(2.0).timeout
	print("REP icerde=", Interiors.inst.inside if Interiors.inst else "-", " kage=", Kage.is_kage())
	var sq: Dictionary = Kage.st()["squads"][0]
	Kage.assign(0, int(Kage.st()["requests"][0]["id"]))
	sq["busy"] = 0.5
	var m0 := int(sq["morale"])
	var t := 0.0
	while t < 30.0 and not Hud.dialog_open():
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	print("REP durum=", sq["status"], " rapor=", sq.get("report", {}), " dialog=", Hud.dialog_open(), " sure=", t)
	print("REP ofiste_listede=", LazyFx.g("KageOffice").ready_squads().has(0))
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].get_slice("=", 1) + "/rep.png" if OS.get_cmdline_user_args().size() > 0 else "user://rep.png")
	var opts: Array = LazyFx.g("KageOffice")._report_opts(0, "x")
	opts[0]["cb"].call()
	print("REP sonra moral ", m0, " -> ", sq["morale"], " rapor_kaldi=", sq.has("report"))
	get_tree().quit()
