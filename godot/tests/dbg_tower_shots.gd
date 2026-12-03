extends Node
## Kage kulesi fotoğrafları (VID=suna|kiri|kumo|iwa|konoha): kapıdan girer, köye özel noktalardan çeker; ONLY=ad1,ad2; TOD saat
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout

const SHOTS := {
	"suna": [
		["kapi_ic", 3.0, 1.7, 6.5, 0, 1.5, 0.0], ["giris", 0, 1.7, 1.2, 0, 3.0, 14], ["revak", -10, 1.7, 6.0, 2, 2.0, 18], ["kuyu_yukari", 5.0, 1.4, 11.0, 0, 13.0, 16],
		["merdiven", 6.0, 2.2, 13.0, 0, 2.5, 16], ["tezgah", -2.0, 1.7, 6.0, -9, 1.0, 8], ["bekleme", 3.0, 1.7, 5.0, 10, 0.7, 9],
		["gorev", 0, 1.9, 17.5, 0, 1.0, 26], ["kat1_galeri", -6.5, 6.3, 12.0, 6, 5.4, 18], ["kukla", -1.0, 6.6, 25.2, 5, 5.8, 27],
		["meclis", -12.5, 6.6, 15.5, -9, 5.2, 9], ["arsiv", 12.5, 6.6, 15.0, 9, 5.4, 9], ["kubbe", 2.0, 10.6, 13.0, 0, 15.5, 16],
		["kat2_on", -2, 10.9, 3.0, 8, 9.6, 5], ["makam_holu", 0, 10.9, 20.0, 0, 10.0, 31], ["makam", 0, 11.0, 33.5, 0, 10.0, 44],
		["pencere", -11.0, 2.0, 16.0, -20, 2.4, 15], ["otur_sekreter", -7.0, 1.6, 9.0, -8.7, 0.7, 7.3], ["otur_kukla", 0.4, 5.9, 20.8, 0.4, 5.2, 22.5],
		["otur_meclis", -8.0, 6.0, 13.0, -10, 5.2, 11], ["meclis_yan", -12.6, 5.9, 9.0, -10, 5.0, 11], ["kukla_yakin", 0.0, 6.4, 25.6, 0.0, 6.0, 28.5],
	],
	"konoha": [
		["kapi_ic", 3.0, 1.7, 6.5, 0, 1.5, 0.0], ["makam_kapi_ic", 0.8, 10.4, 36.5, 0, 10.0, 30.0], ["makam_kapi_ic_yan", 4.0, 10.6, 34.0, -0.5, 10.0, 30.0], ["makam_kapi_dis", 0, 10.8, 25.0, 0, 9.9, 32.0], ["arsiv_kapi", 3.2, 6.3, 25.0, 10, 5.6, 25.6], ["arsiv_ic", 10.6, 6.4, 23.4, 5, 5.4, 26.5],
	],
	"kiri": [
		["k_kapi_ic", 3.5, 1.7, 7.0, 0, 1.4, 0.0], ["k_oda_kapi", 0, 6.8, 15.5, 3.0, 6.0, 24.0], ["k_halka2", 0, 11.2, 3.2, 0, 10.9, 8.0], ["k_masa", 0, 11.0, 38.0, 0, 10.2, 44.0], ["k_pano", 3.0, 1.8, 28.5, 0, 2.2, 33.6], ["k_merd_ust", 0, 11.4, 29.0, 0, 10.4, 34.5], ["k_ofis_kapi", 0, 11.2, 40.0, 0, 10.6, 34.0], ["k_yan_merd", 4.0, 7.0, 12.0, 9.0, 4.8, 24.0], ["k_halka_kapi", 3.0, 11.2, 13.0, 9.0, 10.8, 17.0], ["k_spawn", 0, 3.0, -1.0, 0, 0.5, 6.0], ["giris", 0, 1.7, 1.2, 0, 2.0, 14], ["havuz", -5.0, 2.2, 4.0, 1, 0.2, 11], ["tezgah", -5.0, 1.7, 6.0, -10, 1.0, 8],
		["kiliclar", 7.0, 1.8, 9.5, 12.3, 2.0, 9.5], ["merdiven", -4.5, 2.0, 12.0, -9, 2.5, 20], ["gorev", 0, 1.9, 19.5, 0, 1.0, 28],
		["kat1_avlu", -9.0, 6.6, 6.0, 2, 4.0, 10], ["oinin", -4.0, 6.8, 31.0, -10, 5.5, 26], ["danisman", 4.0, 6.8, 31.0, 10, 5.3, 27],
		["kat2_halka", -10.5, 11.2, 8.0, -14, 10.5, 20], ["bahce", -6.5, 11.4, 11.0, 1, 9.8, 18], ["pencere2", 0, 11.2, 4.5, 0, 11.0, 0],
		["makam_onu", 6.0, 11.2, 29.5, 0, 10.4, 34], ["makam", 0, 11.2, 36.5, 0, 10.0, 48], ["otur_sekreter", -9.0, 1.6, 6.6, -11.1, 0.7, 8.0],
		["otur_kilic", 8.0, 1.5, 7.6, 9.6, 0.7, 9.0], ["pencere", -12.0, 2.0, 17.0, -20, 2.4, 16],
	],
	"kumo": [
		["kapi_ic", 3.0, 1.7, 6.5, 0, 1.5, 0.0], ["giris", 0, 1.7, 1.2, 0, 2.2, 14], ["kaya_salon", -6.0, 2.0, 3.0, 6, 1.5, 20], ["antrenman", 2.0, 1.8, 2.5, 9, 0.8, 7],
		["tezgah", -2.0, 1.7, 3.5, -8, 1.0, 6], ["sarmal", -4.0, 2.4, 10.0, 14, 2.6, 8], ["gorev", 0, 1.9, 16.0, 0, 1.0, 24],
		["dojo", -6.0, 7.2, 10.0, 0, 5.2, 16], ["silah", -5.0, 6.8, 19.0, -12, 6.2, 14], ["savas", 4.0, 7.0, 20.0, 10, 5.6, 15],
		["sarmal2", 6.0, 7.2, 22.0, -12, 7.5, 18], ["salon2", 0, 11.8, 4.5, 0, 10.8, 16], ["kubbe", 0, 11.6, 12.0, 0, 19.0, 16],
		["makam_onu", -5.0, 11.8, 21.0, 2, 10.6, 30], ["makam", 0, 11.8, 34.5, 0, 10.6, 46], ["pencere2", 0, 11.8, 9.0, -14, 12.2, 9],
		["otur_sekreter", -5.2, 1.6, 4.8, -8.9, 0.7, 5.5], ["otur_sofa", -1.0, 11.4, 8.0, -2.6, 10.6, 10.0],
	],
	"iwa": [
		["giris", 0, 1.7, 1.2, 0, 2.6, 16], ["sutunlar", -6.0, 1.8, 4.0, 3, 4.0, 20], ["bahce", 3.5, 2.2, 11.0, 0, 0.3, 17],
		["tezgah", 3.0, 1.7, 3.0, 8.5, 1.0, 6.5], ["merdiven", -9.0, 2.2, 6.0, -14, 2.6, 15], ["gorev", 0, 1.9, 19.0, 0, 1.0, 28],
		["teras", -6.5, 6.8, 5.0, 8, 5.4, 24], ["patlatma", -5.0, 6.8, 22.0, -10, 5.6, 29], ["danisman", 5.0, 6.8, 22.0, 10, 5.4, 28],
		["boslukdan", 0, 6.6, 7.4, 0, 0.5, 17], ["merdiven2", -6.0, 6.8, 22.5, 4, 8.0, 28], ["davul", 0, 11.8, 9.0, 0, 10.6, 28],
		["tavan", 0, 11.0, 17.0, 0, 20.0, 17.5], ["makam", 0, 11.8, 31.5, 0, 10.6, 44], ["otur_sekreter", 6.4, 1.6, 4.4, 9.2, 0.7, 7.3],
		["i_m1_ust", -9.0, 7.2, 14.0, -14.0, 5.2, 19.5], ["i_m2", 11.0, 7.4, 21.0, 2.0, 7.5, 26.0], ["i_m2_ust", -6.0, 11.9, 21.5, 0.0, 10.6, 29.0], ["i_ofis_ic", 0, 11.8, 36.0, 0, 11.0, 29.0], ["i_koridor", -11.0, 6.8, 14.0, 0, 5.6, 28.0], ["otur_patlatma", -6.0, 6.4, 24.0, -7.0, 5.7, 26.1], ["pencere2", 0, 11.8, 12.0, -10, 12.0, 12], ["otur_usta", -1.2, 6.4, 5.0, -3.9, 5.5, 6.3],
	],
}

func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "suna"
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": vid, "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	var pl = main.player
	var door := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["kage", "hokage"] and LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == vid:
			door = it
	if door.is_empty():
		print("TS kapi yok")
		get_tree().quit()
		return
	if OS.get_environment("TOD") != "":
		Game.world.env.time_of_day = float(OS.get_environment("TOD"))
		await _w(1.0)
	pl.global_position = door["pos"] + Vector3(0, 0.3, 0)
	await _w(0.5)
	var t0 := Time.get_ticks_msec()
	await Interiors.inst.enter(door)
	print("TS giris %d ms" % (Time.get_ticks_msec() - t0))
	await _w(2.0)
	var IN = Interiors.inst
	print("TS kisi=%d" % IN.npcs.size())
	var lp: Vector3 = pl.global_position - IN.origin
	print("TS oyuncu yerel x=%.2f y=%.2f d=%.2f" % [lp.x, lp.y, -lp.z])
	if OS.get_environment("FT") != "":   # binanın içinden hızlı yolculuk: oda kapanmalı, oyuncu köyde kalmalı
		main.fast_travel(vid)
		await _w(4.0)
		print("TS FT ic=%s oyuncu y=%.1f zemin=%.1f oda_y=%.1f" % [Interiors.inst.inside, pl.global_position.y, Game.ground_height(pl.global_position.x, pl.global_position.z), IN.origin.y])
		get_tree().quit()
		return
	if OS.get_environment("REACH") != "":   # mantık testi: girişten yürüyerek ulaşılan her yer taranır; her kişi / etkileşim / kapı ulaşılır mı
		await _reach(IN, vid)
		get_tree().quit()
		return
	if OS.get_environment("WALK") != "":   # yol kanıtı: oyuncu kapsülü boyunda sonda girişten makama gerçek fizikle yürür
		await _walk(IN, vid)
		get_tree().quit()
		return
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	IN.room.add_child(cam)
	cam.fov = 70
	pl.visible = false
	var only := OS.get_environment("ONLY")
	for s in SHOTS.get(vid, []):
		if only != "" and not String(s[0]) in only.split(","):
			continue
		cam.global_position = IN.L(s[1], s[2], s[3])
		cam.look_at(IN.L(s[4], s[5], s[6]))
		cam.current = true
		await _w(0.6)
		await main.shot("ts_%s_%s" % [vid, String(s[0])])
	get_tree().quit()


const WALKS := {
	"kiri": [[5, 0, 4.8], [5, 0, 16], [5, 0, 25.2], [9, 0, 25.2], [9, 4.8, 13.3], [6, 4.8, 13.4], [6, 4.8, 16], [0, 4.8, 20], [4.5, 4.8, 22.5], [4.5, 4.8, 26.5], [4.5, 4.8, 22.5],
		[-4.5, 4.8, 22.5], [-4.5, 4.8, 26.5], [-4.5, 4.8, 22.5], [0, 4.8, 22.5], [0, 9.6, 32.7], [3.5, 9.6, 32.7], [0, 9.6, 32.9], [0, 9.6, 36.5]],
	"iwa": [[-4, 0, 7.6], [-9.5, 0, 9.6], [-12.5, 0, 8.4], [-14, 0, 8.6], [-14, 5, 19.3], [-13.2, 5, 19.9], [-10.8, 5, 19.3], [-5.5, 5, 26.5], [-3, 5, 28.3], [4, 5, 28.2],
		[8.4, 5, 27.6], [8.2, 5, 26], [-2.5, 10, 26], [-3.3, 10, 28.2], [0, 10, 28.3], [0, 10, 31.5]],
}


func _walk(IN, vid: String) -> void:
	var pr := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	pr.add_child(cs)
	pr.collision_layer = 0
	pr.collision_mask = 1
	pr.floor_snap_length = 0.4
	IN.room.add_child(pr)
	pr.global_position = IN.origin + Vector3(0, 0.1, -4.5)
	var ok := true
	for wp in WALKS.get(vid, []):
		var tgt: Vector3 = IN.L(wp[0], wp[1], wp[2])
		var t := 0.0
		var hit := false
		while t < 14.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			var dv: Vector3 = tgt - pr.global_position
			if Vector2(dv.x, dv.z).length() < 0.45 and absf(dv.y) < 0.9:
				hit = true
				break
			var h := Vector3(dv.x, 0, dv.z).normalized() * 5.0
			pr.velocity = Vector3(h.x, pr.velocity.y - 20.0 / 60.0, h.z)
			pr.move_and_slide()
		var lp: Vector3 = pr.global_position - IN.origin
		print("TW %s hedef (%.1f, %.1f, %.1f) -> %s | sonda (%.1f, %.1f, %.1f) %.1f sn" % [vid, wp[0], wp[1], wp[2], "VARDI" if hit else "TAKILDI", lp.x, lp.y, -lp.z, t])
		if not hit:
			for i in pr.get_slide_collision_count():
				var c := pr.get_slide_collision(i)
				var sh = c.get_collider_shape()
				var sp: Vector3 = (sh.global_position - IN.origin) if sh else Vector3.ZERO
				print("TW   carpti: normal %s | sekil merkez (%.2f, %.2f, %.2f) boyut %s" % [str(c.get_normal().snapped(Vector3.ONE * 0.01)), sp.x, sp.y, -sp.z, str(sh.shape.size) if sh and sh.shape is BoxShape3D else "?"])
			ok = false
			break
	print("TW %s SONUC: %s" % [vid, "makama kadar yuruyor" if ok else "YOL KAPALI"])


## Erişim taraması: oyuncu ölçüsünde kapsül (yarıçap 0.35, boy 1.7, eğim 50°, yapışma 0.5 — Player ile aynı) girişten başlar,
## 0.5 m ızgarada dört yöne gerçek move_and_slide ile yürümeyi dener (zıplama yok). Sonra kuledeki her kişi ve etkileşim noktası için
## "yanına yürünebiliyor mu" yazar. Ulaşılamayan = girilemeyen oda / kapalı merdiven / eşik.
func _reach(IN, vid: String) -> void:
	var pr := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	pr.add_child(cs)
	pr.collision_layer = 0
	pr.collision_mask = 1
	pr.floor_snap_length = 0.5
	pr.floor_max_angle = deg_to_rad(50)
	IN.room.add_child(pr)
	var start: Vector3 = main.player.global_position
	var seen := {}
	var nodes: Array = [start]
	var queue: Array = [start]
	seen[_rk(start - IN.origin)] = true
	var t0 := Time.get_ticks_msec()
	var n_it := 0
	await get_tree().physics_frame   # move_and_slide fizik karesinde sabit adım kullanır
	while not queue.is_empty() and nodes.size() < 60000:
		var p: Vector3 = queue.pop_back()
		for dir in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			pr.global_position = p
			pr.velocity = Vector3.ZERO
			for i in 9:   # fizik karesinde koşar (adım 1/60 sn = 8 cm): 0.45 m ilerleyince dur
				pr.velocity = Vector3(dir.x * 5.0, pr.velocity.y - 0.33, dir.z * 5.0)
				pr.move_and_slide()
				if Vector2(pr.global_position.x - p.x, pr.global_position.z - p.z).length() >= 0.45:
					break
			var q: Vector3 = pr.global_position
			var moved := Vector2(q.x - p.x, q.z - p.z)
			if moved.dot(Vector2(dir.x, dir.z)) < 0.3 or absf(q.y - p.y) > 0.7 or not pr.is_on_floor():
				if OS.get_environment("RDBG") != "":
					var v2 := OS.get_environment("RDBG").split_floats(",")
					var lq: Vector3 = p - IN.origin
					if absf(lq.x - v2[0]) < 2.0 and absf(lq.y - v2[1]) < 1.2 and absf(-lq.z - v2[2]) < 2.5:
						print("TRJ p(%.2f,%.2f,%.2f) dir %s -> q(%.2f,%.2f,%.2f) ilerleme %.2f dy %.2f zemin %s" % [lq.x, lq.y, -lq.z, str(dir), q.x - IN.origin.x, q.y - IN.origin.y, -(q.z - IN.origin.z), moved.dot(Vector2(dir.x, dir.z)), q.y - p.y, str(pr.is_on_floor())])
				continue   # duvar / eşik / boşluğa düşüş: geçiş sayılmaz
			var k := _rk(q - IN.origin)
			if OS.get_environment("RDBG2") != "":
				var lq2: Vector3 = p - IN.origin
				if lq2.y > 8.75 and lq2.y < 9.6 and dir.x > 0.5:
					print("TRK p(%.2f,%.2f,%.2f) dir %s -> q(%.2f,%.2f,%.2f) anahtar %s gorulmus %s" % [lq2.x, lq2.y, -lq2.z, str(dir), q.x - IN.origin.x, q.y - IN.origin.y, -(q.z - IN.origin.z), str(k), str(seen.has(k))])
			if seen.has(k):
				continue
			seen[k] = true
			nodes.append(q)
			queue.append(q)
		n_it += 1
		if n_it % 400 == 0:
			await get_tree().physics_frame
	if OS.get_environment("PROBE") != "":   # PROBE="x,y,d,dx,dd": yerel noktadan (dx, dd) yönüne yürü, çarptığı şekilleri yaz
		var v := OS.get_environment("PROBE").split_floats(",")
		pr.global_position = IN.L(v[0], v[1], v[2])
		pr.velocity = Vector3.ZERO
		var dir2 := Vector3(v[3], 0, -v[4]).normalized()
		for i in 60:
			pr.velocity = Vector3(dir2.x * 5.0, pr.velocity.y - 0.33, dir2.z * 5.0)
			pr.move_and_slide()
			if i % 6 == 5 or i == 0:
				var l2: Vector3 = pr.global_position - IN.origin
				var txt := ""
				for ci in pr.get_slide_collision_count():
					var c := pr.get_slide_collision(ci)
					var sh = c.get_collider_shape()
					var sp: Vector3 = (sh.global_position - IN.origin) if sh else Vector3.ZERO
					txt += " | n%s merkez(%.1f,%.1f,%.1f) %s" % [str(c.get_normal().snapped(Vector3.ONE * 0.01)), sp.x, sp.y, -sp.z, str(sh.shape.size) if sh and sh.shape is BoxShape3D else (sh.shape.get_class() if sh else "?")]
				print("TP i%d (%.2f, %.2f, %.2f)%s" % [i, l2.x, l2.y, -l2.z, txt])
		get_tree().quit()
		return
	if OS.get_environment("REACH") == "dbg":
		var p0: Vector3 = IN.L(9.0, 0.05, 24.6)
		for dir in [Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			pr.global_position = p0
			pr.velocity = Vector3.ZERO
			for i in 14:
				pr.velocity = Vector3(dir.x * 5.0, pr.velocity.y - 0.33, dir.z * 5.0)
				pr.move_and_slide()
				var l: Vector3 = pr.global_position - IN.origin
				print("TRD dir %s i%d (%.2f, %.2f, %.2f) zemin %s vy %.2f" % [str(dir), i, l.x, l.y, -l.z, str(pr.is_on_floor()), pr.velocity.y])
	var by_floor := {}
	for nd in nodes:
		var fl := int(round((nd.y - IN.origin.y) / 4.0))
		by_floor[fl] = int(by_floor.get(fl, 0)) + 1
	print("TR %s taranan nokta %d (%d ms) kat dagilimi %s" % [vid, nodes.size(), Time.get_ticks_msec() - t0, str(by_floor)])
	if OS.get_environment("MAP") != "":   # kat haritası (yerel x -18..18 sütun, d 0..40 satır; # = yürünen)
		var mf := int(OS.get_environment("MAP"))
		var cells := {}
		for nd in nodes:
			var l: Vector3 = nd - IN.origin
			if int(round(l.y / 4.0)) == mf:
				cells[Vector2i(roundi(l.x), roundi(-l.z))] = true
		for dz in range(0, 41):
			var line := ""
			for xx in range(-18, 19):
				line += "#" if cells.has(Vector2i(xx, dz)) else "."
			print("TM d%02d %s" % [dz, line])
	var bad := 0
	var tot := 0
	var tg: Array = []
	for n in IN.npcs:
		if is_instance_valid(n):
			tg.append([String(n.get("display")) if n.get("display") != null else String(n.name), n.global_position, 2.3])
	for it in IN.items:
		tg.append(["[" + String(it.get("kind", "?")) + "] " + String(it.get("label", "")).left(40), it["pos"], maxf(1.2, float(it.get("radius", 1.5)))])
	for t in tg:
		tot += 1
		var best := 999.0
		for nd in nodes:
			if absf(nd.y - (t[1] as Vector3).y) < 1.3:
				best = minf(best, Vector2(nd.x - t[1].x, nd.z - t[1].z).length())
		var lp: Vector3 = (t[1] as Vector3) - IN.origin
		if best > float(t[2]):
			bad += 1
			print("TR   ULASILAMIYOR: %s @ (%.1f, %.1f, %.1f) en yakin %.1f m" % [t[0], lp.x, lp.y, -lp.z, best])
	print("TR %s SONUC: %d hedefin %d tanesine ulasilamiyor" % [vid, tot, bad])


func _rk(lp: Vector3) -> Vector3i:
	return Vector3i(roundi(lp.x / 0.4), roundi(lp.y / 1.2), roundi(lp.z / 0.4))   # hücre adımdan (0.45 m) küçük olmalı: eşitken aynı hücrede takılıyordu
