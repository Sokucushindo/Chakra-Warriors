extends Node
## Madde 36: güçlü NPC köyü (düşük ihtimalle) tamamen yok eder; Kage ölür, halef seçilmez, sağ kalanlar yerleşir;
## oyuncu kurmazsa 2 yıl sonra sağ kalanlar yeniden kurar ve yeni Kage seçilir. WIPE=1 ihtimali zorlar.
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
	var pl = main.player
	var vid := OS.get_environment("VIDT") if OS.get_environment("VIDT") != "" else "suna"
	WorldAmbition.ensure()
	var ps = WorldAmbition.people()
	ps.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var p: Dictionary = ps[0]
	p["village"] = vid
	p["level"] = 320
	if not WorldPeople.is_rogue(p):
		WorldPeople.defect(p, "deneme")
	var kage0 = Kage.kage_name(vid)
	var alive0 = WorldPeople.all().values().filter(func(q): return String(q["village"]) == vid and WorldPeople.alive(q)).size()
	print("NW saldıran=", p["name"], " güç=", int(WorldAssault.power(p)), " köy=", vid, " kage=", kage0, " yaşayan=", alive0)
	print("NW plan=", WorldAssault.plan(p, 1.0, vid))
	await _w(4.0)
	var r: Dictionary = VillageFall.rec(vid)
	var alive1 = WorldPeople.all().values().filter(func(q): return String(q["village"]) == vid and WorldPeople.alive(q)).size()
	print("NW sonuç: yok oldu=", VillageFall.down(vid), " yıkan=", r.get("by", "?"), " kuşatma(halef yok)=", r.get("kage", false), " köyde yaşayan ", alive0, "->", alive1, " kage şimdi=", Kage.kage_name(vid), " saldıran yaşıyor=", WorldPeople.alive(p))
	print("NW haber=", WorldNews.recent().slice(0, 2))
	var c: Vector3 = VillageFall.center(vid)
	pl.global_position = c + Vector3(0, 0, float(Game.village(vid)["r"]) + 380.0)
	await _w(1.0)
	pl.global_position = c + Vector3(0, 60, 0)
	pl.set_physics_process(false)
	Hud.show_game_hud(false)
	await _w(24.0)
	var vr = VillageRuin._root_of(vid)
	var kinds := {}
	for mi in (vr.find_children("*", "MeshInstance3D", true, false) if vr else []):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		if ab.size.y < 8.0 or Vector2(ab.get_center().x - c.x, ab.get_center().z - c.z).length() > float(Game.village(vid)["r"]):
			continue
		var key := "%s h~%d par=%s" % [String(mi.name).left(3), int(ab.size.y / 10.0) * 10, String(mi.get_parent().name).left(12)]
		kinds[key] = int(kinds.get(key, 0)) + 1
	var hi := {}
	for gi in get_tree().current_scene.find_children("*", "VisualInstance3D", true, false):
		if not gi.is_visible_in_tree() or gi is Light3D or gi is Camera3D:
			continue
		var ab2: AABB = gi.global_transform * gi.get_aabb()
		var cc2 := ab2.get_center()
		if Vector2(cc2.x - c.x, cc2.z - c.z).length() > float(Game.village(vid)["r"]) * 1.25 or ab2.position.y - Game.ground_height(cc2.x, cc2.z) < 6.0 or ab2.size.y > 120.0:
			continue
		var kk2 := "%s %s<-%s<-%s" % [gi.get_class(), String(gi.name).left(14), String(gi.get_parent().name).left(18), String(gi.get_parent().get_parent().name).left(18) if gi.get_parent().get_parent() else ""]
		hi[kk2] = int(hi.get(kk2, 0)) + 1
	print("NW havada=", hi)
	print("NW kök=", vr.name if vr else "yok", " ayakta yüksek=", kinds)
	for zz in VillageRuin._z.values():
		print("NW bölge cells_on=", zz.get("cells_on"), " grup=", zz.get("groups", []).size(), " gizli=", zz.get("groups", []).filter(func(g): return g["hidden"]).size(), " story=", (zz.get("story", []) as Array).size())
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.far = 4000
	cam.current = true
	cam.global_position = c + Vector3(0, 160, 260)
	cam.look_at(c)
	await _w(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/nw_ruin.png")
	pl.global_position = c + Vector3(0, 0, 6000)
	pl.set_physics_process(true)
	await _w(2.0)
	# 1 yıl: hâlâ yıkık
	Game.profile["clock"] = float(Game.profile.get("clock", 0.0)) + 450.0
	await _w(2.5)
	print("NW 1 yıl sonra yıkık=", VillageFall.down(vid))
	Game.profile["clock"] = float(Game.profile.get("clock", 0.0)) + 500.0
	await _w(2.5)
	r = VillageFall.rec(vid)
	print("NW 2 yıl sonra yıkık=", VillageFall.down(vid), " yeniden kuruluyor=", r.get("rebuilt", false), " kurucu='", r.get("founder", "?"), "' yeni Kage=", Kage.kage_name(vid), " yeni aileler=", r.get("clans", []))
	print("NW haber=", WorldNews.recent().slice(0, 1))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
