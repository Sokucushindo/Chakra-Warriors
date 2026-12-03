extends Node
## Kage kulesi: giriş zemin katta, merdivenler yürünür, makam üst katta, Kage mekanikleri (masaya oturma, etkileşimler) çalışır
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "konoha"
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": vid, "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	if OS.get_environment("KAGE") != "":
		Game.profile["rank"] = 6
	var door := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["kage", "hokage"] and LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == vid:
			door = it
	print("KT kapi=%s" % [not door.is_empty()])
	if OS.get_environment("EXT") != "":   # dış kapı görünüşü: kapının önünden üç açı
		var dp: Vector3 = door["pos"]
		var cam0 = Camera3D.new()
		main.add_child(cam0)
		cam0.fov = 60
		cam0.current = true
		Hud.show_game_hud(false)
		pl.global_position = dp + Vector3(30, 0, 30)
		await _w(1.0)
		# binanın içine doğru yön: yatay ışınlarla en yakın duvar
		var inward := Vector3.FORWARD
		var best := 1e9
		for k in 16:
			var dv := Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0))
			var q := PhysicsRayQueryParameters3D.create(dp + Vector3(0, 2.0, 0), dp + Vector3(0, 2.0, 0) + dv * 12.0)
			var r := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
			if not r.is_empty() and (r["position"] as Vector3).distance_to(dp) < best:
				best = (r["position"] as Vector3).distance_to(dp)
				inward = dv
		print("KT dis kapi: duvara %.2f m, yon %s" % [best, inward])
		var side := inward.cross(Vector3.UP)
		for k in 3:
			var off: Vector3 = [-inward * 14.0 + Vector3(0, 3.0, 0), -inward * 9.0 + side * 6.0 + Vector3(0, 1.8, 0), -inward * 6.0 - side * 5.0 + Vector3(0, 1.7, 0)][k]
			cam0.global_position = dp + off
			cam0.look_at(dp + Vector3(0, 2.5, 0))
			await _w(1.5)
			await main.shot("kt_ext_%s_%d" % [vid, k])
		get_tree().quit()
		return
	pl.global_position = door["pos"] + Vector3(0, 0.3, 0)
	await _w(0.5)
	await Interiors.inst.enter(door)
	await _w(2.0)
	var IN = Interiors.inst
	var o: Vector3 = IN.origin
	print("KT giris y=%.2f d=%.2f" % [pl.global_position.y - o.y, -(pl.global_position.z - o.z)])
	var W: float = {"kumo": 22.0}.get(vid, 20.0)
	var pts := [["merdiven1", Vector2(W * 0.5 - 2.0, 4.5)], ["kat1_koridor", Vector2(0, 14.0)], ["merdiven2", Vector2(-W * 0.5 + 2.0, 4.5)], ["kat2_sahanlik", Vector2(3.0, 4.0)], ["makam", Vector2(0, 16.0)]]
	var hs := [5.0, 6.0, 9.0, 10.5, 10.5]
	for i in pts.size():
		var pt: Vector2 = pts[i][1]
		IN._teleport(IN.L(pt.x, hs[i], pt.y), 0.0)
		pl.velocity = Vector3.ZERO
		await _w(1.5)
		print("KT %s y=%.2f" % [pts[i][0], pl.global_position.y - o.y])
		var q := PhysicsRayQueryParameters3D.create(IN.L(pt.x, 12.0, pt.y), IN.L(pt.x, -1.0, pt.y))
		q.exclude = [pl.get_rid()]
		var hits := []
		var from_y := 12.0
		for k in 4:
			q.from = IN.L(pt.x, from_y, pt.y)
			var r := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
			if r.is_empty():
				break
			hits.append("%.2f:%s" % [(r["position"] as Vector3).y - o.y, String((r["collider"] as Node).name)])
			from_y = (r["position"] as Vector3).y - o.y - 0.05
		print("KT   isin %s" % [hits])
	print("KT koltuk=%s ayakta=%s" % [IN.office_seat - o if IN.office_seat != Vector3.INF else "yok", IN.office_stand - o if IN.office_stand != Vector3.INF else "yok"])
	print("KT etk=%s" % [IN.items.map(func(it): return "%s@%.1f" % [it["kind"], (it["pos"] as Vector3).y - o.y])])
	var kage_y := -99.0
	for n in IN.npcs:
		if is_instance_valid(n) and (n.has_meta("kage_vid") or String(n.get("npc_name") if n.get("npc_name") != null else "").find(Progress.kage_title(vid)) >= 0):
			kage_y = n.global_position.y - o.y
	print("KT kisi=%d kage_y=%.2f" % [IN.npcs.size(), kage_y])
	for n in IN.npcs:
		if is_instance_valid(n):
			var ly: float = n.global_position.y - o.y
			if true:
				print("KT ARADA y=%.2f d=%.2f x=%.2f ad=%s" % [ly, -(n.global_position.z - o.z), n.global_position.x - o.x, str(n.get("npc_name"))])
	if Kage.is_kage():
		LazyFx.g("KageOffice").desk_sit(false)
		await _w(2.5)
		print("KT masada y=%.2f koltuga_uzak=%.2f" % [pl.global_position.y - o.y, pl.global_position.distance_to(IN.office_seat)])
		LazyFx.g("KageOffice").stand()
		await _w(0.5)
		print("KT kalkti y=%.2f" % [pl.global_position.y - o.y])
	Hud.show_game_hud(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 70
	cam.current = true
	var shots := [["zemin", Vector3(-W * 0.5 + 1.5, 2.6, 1.0), Vector3(3.0, 1.0, 12.0)], ["kat1", Vector3(0, 6.8, 9.0), Vector3(0, 5.0, 26.0)], ["merdiven", Vector3(0, 6.0, 1.2), Vector3(-W * 0.5 + 2.0, 6.0, 6.0)], ["makam", Vector3(5.0, 11.0, 9.6), Vector3(-1.5, 10.0, 23.0)], ["toplanti", Vector3(-2.2, 7.4, 9.6), Vector3(-W * 0.25 - 1.0, 4.8, 15.0)], ["arka_salon", Vector3(W * 0.5 - 1.5, 2.8, 8.6), Vector3(-2.0, 1.0, 22.0)], ["arsiv", Vector3(-1.0, 6.3, 18.0), Vector3(-W * 0.5 + 4.0, 5.2, 22.0)], ["koltuk", Vector3(2.5, 10.2, 18.5), Vector3(0, 9.0, 25.6)]]
	for sh in shots:
		cam.global_position = IN.L(sh[1].x, sh[1].y, sh[1].z)
		cam.look_at(IN.L(sh[2].x, sh[2].y, sh[2].z))
		if sh[0] == "koltuk" and IN.office_seat != Vector3.INF:   # makamın gerçek koltuğu: önden-yandan, masanın üstünden
			cam.global_position = IN.office_seat + Vector3(2.2, 1.9, 4.2)
			cam.look_at(IN.office_seat + Vector3(0, 0.9, 0))
		await _w(1.0)
		await main.shot("kt_%s_%s" % [vid, sh[0]])
	get_tree().quit()
