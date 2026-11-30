extends Node
## Sneak peek: klan sistemi (makam sözcüleri, konsey salonu + toplantı, klan başı ziyareti, mahalle) — tam çözünürlük, arayüzsüz
var main: Node
var cam: Camera3D
const OUT := "D:/Naruto 3D Game/Ekran görüntüleri/sneak_"
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(name: String, at: Vector3, look: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.global_position = at
	cam.look_at(look)
	cam.current = true
	await _w(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + name + ".png")
	print("SN kaydedildi ", name)
func _office_door(vid: String) -> Dictionary:
	var v: Dictionary = Game.village(vid)
	for it in Interact.items:
		if it.get("kind", "") == "enter" and (String(it.get("room", "")).begins_with("kage") or String(it.get("room", "")) == "hokage"):
			if Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
				return it
	return {}
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Game.profile["rank"] = 6
	var vid := "konoha"
	var CF = LazyFx.g("ClanFolk")
	var CI = LazyFx.g("ClanIssues")
	var CP = LazyFx.g("ClanPolitics")
	var CC = LazyFx.g("ClanCouncil")
	cam = Camera3D.new()
	main.add_child(cam)
	var pl = main.player
	for c in ["nara", "akimichi", "yamanaka", "hyuga", "inuzuka", "aburame"]:
		CP.rec(vid, c)["seat"] = true
	CF.kill(vid, "nara", 3, "düşmanları ile savaşırken öldü")
	for c in ["nara", "uchiha", "akimichi"]:
		CI.scan(vid, c)
	CI._open(vid, "hyuga", "muhur")
	CI._open(vid, "inuzuka", "sehit", {"n": 2})
	Hud.close_dialog()
	# --- 1) makam: sözcüler
	var door := _office_door(vid)
	pl.respawn(door["pos"])
	await _w(1.0)
	Interiors.inst.enter(door)
	await _w(6.0)
	Hud.show_game_hud(false)
	var o: Vector3 = Interiors.inst.origin
	pl.global_position = o + Vector3(-6.5, 0.1, -3.0)
	await _w(1.0)
	await _shot("1_makam_sozculer", o + Vector3(0.0, 2.3, -11.3), o + Vector3(0, 1.0, -5.5), 58.0)
	await _shot("2_makam_sozculer_yakin", o + Vector3(2.8, 1.65, -9.6), o + Vector3(-0.6, 1.2, -6.8), 45.0)
	Interiors.inst.exit()
	await _w(3.0)
	# --- 2) konsey
	CC.D(vid)["called"] = true
	var d2: Dictionary = door.duplicate()
	d2["room"] = "konsey"
	d2["vid"] = vid
	Interiors.inst.enter(d2)
	await _w(7.0)
	Hud.show_game_hud(false)
	o = Interiors.inst.origin
	pl.global_position = o + Vector3(-6.0, 0.1, -3.0)
	await _w(1.0)
	await _shot("3_konsey_salonu", o + Vector3(0, 3.4, -19.0), o + Vector3(0, 0.6, -9.5), 60.0)
	await _shot("4_konsey_salonu_kapidan", o + Vector3(0, 3.0, -2.6), o + Vector3(0, 0.8, -12.0), 55.0)
	CC.open_meeting(vid, Interiors.inst.room)
	var n := 0
	var t := 0.0
	while t < 60.0 and (not CC.live.is_empty() or t < 1.0):
		await _w(0.5)
		t += 0.5
		if Hud.dialog_open() and not Hud.last_options.is_empty():
			if n == 0:
				Hud.show_game_hud(false)
				await _shot("5_konsey_tartisma", o + Vector3(0.0, 2.3, -13.5), o + Vector3(-1.2, 0.9, -8.2), 52.0)
				Hud.show_game_hud(true)
				await _shot("6_konsey_karar_penceresi", o + Vector3(0, 2.6, -18.6), o + Vector3(0, 0.7, -9.5), 55.0)
			n += 1
			Hud.last_options[0]["cb"].call()
	Interiors.inst.exit()
	await _w(3.0)
	Hud.close_dialog()
	# --- 3) klan başı ziyareti (Nara)
	Hud.show_game_hud(false)
	var hd: Dictionary = CF.head(vid, "nara")
	var hdoor: Vector3 = CF.house_pos(vid, "nara", int(hd["h"]))
	pl.global_position = hdoor + Vector3(5, 1, 5)
	await _w(16.0)
	var heads: Array = get_tree().get_nodes_in_group("talkers").filter(func(x): return x is ClanResident and x.has_meta("clan_folk") and String(x.get_meta("clan_folk")[2]) == String(hd["id"]))
	if not heads.is_empty():
		var hp: Vector3 = heads[0].global_position
		pl.global_position = hp + Vector3(1.4, 0.3, 1.6)
		await _w(1.0)
		heads[0].talk()
		await _w(0.4)
		Hud.close_dialog()
		Hud.show_game_hud(false)
		var fw: Vector3 = -heads[0].model.global_transform.basis.z
		fw.y = 0
		fw = fw.normalized() if fw.length() > 0.1 else Vector3(0, 0, 1)
		var side := fw.cross(Vector3.UP)
		pl.global_position = hp + fw * 1.6 + side * 0.6
		await _w(0.8)
		Hud.close_dialog()
		await _shot("7_klan_basi_ziyaret", hp + fw * 3.4 - side * 1.6 + Vector3.UP * 1.6, (hp + pl.global_position) * 0.5 + Vector3.UP * 1.1, 45.0)
	# --- 4) Uchiha mahallesi
	var v: Dictionary = Game.village(vid)
	var ud: Array = CF.clan_doors(vid, "uchiha")
	var at := Vector3.ZERO
	for q in ud:
		at += q
	at /= maxf(1.0, ud.size())
	at.y = Game.ground_height(at.x, at.z) + 1.0
	print("SN uchiha kapı=", ud.size(), " merkez=", at)
	pl.global_position = at
	await _w(20.0)
	var rs: Array = get_tree().get_nodes_in_group("talkers").filter(func(x): return x is ClanResident and String(x.clan) == "uchiha")
	if rs.size() >= 3:
		var cen := Vector3.ZERO
		for r in rs.slice(0, 6):
			cen += r.global_position
		cen /= mini(6, rs.size())
		pl.global_position = cen + Vector3(0, 0, 60)
		await _w(0.5)
		var r0 = rs[0]
		var rp: Vector3 = r0.global_position
		var fw2: Vector3 = -r0.model.global_transform.basis.z
		fw2.y = 0
		fw2 = fw2.normalized() if fw2.length() > 0.1 else Vector3(0, 0, 1)
		r0.set_physics_process(false)
		Hud.close_dialog()
		Hud.show_game_hud(false)
		await _shot("8_uchiha_mahallesi", rp + fw2 * 5.0 + fw2.cross(Vector3.UP) * 2.0 + Vector3.UP * 2.2, rp + Vector3.UP * 1.4 - fw2 * 3.0, 55.0)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
