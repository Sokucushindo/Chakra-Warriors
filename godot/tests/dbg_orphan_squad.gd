extends Node
## Yetim başlangıcı: genin takımı = yetim arkadaşlar (yabancı eklenmez); törendeki yedek hoca köyün kıyafetiyle
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Yetim", "gender": "m", "clan": "none", "element": "suiton", "village": "ame", "origin": "orphan", "hair_style": "uzun", "hair": Color(0.7, 0.15, 0.18), "top": Color(0.3, 0.3, 0.34), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.85, 0.78), "eye": Color(0.5, 0.45, 0.6), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(6.0)
	Hud.close_dialog()
	var GS = LazyFx.g("GeninSquad")
	var of: Array = GS.orphan_fids()
	print("OS yetim_arkadas=%s" % [of.map(func(i): return Friends.all()[i]["name"])])
	var sq: Dictionary = GS.ensure_formed()
	print("OS takim=%s orphan=%s fid_m0=%s fid_m1=%s sq_m0_kayit=%s" % [sq["mates"].map(func(m): return m["name"]), sq.get("orphan", false), GS.fid("m0"), GS.fid("m1"), Friends.all().has("sq_m0")])
	print("OS parti=%s" % [Friends.party_ids().map(func(i): return Friends.all()[i]["name"])])
	# görevde sahneye çıkan takım: hoca dışında kopya doğmamalı
	sq["on_mission"] = true
	Game.profile["rank"] = 1
	await _w(3.0)
	var tm := get_tree().get_nodes_in_group("fighters").filter(func(f): return f is Enemy and f.has_meta("teammate"))
	print("OS sahnedeki_takim=%s" % [tm.map(func(f): return String(f.arch.get("name", "")))])
	var sl: Dictionary = LazyFx.g("Outfits").uniform("jonin", "ame")
	print("OS toren_hoca_set=%s yelek=%s" % [sl.get("set_id"), sl.get("vest")])
	# oğlan takımda ölür (tanıdık kaydı): dünya kaydı ölmeli, yas olayı tetiklenmeli
	var lead_f: String = String(of[0])
	Friends.all()[lead_f]["status"] = "öldü"
	WorldAkatsuki.orphan_tick(0.5)
	var o: Dictionary = Game.profile.get("orphans", {})
	print("OS oglan_dunya_canli=%s yas=%s" % [WorldPeople.alive(WorldPeople.get_p(String(o.get("lead", "")))), o.has("grief_t")])
	get_tree().quit()
