extends Node
## Madde 34: klan bağlılığı / darbe. A) NPC Kage köyünde uzaktan darbe  B) oyuncu Kage: masa, gözetim uyarısı, canlı darbe
## C) oyuncu uzaktayken başarılı darbe -> oyuncu devrilir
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
	var CP = LazyFx.g("ClanPolitics")
	var pl = main.player
	# ---- A: NPC köyü
	var va := "kumo"
	var ca: Array = CP.clans_of(va)
	print("CP A klanlar ", va, "=", ca.map(func(c): return [c, CP.members(va, c).size(), int(CP.rec(va, c)["rel"])]))
	if not ca.is_empty():
		var c: String = ca[0]
		CP.rec(va, c)["rel"] = -95
		var k0 = Kage.kage_name(va)
		var n0: int = CP.members(va, c).size()
		CP._village_tick(va)
		print("CP A plan=", CP.rec(va, c)["plot"])
		CP.rec(va, c)["plot_at"] = Aging.clock() - 1.0
		CP.rec(va, c)["rel"] = -95
		CP._village_tick(va)
		print("CP A sonuç: Kage ", k0, " -> ", Kage.kage_name(va), " | klan üyesi ", n0, " -> ", CP.members(va, c).size(), " | plan=", CP.rec(va, c)["plot"])
		print("CP A haber=", WorldNews.recent().slice(-2))
	# ---- B: oyuncu Konoha Kage'si
	Game.profile["rank"] = 6
	Game.profile["level"] = 260
	var vb := "konoha"
	var cb: Array = CP.clans_of(vb)
	print("CP B klanlar=", cb.map(func(c): return [c, CP.members(vb, c).size(), int(CP.rec(vb, c)["rel"])]))
	var c2: String = "uchiha" if "uchiha" in cb else String(cb[0])
	var r2: Dictionary = CP.rec(vb, c2)
	r2["rel"] = -90
	print(CP.toggle_watch(vb, c2))
	CP._village_tick(vb)
	var evs = Kage.st()["events"].filter(func(e): return String(e.get("type", "")) == "darbe")
	print("CP B plan=", r2["plot"], " masada darbe kartı=", evs.size())
	pl.set_physics_process(true)
	load("res://scripts/ui/kage_desk.gd").open("klan")
	await _w(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/cp_desk.png")
	load("res://scripts/ui/kage_desk.gd").open("olay")
	await _w(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/cp_event.png")
	ExamUI._resume()

	await _w(0.5)
	# canlı: Kage binasının önüne git, darbe gününü getir
	var at: Vector3 = LazyFx.g("VillageFall").flag_pos(vb)
	pl.global_position = at + Vector3(0, 1, 14)
	await _w(3.0)
	r2["plot_at"] = Aging.clock() - 1.0
	r2["rel"] = -90
	CP._village_tick(vb)
	await _w(1.5)
	print("CP B canlı=", not CP.live.is_empty(), " darbeci=", (CP.live.get("nodes", []) as Array).size())
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.global_position = at + Vector3(18, 9, 26)
	cam.look_at(at)
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/cp_live.png")
	cam.current = false
	var m0: int = CP.members(vb, c2).size()
	for e in CP.live.get("nodes", []):
		if is_instance_valid(e):
			e.hp = 0.0
			e.die({"attacker": pl, "kind": "heavy"})
	for i in 8:
		await _w(1.0)
		if CP.live.is_empty():
			break
	print("CP B sonuç: canlı bitti=", CP.live.is_empty(), " oyuncu hâlâ Kage=", Kage.is_kage(), " klan ", m0, " -> ", CP.members(vb, c2).size(), " plan=", r2["plot"])
	# ---- C: oyuncu uzakta, güçlü klan -> devrilir
	var c3: String = ""
	for cc in CP.clans_of(vb):
		if cc != c2 and CP.members(vb, cc).size() >= 2:
			c3 = cc
	print("CP C klan=", c3)
	for p in CP.members(vb, c3):
		p["level"] = 900
	r2 = CP.rec(vb, c3)
	r2["rel"] = -95
	r2["plot"] = 1
	r2["plot_at"] = Aging.clock() - 1.0
	pl.global_position = at + Vector3(0, 0, 4000)
	await _w(2.0)
	CP._village_tick(vb)
	print("CP C sonuç: oyuncu Kage=", Kage.is_kage(), " rütbe=", Game.profile["rank"], " yeni Kage=", Kage.kage_name(vb), " haber=", WorldNews.recent().slice(-1))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
