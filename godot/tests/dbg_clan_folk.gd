extends Node
## Gerçek klan nüfusu: sayılar, aileler, yıllar, kırım, savunma dalgası, Klanlar sekmesi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var CF = LazyFx.g("ClanFolk")
	var t0 := Time.get_ticks_msec()
	for vid in CF.POP:
		var parts := []
		for c in CF.clans(vid):
			parts.append("%s %d/%d (ninja %d)" % [c, CF.count(vid, c), int(CF.POP[vid][c]), CF.ninjas(vid, c).size()])
		print("CF ", vid, ": ", ", ".join(parts))
	print("CF kurulum süresi ms=", Time.get_ticks_msec() - t0, " kayıt boyutu KB=", int(JSON.stringify(Game.profile.get("clan_folk", {})).length() / 1024))
	var hd: Dictionary = CF.head("konoha", "nara")
	print("CF Nara başı=", CF.pname(hd, "nara"), " yaş=", int(CF.years(hd)), " rütbe=", hd.get("r"))
	var fam: Array = CF.members("konoha", "akimichi").filter(func(p): return int(p["h"]) == 3)
	print("CF Akimichi hane 3: ", fam.map(func(p): return "%s %d yaş r%d %s ebeveyn=%s eş=%s" % [p["g"], int(CF.years(p)), int(p["r"]), p.get("j", ""), str(p.get("p", [])), p.get("s", "")]))
	# 3 yıl
	var u0: int = CF.count("konoha", "uchiha")
	Game.profile["clock"] = float(Game.profile.get("clock", 0.0)) + Aging.YEAR * 3.0 + 1.0
	CF._t = 0.0
	CF.tick(0.1)
	var dead: int = CF.rec("konoha", "uchiha")["m"].values().filter(func(p): return p.get("d", false)).size()
	print("CF 3 yıl: Uchiha ", u0, " -> ", CF.count("konoha", "uchiha"), " (ölen ", dead, ", kayıtlı toplam ", CF.rec("konoha", "uchiha")["m"].size(), ")")
	# kırım
	var b0: int = CF.count("konoha", "uchiha")
	LazyFx.g("ClanPolitics")._purge("konoha", "uchiha", 0.7, "deneme kırımı")
	print("CF kırım: Uchiha ", b0, " -> ", CF.count("konoha", "uchiha"))
	# savunma dalgası (klan ninjaları)
	Orgs._raid = {"vid": "konoha", "nodes": []}
	Orgs._raid_clans("konoha", 30)
	var es: Array = get_tree().get_nodes_in_group("fighters").filter(func(e): return is_instance_valid(e) and e.has_meta("clan_folk"))
	print("CF dalga toplam düşman=", get_tree().get_nodes_in_group("fighters").filter(func(e): return e is Enemy and e.has_meta("village_guard")).size())
	print("CF dalga: kayıtlı klan ninjası=", es.size(), " adlar=", es.map(func(e): return e.display_name).slice(0, 5))
	if not es.is_empty():
		var e = es[0]
		var cf: Array = e.get_meta("clan_folk")
		var n0: int = CF.count(cf[0], cf[1])
		e.hp = 0.0
		e.die({"attacker": main.player, "kind": "heavy"})
		print("CF öldürülen kayıttan düştü: ", cf[1], " ", n0, " -> ", CF.count(cf[0], cf[1]))
	for e in get_tree().get_nodes_in_group("fighters"):
		if e is Enemy and e.has_meta("village_guard"):
			e.queue_free()
	Orgs._raid = {}
	# Klanlar sekmesi
	Game.profile["rank"] = 6
	await _w(0.3)
	load("res://scripts/ui/kage_desk.gd").open("klan")
	await _w(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/cf_desk.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
