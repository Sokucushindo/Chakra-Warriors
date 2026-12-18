extends Node3D
## Yol trafiği: oyuncunun çevresindeki yollarda yürüyen yolcular, tüccar kervanları (öküz arabası), hacılar, devriyeler.
## Gruplar yol çoklu çizgisini izler; uzaklaşınca silinir. [F] ile konuşulur.

const MAX_GROUPS := 7
const SPAWN_MIN := 260.0
const SPAWN_MAX := 750.0
const DESPAWN := 1100.0

var _t := 0.0


func _process(dt: float) -> void:
	if Game.player == null:
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 1.2
	var p = Game.player_anchor()   # Kamui boyutunda: bıraktığı yere göre
	for g in get_children():
		if g.global_position.distance_to(p) > DESPAWN or g.done:
			g.queue_free()
	if get_child_count() >= MAX_GROUPS:
		return
	var m = Vector2(p.x, -p.z)
	var segs = Game.road_segments_near(m, SPAWN_MAX)
	segs.shuffle()
	for e in segs:
		var rl: Dictionary = Game.roads[e.x]
		if rl["kind"] != "road":
			continue
		var pts: PackedVector2Array = rl["pts"]
		var a: Vector2 = pts[e.y]
		var b: Vector2 = pts[e.y + 1]
		var t = randf()
		var q = a.lerp(b, t)
		var d = q.distance_to(m)
		if d < SPAWN_MIN or d > SPAWN_MAX:
			continue
		# köy içinde doğma
		var inside = false
		for v in Game.world_info["villages"]:
			if q.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) + 120.0:
				inside = true
		if inside:
			continue
		var kind0: String = ["yolcu", "yolcu", "kervan", "hacı", "kervan", "ninja"][randi() % 6]
		if kind0 != "ninja" and TravelGroup.wet(q):
			continue   # köprüsüz suyun üstünde sivil doğmaz (Son Vadi nehri)
		var g = TravelGroup.new()
		g.road = e.x
		g.seg = e.y
		g.t = t
		g.dir = 1 if randf() < 0.5 else -1
		g.kind = kind0
		add_child(g)
		return


class TravelGroup extends Node3D:
	const LINES := {
		"yolcu": ["Bir sonraki köye daha çok var mı? Ayaklarım şişti.", "Yolda haydut görürsen hemen kaç, kahramanlık yapma.", "Bu yolda eski bir han vardı, yemekleri efsaneydi."],
		"kervan": ["İpek ve baharat taşıyoruz. Sınır karakolları yine vergi istedi...", "Ninja koruması tutmak pahalı ama haydutlar daha pahalı.", "Kum Ülkesi'ne kadar gideceğiz, su matarası unutma!"],
		"hacı": ["Tepe tapınağına adak götürüyorum. Yol uzun ama kalp hafif.", "Atalar yolu gösterir evlat."],
		"ninja": ["Görevdeyim, oyalanamam.", "Sınırda tuhaf hareketler var, dikkatli ol."],
	}
	var road := 0
	var seg := 0
	var t := 0.0
	var dir := 1
	var kind := "yolcu"
	var speed := 1.5
	var members: Array = []   # [node, geri mesafe, yanal ofset, insan mı]
	var done := false
	var display := "Yolcu"
	var vid := "konoha"       # ninja kafilesinin köyü (üniforması ve sadakati)
	var looks: Array = []     # üyelerin görünüşü: saldırıya geçince aynı kişi olarak dövüşür
	var _see_t := 0.0

	func _ready() -> void:
		add_to_group("talkers")
		vid = LazyFx.g("Outfits").village_near(Game.from_map(_at(0.0)[0]))
		var n = 1
		match kind:
			"yolcu":
				n = randi_range(1, 2)
				display = "Yolcu"
			"kervan":
				n = 2
				display = "Tüccar"
				speed = 1.2
				_add_ox_cart()
			"hacı":
				n = randi_range(2, 4)
				display = "Hacı"
				speed = 1.1
			"ninja":
				n = randi_range(2, 3)
				display = "Gezgin Ninja"
				speed = 4.2
		for i in n:
			var lki = _look(i)
			await CharacterModel.ready_turn(self, lki)   # yüzü / saçı arka planda hazırlanır, üyeler ayrı karelerde kurulur (donma olmasın)
			if not is_inside_tree():
				return
			var cm = await CharacterModel.staged_model(self, lki)   # model aşama aşama, sahne dışında kurulur
			if not is_inside_tree():
				return
			if cm == null:
				cm = CharacterModel.new()
				add_child(cm)
				cm.setup(lki)
			else:
				add_child(cm)
			cm.play("run" if kind == "ninja" else "walk", 0.0)
			members.append([cm, 2.0 + i * 1.8 + (6.0 if kind == "kervan" else 0.0), randf_range(-1.2, 1.2), true])
		_place()

	func _look(i: int) -> Dictionary:
		var tops = [Color(0.5, 0.6, 0.45), Color(0.6, 0.35, 0.3), Color(0.8, 0.75, 0.55), Color(0.4, 0.45, 0.6), Color(0.55, 0.42, 0.3)]
		var lk = {"gender": ["m", "f"].pick_random(), "top": tops.pick_random(), "pants": Color(0.35, 0.3, 0.28), "band": null,
			"hair_style": ["kısa", "uzun", "atkuyruğu", "kase"].pick_random(), "hair": Color(0.15, 0.1, 0.08), "pants_style": "sivil",
			"sandal": Color(0.35, 0.25, 0.15), "age": "adult", "beard": randf() < 0.3}
		match kind:
			"hacı":
				lk.merge({"top": Color(0.92, 0.9, 0.85), "pants": Color(0.92, 0.9, 0.85), "hair": Color(0.7, 0.7, 0.72)}, true)
			"ninja":
				lk.merge({"vest": Color(0.38, 0.48, 0.28), "top": Color(0.18, 0.22, 0.3), "pants": Color(0.18, 0.22, 0.3), "pants_style": "ninja",
					"band": Color(0.15, 0.22, 0.55), "top_style": "uzun", "weapon_r": "kunai"}, true)
		lk["top2"] = Color(lk["top"]).darkened(0.2)
		# yol kalabalığı: hacılar keşiş, ninja kafilesi köy üniforması, kervan tüccar/gezgin/çiftçi kıyafeti
		var oa: String = {"hacı": "monk", "ninja": "chunin"}.get(kind, ["traveler", "merchant", "farmer", "traveler"][i % 4])
		lk.merge(LazyFx.g("Outfits").roll(oa, vid), true)
		if kind == "ninja":
			looks.append(lk.duplicate(true))
		lk["npc"] = true   # saç tutamı donması önlemi (köylülerle aynı)
		lk["npc_strict"] = true
		return lk

	func _add_ox_cart() -> void:
		var od: Dictionary = LazyFx.g("TownAnimals").ox()   # detaylı yük öküzü (boynuz, hörgüç, boyunduruk, sırt örtüsü)
		var ox: Node3D = od["root"]
		ox.set_meta("legs", od["legs"])
		add_child(ox)
		members.append([ox, 0.0, 0.0, false])
		var cart = MeshInstance3D.new()
		var cb = MB.new()
		var wood = Color(0.52, 0.38, 0.24)
		cb.add("box", Vector3(0, 1.1, 0), Vector3(2.0, 0.25, 3.2), wood)
		cb.add("box", Vector3(0, 1.7, 0.2), Vector3(1.8, 1.0, 2.4), Color(0.78, 0.7, 0.52))
		cb.add("sphere", Vector3(0, 2.3, 0.2), Vector3(1.6, 0.6, 2.2), Color(0.85, 0.82, 0.72), Vector3.ZERO, 8)
		for sx in [-1.0, 1.0]:
			cb.add("cyl", Vector3(1.05 * sx, 0.7, 0), Vector3(1.4, 0.15, 1.4), wood.darkened(0.3), Vector3(0, 0, 90), 10)
		cb.add("box", Vector3(0, 0.95, -2.3), Vector3(0.12, 0.12, 1.8), wood)
		cart.mesh = cb.build(LazyFx.g("Props").toon())
		add_child(cart)
		members.append([cart, 3.6, 0.0, false])

	func talk() -> void:
		if _hunts_rogue():   # kaçak yanına gelip konuşmaya kalktı: konuşma yok, saldırır
			_engage()
			return
		var pool: Array = LINES.get(kind, LINES["yolcu"])
		Hud.dialog(display, pool.pick_random(), [])

	## Ninja kafilesi kaçağı tanır mı (köyü kaçakları yasaklamış, kılık değiştirmemiş, af görevi o köyden değil)
	func _hunts_rogue() -> bool:
		if kind != "ninja" or done or members.is_empty() or Game.player == null or not Orgs.is_rogue() or Buffs.has("henge"):
			return false
		if not vid in Orgs.ROGUE_BANNED or Orgs.welcome(vid):
			return false
		return not (Orgs._pardon_active() and vid == String(Orgs.flags().get("rogue_from", "")))

	## Kaçağı görüyor mu: köy ninjasıyla aynı görüş (24 m, gece ve gizlilik ustalığı kısaltır), önü açık ve yüzü dönük
	func _sees_rogue() -> bool:
		var pl = Game.player
		var tod = Game.world.get_time_of_day() if Game.world else 0.5
		var night = tod < 0.22 or tod > 0.8
		var st_k: float = LazyFx.g("Stats").skill(Game.profile, "stealth")
		var reach = 24.0 * (0.65 if night else 1.0) * maxf(0.55, 1.0 - st_k * 0.5)
		var space = pl.get_world_3d().direct_space_state
		for mem in members:
			if not mem[3] or not is_instance_valid(mem[0]):
				continue
			var n: Node3D = mem[0]
			var d: Vector3 = pl.global_position - n.global_position
			if d.length() > reach:
				continue
			var fd := Vector3(-sin(n.rotation.y), 0, -cos(n.rotation.y))
			if d.length() > 6.0 and Vector2(fd.x, fd.z).dot(Vector2(d.x, d.z).normalized()) < 0.1:
				continue   # arkası dönük (yanına sokulursan yine fark eder)
			var q = PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 1.5, pl.global_position + Vector3.UP * 1.2, 1)
			if space.intersect_ray(q).is_empty():
				return true
		return false

	## Kafile dövüşe girer: her üye aynı görünüşle, köyünün chūnin gücünde gerçek bir savaşçı olur (köy muhafızlarıyla aynı eğri)
	func _engage() -> void:
		done = true
		var i = 0
		for mem in members:
			if not mem[3] or not is_instance_valid(mem[0]):
				continue
			var at: Vector3 = mem[0].global_position
			var a: Dictionary = Orgs._village_arch(vid, i)
			if i < looks.size():
				a["look"] = (looks[i] as Dictionary).duplicate(true)
				a["look"]["village"] = vid
			a["respawn"] = false
			a["name"] = "%s Chūnin" % String(Game.village(vid).get("name", vid))
			LazyFx.g("Stats").npc_ninja(a, randi_range(35, 55) + Orgs.rogue_rank() * 3, 1.0)
			var e = Enemy.new()
			e.setup(a)
			e.set_meta("faction", vid)
			get_tree().current_scene.add_child(e)
			e.global_position = at
			e.home = at
			if i == 0:
				Combat.popup_text(at + Vector3.UP * 2.3, "Kaçak! Durdurun onu!", Color(1, 0.4, 0.35))
			mem[0].visible = false
			i += 1

	## yol üzerinde s mesafe geri -> dünya konumu ve yön
	func _at(back: float) -> Array:
		var pts: PackedVector2Array = Game.roads[road]["pts"]
		var si = seg
		var tt = t
		var rem = back
		while rem > 0.0:
			var a: Vector2 = pts[si]
			var b: Vector2 = pts[si + 1]
			var L = maxf(a.distance_to(b), 0.01)
			var avail = (tt * L) if dir > 0 else ((1.0 - tt) * L)
			if rem <= avail:
				tt -= rem / L * dir
				rem = 0.0
			else:
				rem -= avail
				if dir > 0:
					si -= 1
					tt = 1.0
				else:
					si += 1
					tt = 0.0
				if si < 0 or si >= pts.size() - 1:
					si = clampi(si, 0, pts.size() - 2)
					break
		var a2: Vector2 = pts[si]
		var b2: Vector2 = pts[si + 1]
		var q = a2.lerp(b2, clampf(tt, 0.0, 1.0))
		var fwd = (b2 - a2).normalized() * dir
		# merdiven parçası (Game._hokage_stair_roads "ys"): basamak yüksekliği; uçlarından biri merdiven değilse zemine iner
		var yv = NAN
		var ys = Game.roads[road].get("ys")
		if ys is Array and si + 1 < ys.size():
			var y0 = float(ys[si]); var y1 = float(ys[si + 1])
			if not is_nan(y0) and not is_nan(y1):
				yv = lerpf(y0, y1, clampf(tt, 0.0, 1.0))
		return [q, fwd, yv]

	## Köprüsüz su mu (Son Vadi nehri vb.): yalnız ninja kafilesi chakrayla suyun üstünde yürür; tüccar, öküz arabası, yolcu, hacı yürüyemez
	## (Discord 2026-12-06: Son Vadi'de kervan suyun üstünde yürüyordu)
	static func wet(m: Vector2) -> bool:
		var th: float = Game.terrain_height(m.x, -m.y)
		if Roadside.deck_y(m) > th + 0.3:
			return false
		return Game.water_level(m.x, -m.y, th) > th + 0.3

	## Deniz/göl köprüsündeyse güverteye çık (su altından yürümesin)
	func _onto_deck(m: Vector2, w: Vector3) -> Vector3:
		var dy = Roadside.deck_y(m)
		if dy > w.y:
			w.y = dy
		# köprüsüz su (Sonun Vadisi nehri vb.): suyun üstünden geçer, dipten yürümez
		var wl = Game.water_level(w.x, w.z, w.y)
		if wl > w.y:
			w.y = wl
		return w

	func _place() -> void:
		var head = _at(0.0)
		global_position = _onto_deck(head[0], Game.from_map(head[0]))
		for mem in members:
			var r = _at(mem[1])
			var q: Vector2 = r[0]
			var f: Vector2 = r[1]
			var side = Vector2(f.y, -f.x) * mem[2]
			var w = _onto_deck(q + side, Game.from_map(q + side))
			if not is_nan(float(r[2])):
				w = Game.from_map(q, maxf(float(r[2]), Game.terrain_height(q.x, -q.y)))   # merdivende: basamak üstünde, yan yana değil arka arkaya
			mem[0].global_position = w
			mem[0].rotation.y = atan2(-f.x, f.y)
			if mem[0].has_meta("legs"):   # öküz: adımlar (model yönü kediyle aynı: ek 180° dönüş arabaya bakmasına yol açıyordu)
				var ph = Time.get_ticks_msec() * 0.006
				var lg: Array = mem[0].get_meta("legs")
				for i in lg.size():
					(lg[i] as Node3D).rotation.x = sin(ph + (PI if i in [1, 2] else 0.0)) * 0.35

	func _process(dt: float) -> void:
		if Game.paused:
			return
		if kind == "ninja":
			_see_t -= dt
			if _see_t <= 0.0:
				_see_t = 0.4
				if _hunts_rogue() and _sees_rogue():
					_engage()
					return
		if done:
			return
		if Game.player and global_position.distance_to(Game.player.global_position) < 4.0:
			for mem in members:
				if mem[3]:
					mem[0].play("idle", 0.3)
			return
		for mem in members:
			if mem[3]:
				mem[0].play("run" if kind == "ninja" else "walk", 0.3)
		var pts: PackedVector2Array = Game.roads[road]["pts"]
		var L = maxf(pts[seg].distance_to(pts[seg + 1]), 0.01)
		if kind != "ninja":
			var hd: Array = _at(0.0)
			if wet((hd[0] as Vector2) + (hd[1] as Vector2) * 4.0):
				# kıyıda durur; oyuncu görmüyorsa geri döner gider (yolun bu ucu köprüsüz nehre çıkıyor)
				for mem in members:
					if mem[3]:
						mem[0].play("idle", 0.3)
				if Game.player == null or global_position.distance_to(Game.player.global_position) > 70.0:
					done = true
				return
		t += speed * dt / L * dir
		if t > 1.0:
			if seg + 1 >= pts.size() - 1:
				done = true
				return
			seg += 1
			t = 0.0
		elif t < 0.0:
			if seg - 1 < 0:
				done = true
				return
			seg -= 1
			t = 1.0
		_place()
