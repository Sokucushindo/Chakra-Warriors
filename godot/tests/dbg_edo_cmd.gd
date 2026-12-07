extends Node
## Edo Tensei sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
## tabuta dön -> kurbansız yeniden çağır -> yok et. OUT=klasör (görüntüler).
var main: Node
var out := ""


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(nm: String) -> void:
	await _w(0.3)
	await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image()
	im.resize(960, int(960.0 * im.get_height() / im.get_width()))
	im.save_jpg(out + "/" + nm + ".jpg", 0.85)


func _person(lv: int, pos: Vector3) -> Enemy:
	var cands = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["rank"]) >= 1)
	cands.sort_custom(func(x, y): return absi(int(x["level"]) - lv) < absi(int(y["level"]) - lv))
	var wp: Dictionary = cands[randi() % 3]
	var a = WorldPeople.arch_of(wp)
	a["respawn"] = false
	a["no_world"] = true
	a.erase("world_person")
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = Vector3(pos.x, Game.ground_height(pos.x, pos.z) + 0.3, pos.z)
	e.home = e.global_position
	return e


func _ready() -> void:
	out = OS.get_environment("OUT")
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Cheats.set_on("god", true)
	Game.profile.erase("active_mission")
	Game.profile["learned"].append("kuchiyose_edo_tensei")
	var pl = main.player
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	var lms: Array = Interact.landmarks(pl.global_position, 3000.0).filter(func(l): return String(l["name"]) == "Kumarhane")
	print("ECMD harita kumarhane işareti=%d %s" % [lms.size(), str(lms.map(func(l): return l["glyph"]))])
	var ET = LazyFx.g("EdoTensei")
	var foe := _person(40, pl.global_position + pl.face_dir() * 6.0)
	await _w(1.5)
	foe.team = "enemy_test"
	foe.hp = 0.0
	foe.die({"kind": "heavy", "attacker": pl})
	await _w(1.0)
	ET.bind(ET.slot_id(0))
	var e: Enemy = ET.spawn(0, pl, pl.global_position + pl.face_dir() * 3.0)
	await _w(3.0)
	var start: Vector3 = pl.global_position
	for cmd in ["takip", "bekle", "saldir"]:
		pl.set_meta("summon_cmd", cmd)
		var e0: Vector3 = e.global_position
		pl.global_position = start + Vector3(25, 0, 0) * (1 if cmd != "bekle" else -1)
		pl.global_position.y = Game.ground_height(pl.global_position.x, pl.global_position.z) + 0.2
		await _w(7.0)
		print("ECMD %s: oyuncuya uzaklık=%.1f m  yerinden kayma=%.1f m  hedef=%s" % [cmd, e.global_position.distance_to(pl.global_position), e.global_position.distance_to(e0), str(e.target)])
		start = pl.global_position
	get_tree().quit()
