extends RefCounted
## YETİM YOLU (2026-12-03 kullanıcı: "yetim oynanışını oyuna yedir, oyuncu sıkılmasın"). Ame savaş yetimi kökeni (Progress.orphan_setup)
## akademi zincirinin yerine kanon çocukluğu oynar (Narutopedia: Nagato — anne babası savaşta öldü, iki yetimle aç gezdi, yiyecek
## çaldılar, savaş alanlarında yaşadılar; gezgin bir Sannin onları yanına alıp üç yıl eğitti, beş doğayı öğrendi; sonra arkadaşı
## barış için örgüt kurdu). Kanon karakter yok: gezgin hoca kendi adıyla.
##  1) HAYATTA KALMA: Ame dışındaki harabe barınak [F] -> iş seç. İşler gerçek olay akışı:
##     · Pazardan yiyecek çal (dükkânın yanında [F]; yakındaki gözler + gündüz = görülme ihtimali; görülürsen muhafız kovalar,
##       60 m uzaklaşırsan kurtulursun, yakalanırsan dayak + yiyecek gider)
##     · Savaş alanını topla (köyün uzağında ceset / kırık silah alanı; üç ganimet; başıboş askerler olabilir)
##     · Barınağı haydutlardan koru (gerçek haydutlar barınağa gelir)
##  2) GEZGİN SENNİN: JOBS_NEED iş bitince barınakta gezgin bir sennin belirir; Rinnegan'ı görür, üçünü yanına alır. Üç ders:
##     atış (yalnız atışla düşen kuklalar), beş doğa (Rinnegan: beş temel doğa açılır + her doğadan bir temel teknik),
##     idman dövüşü (dostça; %25 cana inen kaybeder, kaybetmek de ders).
##  3) AYRILIK: hoca gider, turuncu saçlı arkadaş barış örgütü kurma kararını söyler; serbest oyun (sonrası WorldAkatsuki: 18 yaş pusu...)
const JOBS_NEED := 4
const RM = preload("res://scripts/world/road_map.gd")
const SENNIN := "Gezgin Sennin Tōru"
const LESSON_GAP := 90.0   # dersler arası gerçek sn (her ders bir "mevsim")

static var _shelter: Node3D = null
static var _scene: Node3D = null      # o anki işin dünya düğümü (savaş alanı / ders kuklaları)
static var _nodes: Array = []         # o anki işin dövüşçüleri
static var _sennin: Node = null
static var _t := 0.0
static var force_seen := false   # yalnız test


static func L():
	return LazyFx.g("Lang")


static func D() -> Dictionary:
	if Game.profile.is_empty():
		return {}
	if not Game.profile.has("orphan_path") or not Game.profile["orphan_path"] is Dictionary:
		Game.profile["orphan_path"] = {}
	return Game.profile["orphan_path"]


static func active() -> bool:
	return not Game.profile.is_empty() and bool(Game.profile.get("orphan_start", false)) and String(D().get("stage", "")) in ["survive", "sennin"]


static func start() -> void:
	var d := D()
	d["stage"] = "survive"
	d["jobs"] = 0
	Game.profile["story"] = LazyFx.g("Journal").FREE   # akademi zinciri yok: yetim okula gitmez
	var sp := shelter_pos()
	Game.profile["waypoint"] = [sp.x, sp.y, sp.z, L().t("Barınak")]
	Game.profile["track"] = "waypoint"


static func shelter_pos() -> Vector3:
	var d := D()
	if not d.has("shelter"):
		var v: Dictionary = Game.village("ame")
		var r := float(v.get("r", 400.0))
		var q = Missions._poi(["ruin", "camp", "hamlet"], [float(v.get("x", 0)), float(v.get("y", 0))], r + 700.0)
		if q == null or Vector2(q[0], q[1]).distance_to(Vector2(float(v["x"]), float(v["y"]))) < r + 120.0:
			q = Missions._spot("ame", r + 160.0, r + 320.0)
		d["shelter"] = [float(q[0]), float(q[1])]
	var w := Game.from_map(Vector2(float(d["shelter"][0]), float(d["shelter"][1])))
	w = Missions.open_ground(w, 20.0)
	w.y = Game.ground_height(w.x, w.z)
	return w


static func objective() -> String:
	var d := D()
	var job: Dictionary = d.get("job", {})
	if String(d.get("stage", "")) == "sennin":
		var ln := int(d.get("lesson", 0))
		if not job.is_empty():
			return _job_text(job)
		if Time.get_unix_time_from_system() < float(d.get("next_lesson", 0.0)) and ln > 0:
			return L().t("Yetim Yolu: dersi sindir; hoca barınakta yeni dersi hazırlıyor. (Ders %d/3)") % ln
		return L().t("Yetim Yolu: barınağa dön, %s seni bekliyor. (Ders %d/3)") % [L().t(SENNIN), ln]
	if not job.is_empty():
		return _job_text(job)
	return L().t("Yetim Yolu: barınağa dön [F], hayatta kalmak için bir iş seç. (%d/%d)") % [int(d.get("jobs", 0)), JOBS_NEED]


static func _job_text(job: Dictionary) -> String:
	match String(job.get("kind", "")):
		"steal":
			if job.get("seen", false):
				return L().t("Görüldün! Muhafızdan kaç: dükkândan 60 m uzaklaş.")
			return L().t("Ame pazarına git, fırıncı tezgâhında [F] ile yiyecek kap. Gözlerden uzak dur; gece daha kolay.")
		"scavenge":
			return L().t("Savaş alanına git, cesetlerin arasında işe yarar şey topla (%d/3).") % int(job.get("got", 0))
		"protect":
			return L().t("Haydutlar barınağa geliyor! Arkadaşlarını koru.")
		"lesson1":
			return L().t("Ders 1: kuklaları yalnız atışla düşür [R] (%d/3).") % int(job.get("got", 0))
		"lesson3":
			return L().t("Ders 3: hocanla idman dövüşü (%25 cana inen kaybeder).")
	return ""


## Hedef okunun gösterdiği gerçek nesne (hikâye hedefi): adımın şu an yapılacak işi — kalkmamış kukla, aranacak çanta, tezgâh,
## haydut, hoca; iş yoksa barınak. Kayıtta tutulmaz, her an yeniden hesaplanır (2026-12-06 Discord: oyunu kapatıp açınca ok çıkmıyordu:
## ok yalnız bir kez konan işarete bağlıydı, varınca / yükleyince siliniyordu)
static func target() -> Dictionary:
	if not active() or Game.player == null:
		return {}
	var d := D()
	var job: Dictionary = d.get("job", {})
	var pp: Vector3 = Game.player.global_position
	var near := func(kinds: Array):
		var best = null
		var bd := 1e18
		for it in Interact.items:
			if String(it.get("kind", "")) in kinds:
				var q: Vector3 = it["pos"]
				if pp.distance_squared_to(q) < bd:
					bd = pp.distance_squared_to(q)
					best = q
		return best
	match String(job.get("kind", "")):
		"steal":
			if job.get("seen", false):
				return {}
			var st = near.call(["orphan_steal"])
			if st == null and job.has("at"):
				st = Vector3(float(job["at"][0]), float(job["at"][1]), float(job["at"][2]))
			if st != null:
				return {"pos": st, "name": L().t("Fırıncı tezgâhı")}
		"scavenge":
			var lt = near.call(["orphan_loot"])
			if lt == null and job.has("at"):
				lt = Vector3(float(job["at"][0]), float(job["at"][1]), float(job["at"][2]))
			if lt != null:
				return {"pos": lt, "name": L().t("Savaş alanı")}
		"protect":
			for e in _nodes:
				if is_instance_valid(e) and not e.is_dead():
					return {"pos": (e as Node3D).global_position, "name": L().t("Haydutlar")}
		"lesson1":
			if is_instance_valid(_scene):
				for c in _scene.get_children():
					if not c.has_meta("downed"):
						return {"pos": (c as Node3D).global_position, "name": L().t("Kukla")}
		"lesson3":
			if is_instance_valid(_sennin):
				return {"pos": (_sennin as Node3D).global_position, "name": L().t(SENNIN)}
	if String(d.get("stage", "")) == "sennin" and is_instance_valid(_sennin) and job.is_empty():
		return {"pos": (_sennin as Node3D).global_position, "name": L().t(SENNIN)}
	return {"pos": shelter_pos(), "name": L().t("Barınak")}


static func _waypoint(at: Vector3, label: String) -> void:
	Game.profile["waypoint"] = [at.x, at.y, at.z, label]
	Game.profile["track"] = "waypoint"
	Hud.objective_changed()


# ------------------------------------------------------------------ barınak
static func _ensure_shelter() -> void:
	var pl = Game.player
	if pl == null or not is_instance_valid(pl) or Game.world == null:
		return
	var sp := shelter_pos()
	var far: bool = pl.global_position.distance_to(sp) > 450.0
	if far:
		if is_instance_valid(_shelter):
			_shelter.queue_free()
			_shelter = null
		return
	if is_instance_valid(_shelter):
		return
	var root := Node3D.new()
	pl.get_tree().current_scene.add_child(root)
	root.global_position = sp
	var b := MB.new()
	var CK = LazyFx.g("CampKit")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sp.x * 7.0 + sp.z)
	# yıkık ev: iki ayakta kalan duvar parçası, çökük kiriş, üstüne gerilmiş yamalı branda (yağmur), içeride üç yatak (saman + battaniye)
	# taş taş örülmüş, üstü kırık iki duvar (L) + yarım kalmış üçüncü duvar; her taş ayrı, sıra sıra kaydırmalı
	var walls := [[Vector3(-2.7, 0, -2.3), Vector3(-2.7, 0, 2.6), 2.6], [Vector3(-2.7, 0, -2.3), Vector3(2.4, 0, -2.3), 2.1], [Vector3(2.4, 0, -2.3), Vector3(2.4, 0, -0.2), 1.1]]
	var cols: Array = []
	for w in walls:
		var a0: Vector3 = w[0]
		var a1: Vector3 = w[1]
		var ln: float = a0.distance_to(a1)
		var dir: Vector3 = (a1 - a0).normalized()
		var yaw := rad_to_deg(atan2(dir.x, dir.z)) + 90.0
		var rows := int(float(w[2]) / 0.32)
		var top_min := float(w[2])
		for r in rows:
			var off := 0.0 if r % 2 == 0 else 0.3
			var u := -off
			while u < ln:
				var bl := minf(rng.randf_range(0.5, 0.7), ln - maxf(u, 0.0))
				var cu := maxf(u, 0.0) + bl * 0.5
				# kırık üst: duvarın sonuna doğru taşlar eksilir (yıkılmış köşe)
				var broken_h: float = float(w[2]) * (1.0 - 0.75 * smoothstep(0.35, 1.0, cu / ln)) + rng.randf_range(-0.3, 0.2)
				if r * 0.32 > broken_h:
					u += bl
					continue
				var tone := rng.randf_range(-0.06, 0.05)
				b.add("box", a0 + dir * cu + Vector3(rng.randf_range(-0.02, 0.02), r * 0.32 + 0.15, 0), Vector3(bl - 0.04, 0.29, 0.36 + rng.randf_range(-0.03, 0.03)),
					Color(0.44 + tone, 0.43 + tone, 0.45 + tone), Vector3(0, yaw, rng.randf_range(-2, 2)))
				u += bl
		cols.append([(a0 + a1) * 0.5 + Vector3(0, float(w[2]) * 0.35, 0), Vector3(ln if absf(dir.x) > 0.5 else 0.4, float(w[2]) * 0.7, ln if absf(dir.z) > 0.5 else 0.4)])
	for k in 9:   # moloz: duvardan düşmüş taşlar
		var rp := Vector3(rng.randf_range(-2.4, 3.2), 0.12, rng.randf_range(-2.0, -1.2) if k % 2 == 0 else rng.randf_range(1.5, 3.0))
		b.add("box", rp, Vector3(rng.randf_range(0.3, 0.6), rng.randf_range(0.18, 0.3), rng.randf_range(0.25, 0.4)), Color(0.42, 0.41, 0.43), Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 180), rng.randf_range(-20, 20)))
	# çökmüş çatının kirişleri: biri hâlâ duvarda, biri yere düşmüş
	b.add("box", Vector3(-0.2, 2.0, -0.6), Vector3(0.2, 0.2, 4.8), Color(0.3, 0.22, 0.15), Vector3(-16, 6, 0))
	b.add("box", Vector3(1.4, 0.5, 1.2), Vector3(0.18, 0.18, 3.4), Color(0.27, 0.2, 0.13), Vector3(-12, 70, 8))
	CK.lean_to(b, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.4, 0, 0)), Color(0.36, 0.42, 0.5), 4.2, 3.2, 2.1)
	for k in 3:
		var bp := Vector3(-1.6 + k * 1.15, 0.08, 0.6 + (k % 2) * 0.3)
		b.add("box", bp, Vector3(0.8, 0.16, 1.8), Color(0.72, 0.62, 0.38))
		b.add("box", bp + Vector3(0, 0.1, 0.25), Vector3(0.82, 0.06, 1.2), [Color(0.55, 0.3, 0.25), Color(0.3, 0.38, 0.55), Color(0.5, 0.48, 0.35)][k])
	CK.campfire(b, Transform3D(Basis.IDENTITY, Vector3(1.8, 0, 2.4)), true)
	CK.crate(b, Transform3D(Basis(Vector3.UP, 0.4), Vector3(1.5, 0, -1.6)), 0.7)
	CK.barrel(b, Transform3D(Basis.IDENTITY, Vector3(-1.9, 0, 2.6)), 0.9, Color(0.4, 0.3, 0.2))
	CK.sack(b, Transform3D(Basis(Vector3.UP, 1.1), Vector3(0.6, 0, -1.7)), 0.8)
	var mi := MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	CK.fire_fx(root, sp + Vector3(1.8, 0.2, 2.4), 0.7)
	var body := StaticBody3D.new()   # duvar parçaları katı (görselin kendi kutuları)
	root.add_child(body)
	for c in cols:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = c[1]
		cs.shape = bs
		cs.position = c[0]
		body.add_child(cs)
	var it := {"pos": sp + Vector3(0.6, 0.4, 1.4), "radius": 3.0, "kind": "orphan_shelter", "label": L().t("[F] Barınak")}
	Interact.add(it)
	root.tree_exiting.connect(func(): Interact.items.erase(it))
	_shelter = root


static func shelter_talk() -> void:
	var d := D()
	if String(d.get("stage", "")) == "sennin":
		_sennin_talk()
		return
	if not (d.get("job", {}) as Dictionary).is_empty():
		Hud.dialog(L().t("Barınak"), _job_text(d["job"]), [{"label": L().t("İşi bırak"), "cb": func(): _job_end(false, L().t("İşi yarıda bıraktın."))}])
		return
	var lead := _mate_name(0)
	Hud.dialog(L().t("Barınak"), L().t("Yağmur brandayı dövüyor. %s ateşi karıştırıyor: \"Karnımız aç. Bir şey bulmamız lazım, yoksa bu kış çıkmayız.\"") % lead, [
		{"label": L().t("Pazardan yiyecek çalalım"), "cb": func(): _job_start("steal")},
		{"label": L().t("Savaş alanını toplayalım"), "cb": func(): _job_start("scavenge")},
		{"label": L().t("Ateşin başında dinlen"), "cb": func():
			if Game.player:
				Game.player.hp = Game.player.max_hp
				Game.player.stamina = Game.player.max_stamina
			Hud.msg(L().t("Üçünüz ateşin başında sırt sırta uyudunuz."), Color(0.8, 0.85, 0.95), 4.0)},
	])


static func _mate_name(i: int) -> String:
	var o: Dictionary = Game.profile.get("orphans", {})
	var p: Dictionary = WorldPeople.get_p(String(o.get("lead" if i == 0 else "girl", "")))
	return String(p.get("name", "?")).split(" ")[-1] if not p.is_empty() else "?"


static func _bond_mates(n: int) -> void:
	for fid in LazyFx.g("GeninSquad").orphan_fids():
		if LazyFx.g("Friends").all().has(fid):
			LazyFx.g("Friends").add_bond(fid, n)


# ------------------------------------------------------------------ işler
static func _job_start(kind: String) -> void:
	var d := D()
	var job := {"kind": kind, "t": 0.0}
	match kind:
		"steal":
			var at := _market()
			job["at"] = [at.x, at.y, at.z]
			_waypoint(at, L().t("Ame pazarı"))
		"scavenge":
			var q: Array = Missions._spot("ame", 700.0, 1300.0)
			var at2 := Missions.open_ground(Game.from_map(Vector2(float(q[0]), float(q[1]))), 30.0)
			at2.y = Game.ground_height(at2.x, at2.z)
			job["at"] = [at2.x, at2.y, at2.z]
			job["got"] = 0
			_waypoint(at2, L().t("Savaş alanı"))
		"protect":
			_spawn_bandits()
	d["job"] = job
	Hud.objective_changed()


static func _job_end(ok: bool, msg: String) -> void:
	var d := D()
	var job: Dictionary = d.get("job", {})
	d.erase("job")
	Interact.items = Interact.items.filter(func(it): return not String(it.get("kind", "")) in ["orphan_steal", "orphan_loot"])
	if is_instance_valid(_scene):
		_scene.queue_free()
	_scene = null
	for n in _nodes:
		if is_instance_valid(n) and not n.is_dead():
			n.queue_free()
	_nodes.clear()
	Hud.msg(msg, Color(0.85, 0.9, 1.0) if ok else Color(1, 0.65, 0.5), 5.0)
	var sp := shelter_pos()
	if String(job.get("kind", "")).begins_with("lesson"):
		_lesson_done(String(job["kind"]))
	elif ok:
		d["jobs"] = int(d.get("jobs", 0)) + 1
		_bond_mates(3)
		Progress.add_xp(40)
		LazyFx.g("Mastery").gain(Game.profile, "dayaniklilik", 0.3)
		if int(d["jobs"]) == 2 and not d.get("raid_done", false):
			d["raid_done"] = true   # ikinci işten sonra barınak haydutların gözüne batar (açlık savaşı: her yetim grubu birbirine düşman)
			_job_start("protect")
			return
	if String(d.get("stage", "")) == "survive" and int(d.get("jobs", 0)) >= JOBS_NEED:
		d["stage"] = "sennin"
		d["lesson"] = 0
		LazyFx.g("Journal").add("Barınağa bir yabancı geldi. Gözlerime bakıp korkmadı.", "milestone")
	_waypoint(sp, L().t("Barınak"))


static func _market() -> Vector3:
	# Ame'nin içinde tezgâh kuracak kadar GERÇEKTEN açık bir sokak / meydan: aday noktada 12x10 m kutu hiçbir yapıya değmemeli
	var v: Dictionary = Game.village("ame")
	var c := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var r := float(v.get("r", 400.0))
	var space = Game.world.get_world_3d().direct_space_state if Game.world and Game.world.is_inside_tree() else null
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(13.0, 3.0, 11.0)
	q.shape = bx
	var best := Vector3.INF
	for ring in 12:
		var rr := r * (0.08 + ring * 0.05)
		for k in 16:
			var a := TAU * k / 16.0 + ring * 0.37
			var p := c + Vector3(cos(a) * rr, 0, sin(a) * rr)
			p.y = Game.ground_height(p.x, p.z)
			if space == null:
				return p
			q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 2.0, 0))
			if space.intersect_shape(q, 1).is_empty():
				# eğim: dört köşe yer yüksekliği 0.8 m'den fazla oynamasın
				var hs := [Game.ground_height(p.x - 6, p.z - 5), Game.ground_height(p.x + 6, p.z - 5), Game.ground_height(p.x - 6, p.z + 5), Game.ground_height(p.x + 6, p.z + 5)]
				if hs.max() - hs.min() < 0.8:
					return p
	return Missions.open_ground(c, 60.0)


## Ame sokak pazarı (yalnız çalma işi sürerken, oyuncu yaklaşınca kurulur): yağmura karşı eğik branda tenteli dört tezgâh,
## her birinin kendi malı (asılı tuzlu balık, sepetlerde ekmek, sebze, pirinç çuvalları), kâğıt fenerler, tezgâhın arkasında satıcı.
static func _market_scene(at: Vector3) -> void:
	var pl = Game.player
	var root := Node3D.new()
	pl.get_tree().current_scene.add_child(root)
	root.global_position = at
	var b := MB.new()
	var CK = LazyFx.g("CampKit")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 3.0 + at.z)
	var wood := Color(0.36, 0.27, 0.2)
	var wood_d := Color(0.22, 0.16, 0.12)
	var tarps := [Color(0.28, 0.34, 0.42), Color(0.42, 0.24, 0.22), Color(0.3, 0.38, 0.32), Color(0.4, 0.38, 0.3)]
	var steal_at := Vector3.ZERO
	var body := StaticBody3D.new()
	root.add_child(body)
	for k in 4:
		var side := -1.0 if k < 2 else 1.0                 # sokağın iki yanı, tezgâhlar sokağa bakar
		var x := -3.2 + (k % 2) * 6.4
		var z := side * 3.4
		var fz := -side                                    # sokak yönü
		var o := Vector3(x, 0, z)
		# tezgâh gövdesi: tahta kaplamalı sandık, üstte cilalı tabla
		b.add("box", o + Vector3(0, 0.45, 0), Vector3(2.8, 0.9, 1.0), wood)
		for i in 7:
			b.add("box", o + Vector3(-1.2 + i * 0.4, 0.45, fz * 0.505), Vector3(0.035, 0.86, 0.02), wood_d)
		b.add("box", o + Vector3(0, 0.93, 0), Vector3(3.0, 0.07, 1.15), wood.lightened(0.15))
		# dört direk + eğik çatı kirişleri + ıslak branda (öne doğru eğik, damlalık kenar)
		for sx in [-1.35, 1.35]:
			for sz in [-0.5, 0.5]:
				var h := 2.55 if sz * fz > 0 else 2.15
				b.add("box", o + Vector3(sx, h * 0.5, sz), Vector3(0.11, h, 0.11), wood_d)
		var tilt := rad_to_deg(atan2(0.4, 1.0)) * (1.0 if fz > 0 else -1.0)
		b.add("box", o + Vector3(0, 2.42, 0.1 * fz), Vector3(3.3, 0.05, 1.9), tarps[k], Vector3(-tilt, 0, 0))
		b.add("box", o + Vector3(0, 2.6, 1.02 * fz), Vector3(3.3, 0.28, 0.03), tarps[k].darkened(0.15))
		# kâğıt fener
		b.add("sphere", o + Vector3(1.2, 2.05, 0.9 * fz), Vector3(0.32, 0.42, 0.32), Color(0.85, 0.25, 0.2), Vector3.ZERO, 10)
		b.add("cyl", o + Vector3(1.2, 2.3, 0.9 * fz), Vector3(0.18, 0.06, 0.18), Color(0.1, 0.1, 0.1), Vector3.ZERO, 8)
		match k:
			0:   # balıkçı: iple asılı tuzlu balıklar + tablada balık sırası
				b.add("box", o + Vector3(0, 1.9, 0.3 * fz), Vector3(2.6, 0.03, 0.03), Color(0.7, 0.65, 0.5))
				for i in 7:
					var fp := o + Vector3(-1.1 + i * 0.37, 1.62, 0.3 * fz)
					b.add("sphere", fp, Vector3(0.1, 0.5, 0.16), Color(0.62, 0.66, 0.7).darkened(rng.randf() * 0.2), Vector3(0, 0, rng.randf_range(-6, 6)), 8)
					b.add("cone", fp + Vector3(0, -0.3, 0), Vector3(0.18, 0.14, 0.05), Color(0.5, 0.52, 0.55), Vector3(180, 0, 0), 4)
				for i in 6:
					b.add("sphere", o + Vector3(-1.1 + i * 0.44, 1.02, 0.1 * fz), Vector3(0.46, 0.1, 0.16), Color(0.7, 0.74, 0.78), Vector3(0, 20, 0), 8)
			1:   # fırıncı: hasır sepetlerde somunlar (çalınacak tezgâh)
				for i in 3:
					var bp := o + Vector3(-0.9 + i * 0.9, 1.05, 0)
					b.add("cyl", bp, Vector3(0.7, 0.18, 0.7), Color(0.7, 0.56, 0.32), Vector3.ZERO, 12)
					for j in 4:
						b.add("sphere", bp + Vector3(rng.randf_range(-0.18, 0.18), 0.13, rng.randf_range(-0.18, 0.18)), Vector3(0.26, 0.14, 0.18), Color(0.72, 0.48, 0.24).darkened(rng.randf() * 0.15), Vector3(0, rng.randf() * 180.0, 0), 8)
				steal_at = at + o + Vector3(0, 0, 1.0 * fz)
			2:   # manav: lahana, daikon turpu, kasalarda turuncu meyve
				for i in 4:
					b.add("sphere", o + Vector3(-1.1 + i * 0.32, 1.12, 0), Vector3(0.3, 0.26, 0.3), Color(0.45, 0.65, 0.3).darkened(rng.randf() * 0.15), Vector3.ZERO, 8)
				for i in 5:
					b.add("cyl", o + Vector3(0.3 + i * 0.16, 1.03, 0), Vector3(0.09, 0.6, 0.09), Color(0.93, 0.92, 0.86), Vector3(90, 70, 0), 6)
				CK.crate(b, Transform3D(Basis.IDENTITY, o + Vector3(-1.9, 0, 0.6 * fz)), 0.6)
				for i in 5:
					b.add("sphere", o + Vector3(-1.9 + rng.randf_range(-0.2, 0.2), 0.62, 0.6 * fz + rng.randf_range(-0.2, 0.2)), Vector3(0.14, 0.14, 0.14), Color(0.95, 0.55, 0.15), Vector3.ZERO, 6)
			3:   # pirinççi: üst üste çuvallar + tablada açık çuval ve ölçek
				for i in 3:
					CK.sack(b, Transform3D(Basis(Vector3.UP, rng.randf() * 3.0), o + Vector3(-1.9 + (i % 2) * 0.1, (i / 2) * 0.55, 0.3 + i * 0.25)), 0.75)
				b.add("cyl", o + Vector3(0.4, 1.12, 0), Vector3(0.6, 0.3, 0.6), Color(0.7, 0.62, 0.45), Vector3.ZERO, 10)
				b.add("sphere", o + Vector3(0.4, 1.27, 0), Vector3(0.52, 0.12, 0.52), Color(0.95, 0.94, 0.9), Vector3.ZERO, 10)
				b.add("box", o + Vector3(-0.5, 1.0, 0), Vector3(0.26, 0.12, 0.26), wood.lightened(0.25))
		var cs := CollisionShape3D.new()   # tezgâh katı (görselin kendi kutusu)
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.8, 0.95, 1.0)
		cs.shape = bs
		cs.position = o + Vector3(0, 0.47, 0)
		body.add_child(cs)
		# satıcı tezgâhın arkasında durur, sokağa bakar
		var vg := Villager.new()
		vg.role = "keeper"
		vg.display_override = [L().t("Balıkçı"), L().t("Fırıncı"), L().t("Manav"), L().t("Pirinççi")][k]
		vg.lines_override = [L().t("Taze, taze! Yağmur durmaz ama karın doymalı.")]
		root.add_child(vg)
		var vp := at + o + Vector3(0, 0, -0.95 * fz)
		vp.y = Game.ground_height(vp.x, vp.z)
		vg.global_position = vp
		vg.home = vp
		vg.goal = vp
		vg.set_meta("no_hunt", true)
	var mi := MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	steal_at.y = Game.ground_height(steal_at.x, steal_at.z)
	var it := {"pos": steal_at + Vector3(0, 0.6, 0), "radius": 1.8, "kind": "orphan_steal", "label": L().t("[F] Yiyecek kap")}
	Interact.add(it)
	root.tree_exiting.connect(func(): Interact.items.erase(it))
	_scene = root


## Çalma anı: yakındaki gözler (sivil, ninja), gündüz/gece, gizlilik ustalığı; Henge ile kimse fark etmez
static func steal() -> void:
	var d := D()
	var job: Dictionary = d.get("job", {})
	var pl = Game.player
	if job.is_empty() or String(job["kind"]) != "steal" or pl == null:
		return
	Interact.items = Interact.items.filter(func(it): return String(it.get("kind", "")) != "orphan_steal")
	var eyes := 0
	for n in pl.get_tree().get_nodes_in_group("talkers"):
		if n is Villager and is_instance_valid(n) and not n.get("dead") and n.global_position.distance_to(pl.global_position) < 11.0 and not n.has_meta("friend_id"):
			var to: Vector3 = pl.global_position - n.global_position
			to.y = 0
			if n.model == null or to.length() < 0.5 or (-n.model.global_basis.z).dot(to.normalized()) > -0.2:
				eyes += 1
	var tod: float = Game.world.get_time_of_day() if Game.world else 0.5
	var night: bool = tod < 0.22 or tod > 0.8
	var st: float = LazyFx.g("Stats").skill(Game.profile, "stealth")
	var ch: float = clampf(eyes * 0.28, 0.0, 0.9) * (0.45 if night else 1.0) * maxf(0.3, 1.0 - st)
	if Buffs.has("henge"):
		ch = 0.0
	if force_seen:
		ch = 1.0   # test
	pl.model.play("jab", 0.08, 1.4, true)
	Sfx.play("pickup", pl.global_position, 1.1, 0.6)
	job["eyes"] = eyes
	if randf() >= ch:
		_job_end(true, L().t("Bir somun ekmek ve bir avuç kurutulmuş balık. Kimse görmedi.") if eyes > 0 else L().t("Tezgâh boştu: bir torba pirinç kaptın."))
		return
	job["seen"] = true
	job["t"] = 0.0
	Combat.popup_text(pl.global_position + Vector3.UP * 2.3, L().t("Hırsız! Tutun şunu!"), Color(1, 0.6, 0.45))
	var e: Enemy = Kage._ninja_of("ame", 0, 16, "enemy")
	e.set_meta("spar", true)            # çocuğu öldürmez: döver (dostça dövüş kuralı: tek vuruş öldürmez)
	e.set_meta("faction", "duel")
	e.display_name = L().t("Pazar Muhafızı")
	pl.get_tree().current_scene.add_child(e)
	var at: Vector3 = Missions.open_ground(pl.global_position + Vector3(9, 0, 6), 6.0)
	at.y = Game.ground_height(at.x, at.z)
	e.global_position = at
	e.home = at
	e.target = pl
	_nodes.append(e)
	Hud.objective_changed()


## Savaş alanı (büyük köylerin Ame'de çarpıştığı yer — kanon: Nagato'nun çocukluğu): gerçek ninja bedenleri ölüm duruşunda
## (köy yelekleriyle), altlarında kan, toprağa saplı gerçek silah modelleri (oyunun kendi kılıç / kunai / tantō'su), patlama
## kraterleri (çökük toprak + taş halkası), yırtık sancaklar, kırık mızraklar. Aranacak çanta cesedin belinde.
static var _pending_corpses: Array = []

static func _scavenge_scene(at: Vector3) -> void:
	var pl = Game.player
	var root := Node3D.new()
	pl.get_tree().current_scene.add_child(root)
	root.global_position = at
	var b := MB.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x + at.z * 3.0)
	var gp := func(x: float, z: float) -> Vector3:
		return Vector3(x, Game.ground_height(at.x + x, at.z + z) - at.y, z)
	var lanes := []   # çimen çıkmayan, toprağa boyanan şeritler (görevin iz eşyalarıyla aynı yol: RoadMap.lanes)
	var lane := func(x0: float, z0: float, x1: float, z1: float, half: float):
		lanes.append([Vector2(at.x + x0, at.z + z0), Vector2(at.x + x1, at.z + z1), half, true])
	for k in 5:   # çatışmanın çiğnediği toprak: koşu / sürüklenme izleri
		var a0 := rng.randf() * TAU
		var x0 := rng.randf_range(-12, 12)
		var z0 := rng.randf_range(-12, 12)
		lane.call(x0, z0, x0 + cos(a0) * rng.randf_range(8, 16), z0 + sin(a0) * rng.randf_range(8, 16), rng.randf_range(0.9, 1.6))
	# kraterler: çökük koyu toprak, kenarında yığılmış toprak ve parçalanmış taşlar
	for k in 4:
		var cx := rng.randf_range(-15, 15)
		var cz := rng.randf_range(-15, 15)
		var cr := rng.randf_range(1.6, 3.0)
		var c0: Vector3 = gp.call(cx, cz)
		lane.call(cx - cr * 0.3, cz, cx + cr * 0.3, cz, cr + 0.8)
		b.add("cyl", c0 + Vector3(0, 0.02, 0), Vector3(cr * 2.0, 0.04, cr * 2.0), Color(0.2, 0.16, 0.12), Vector3.ZERO, 18)
		b.add("cyl", c0 + Vector3(0, 0.035, 0), Vector3(cr * 1.2, 0.04, cr * 1.2), Color(0.12, 0.1, 0.09), Vector3.ZERO, 16)
		for i in 14:
			var a := TAU * i / 14.0 + rng.randf() * 0.2
			var rp: Vector3 = gp.call(cx + cos(a) * cr * 1.05, cz + sin(a) * cr * 1.05)
			b.add("sphere", rp, Vector3(rng.randf_range(0.5, 0.9), rng.randf_range(0.2, 0.38), rng.randf_range(0.4, 0.7)), Color(0.34, 0.27, 0.2).darkened(rng.randf() * 0.2), Vector3(0, rad_to_deg(-a), 0), 7)
			if i % 3 == 0:
				b.add("box", rp + Vector3(0, 0.15, 0), Vector3(0.3, 0.22, 0.26), Color(0.45, 0.44, 0.45), Vector3(rng.randf_range(-30, 30), rng.randf() * 180.0, rng.randf_range(-30, 30)))
	# kırık mızraklar ve oklar: yere çapraz saplı
	for k in 9:
		var p: Vector3 = gp.call(rng.randf_range(-16, 16), rng.randf_range(-16, 16))
		var tilt := Vector3(rng.randf_range(25, 40) * (1 if k % 2 else -1), rng.randf() * 180.0, 0)
		var ln := rng.randf_range(0.8, 1.8)
		var bs := Basis.from_euler(tilt * PI / 180.0)
		b.add("cyl", p + bs * Vector3(0, ln * 0.5, 0), Vector3(0.05, ln, 0.05), Color(0.38, 0.28, 0.18), tilt, 6)
		if k % 3 == 0:
			b.add("cone", p + bs * Vector3(0, ln + 0.12, 0), Vector3(0.09, 0.25, 0.05), Color(0.6, 0.62, 0.66), tilt, 4)
	# yırtık sancaklar: iki direk, biri yatık; bez yırtık şeritler halinde (alt kenar parça parça)
	for k in 2:
		var fp: Vector3 = gp.call(rng.randf_range(-9, 9), rng.randf_range(-9, 9))
		var lean := 8.0 if k == 0 else 58.0
		var bs2 := Basis.from_euler(Vector3(0, rng.randf() * TAU, deg_to_rad(lean)))
		b.add("cyl", fp + bs2 * Vector3(0, 1.4, 0), Vector3(0.07, 2.8, 0.07), Color(0.3, 0.22, 0.15), bs2.get_euler() * 180.0 / PI, 6)
		var cloth: Color = [Color(0.48, 0.14, 0.12), Color(0.22, 0.3, 0.45)][k]
		for s in 5:
			var hl := rng.randf_range(0.5, 1.1)
			b.add("box", fp + bs2 * Vector3(0.1 + s * 0.17, 2.7 - hl * 0.5, 0), Vector3(0.16, hl, 0.02), cloth.darkened(rng.randf() * 0.2), bs2.get_euler() * 180.0 / PI + Vector3(0, 0, rng.randf_range(-6, 6)))
	var mi := MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	# toprağa saplı gerçek silahlar (oyunun silah modelleri)
	for k in 10:
		var wid: String = ["katana", "kunai", "tanto", "kunai", "katana"][k % 5]
		var wm := MeshInstance3D.new()
		wm.mesh = CharacterModel.weapon_mesh(wid)
		root.add_child(wm)
		var p2: Vector3 = gp.call(rng.randf_range(-15, 15), rng.randf_range(-15, 15))
		wm.position = p2 + Vector3(0, 0.05, 0)
		# bıçak ucu aşağı (silah ızgarası +Z'ye uzanır): ucu toprağa gömülü, sapı yukarıda, hafif eğik
		wm.rotation = Vector3(deg_to_rad(-90.0 + rng.randf_range(-25, 25)), rng.randf() * TAU, 0)
		wm.position.y += (0.45 if wid == "katana" else 0.12)
	# düşmüş ninjalar: savaşan köylerin yelekleri; ölüm duruşu (gerçek model, gerçek ölüm klibi)
	var vids := ["iwa", "suna", "konoha", "ame", "iwa", "suna", "ame", "konoha"]
	var loot_left := 3
	for k in vids.size():
		var e: Enemy = Kage._ninja_of(vids[k], k, 30, "enemy")
		e.set_meta("respawn", false)
		e.set_meta("no_hunt", true)
		root.add_child(e)
		var cp: Vector3 = at + Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14))
		cp.y = Game.ground_height(cp.x, cp.z)
		e.global_position = cp
		e.rotation.y = rng.randf() * TAU
		e.home = cp
		lane.call(cp.x - at.x - 0.8, cp.z - at.z, cp.x - at.x + 0.8, cp.z - at.z, 1.7)
		_corpse_now(e)
		_pending_corpses.append(e)
		if loot_left > 0 and k % 2 == 0:
			loot_left -= 1
			var it := {"pos": cp + Vector3(0, 0.4, 0), "radius": 2.0, "kind": "orphan_loot", "label": L().t("[F] Ölünün çantasını ara")}
			Interact.add(it)
			root.tree_exiting.connect(func(): Interact.items.erase(it))
	_scene = root
	RM.lanes.append_array(lanes)
	RM.lanes_dirty = true
	root.tree_exiting.connect(func():
		for l in lanes:
			RM.lanes.erase(l)
		RM.lanes_dirty = true)
	# başıboş askerler (yağmacılar): kanon savaş alanı tehlikesi; dünyaya göre güç (oyuncuya göre değil)
	if randf() < 0.6:
		for k in 2:
			var a = Enemy.archetype("bandit", k)
			LazyFx.g("Stats").npc_ninja(a, 8, 1.0)
			a["name"] = L().t("Yağmacı Asker")
			a["respawn"] = false
			var e := Enemy.new()
			e.setup(a)
			pl.get_tree().current_scene.add_child(e)
			var ep: Vector3 = Missions.open_ground(at + Vector3(cos(k * 2.6) * 18.0, 0, sin(k * 2.6) * 18.0), 6.0)
			ep.y = Game.ground_height(ep.x, ep.z)
			e.global_position = ep
			e.home = ep
			e.team = "enemy"
			_nodes.append(e)


## Bedeni dövüşten çıkar (ölü sayılır ama ölüm olayı yok: ödül, ün, ölüm kaydı yazılmaz)
static func _corpse_now(e) -> void:
	e.dead = true
	e.state = "dead"
	e.collision_layer = 0
	e.collision_mask = 0
	e.remove_from_group("fighters")
	e.remove_from_group("talkers")
	e.set_meta("corpse", true)
	e.set_physics_process(false)


## Model hazır olunca ölüm klibine kilitle + kan gölü (model iş parçacığında kurulduğu için birkaç kare sonra gelir)
static func _corpse_poses() -> void:
	for e in _pending_corpses.duplicate():
		if not is_instance_valid(e):
			_pending_corpses.erase(e)
			continue
		var m = e.model
		if m == null or not m is CharacterModel or not m.is_inside_tree() or not m.built or not m.anim.has_animation(String(CharacterModel.ANIM.get("death", "death"))):
			continue
		if m.current == "death" and m.death_lock:
			continue
		if m.overlay != null:
			for pk in m.overlay.weights.keys():
				m.overlay.set_pose(pk, 0.0)
		m.fight_on = false
		m.play("death", 0.0)
		m.death_lock = true
		m.anim.seek(m.anim.current_animation_length - 0.02, true)   # yere düşmüş hâl (düşüşü oynatma)
		if not e.has_meta("pooled"):
			e.set_meta("pooled", true)
			FX.blood_pool(e, randf_range(1.0, 1.5))


static func loot(it: Dictionary) -> void:
	var job: Dictionary = D().get("job", {})
	Interact.items.erase(it)
	if job.is_empty():
		return
	job["got"] = int(job.get("got", 0)) + 1
	var r := randi_range(30, 90)
	Progress.add_ryo(r)
	var inv: Dictionary = Game.profile.get("inventory", {})
	inv["salve"] = int(inv.get("salve", 0)) + 1   # ölünün merhemi
	Hud.msg(L().t("Kanlı bir çanta: biraz Ryō ve bir merhem."), Color(0.85, 0.85, 0.75), 3.0)
	Hud.objective_changed()
	if int(job["got"]) >= 3:
		_job_end(true, L().t("Savaş alanından eli dolu döndün. Ölüler artık ihtiyaç duymuyor."))


static func _spawn_bandits() -> void:
	var sp := shelter_pos()
	Hud.banner(L().t("BARINAK BASKINI"), L().t("Aç haydutlar barınağı yağmalamaya geliyor! %s'yi koru.") % _mate_name(1), Color(0.9, 0.4, 0.3))
	for k in 3:
		var a = Enemy.archetype("bandit", k)
		LazyFx.g("Stats").npc_ninja(a, 6, 1.0)
		a["respawn"] = false
		var e := Enemy.new()
		e.setup(a)
		Game.player.get_tree().current_scene.add_child(e)
		var ep: Vector3 = Missions.open_ground(sp + Vector3(cos(k * 0.5 + 0.3) * 24.0, 0, sin(k * 0.5 + 0.3) * 24.0), 6.0)
		ep.y = Game.ground_height(ep.x, ep.z)
		e.global_position = ep
		e.home = sp
		e.team = "enemy"
		e.target = Game.player
		_nodes.append(e)
	_waypoint(sp, L().t("Barınak"))


# ------------------------------------------------------------------ gezgin sennin
static func _ensure_sennin() -> void:
	if String(D().get("stage", "")) != "sennin" or is_instance_valid(_sennin) or not is_instance_valid(_shelter):
		return
	var sp := shelter_pos()
	var e: Enemy = Kage._ninja_of("ame", 0, 75, "player", {"hair": Color(0.92, 0.92, 0.9), "hair_style": "uzun", "gender": "m"})
	e.look.merge(LazyFx.g("Outfits").roll("sennin", "ame"), true)
	e.look["hair"] = Color(0.92, 0.92, 0.9)
	e.look["hair_style"] = "uzun"
	e.display_name = L().t(SENNIN)
	e.set_meta("teammate", true)
	e.set_meta("respawn", false)
	e.set_meta("on_talk", func(_n): _sennin_talk())
	e.add_to_group("talkers")
	Game.player.get_tree().current_scene.add_child(e)
	var at: Vector3 = sp + Vector3(2.8, 0, 3.6)
	at.y = Game.ground_height(at.x, at.z)
	e.global_position = at
	e.home = at
	e.set_physics_process(false)
	_sennin = e


static func _sennin_talk() -> void:
	var d := D()
	var ln := int(d.get("lesson", 0))
	var nm: String = L().t(SENNIN)
	if not (d.get("job", {}) as Dictionary).is_empty():
		Hud.dialog(nm, _job_text(d["job"]), [])
		return
	if ln == 0 and not d.get("met", false):
		d["met"] = true
		Hud.dialog(nm, L().t("Uzun beyaz saçlı bir adam ateşinize çömeliyor. Gözlerine bakınca gülümsemesi donuyor: \"Halka halka mor... Bu gözler Altı Yolun Bilgesi'nin efsanesinde geçer. Savaş sizi buraya atmış. Bir süre sizinle kalacağım; hayatta kalmayı değil, ninja olmayı öğreneceksiniz.\""), [
			{"label": L().t("İlk derse hazırım"), "cb": func(): _lesson_start(1)}])
		LazyFx.g("Journal").add("Gezgin bir sennin üçümüzü yanına aldı. Gözlerimin adını o söyledi: Rinnegan.", "milestone")
		return
	if Time.get_unix_time_from_system() < float(d.get("next_lesson", 0.0)):
		Hud.dialog(nm, L().t("\"Acele etme. Öğrendiğin şey kemiklerine işlesin, sonra devam ederiz.\""), [])
		return
	if ln >= 3:
		_farewell()
		return
	Hud.dialog(nm, [L().t("\"Hazırsan başlayalım.\""), L().t("\"Bugünkü ders zor. Arkadaşların izlesin.\"")][ln % 2], [{"label": L().t("Ders %d") % (ln + 1), "cb": func(): _lesson_start(ln + 1)}])


static func _lesson_start(n: int) -> void:
	var d := D()
	var sp := shelter_pos()
	match n:
		1:
			var root := Node3D.new()
			Game.player.get_tree().current_scene.add_child(root)
			for k in 3:
				var dm = LazyFx.g("TrainingDummy").new()
				dm.set_meta("throw_only", true)
				root.add_child(dm)
				var p: Vector3 = sp + Vector3(-8.0 + k * 4.0, 0, 12.0 + k * 1.5)
				p.y = Game.ground_height(p.x, p.z)
				dm.global_position = p
			_scene = root
			d["job"] = {"kind": "lesson1", "got": 0}
			Hud.dialog(L().t(SENNIN), L().t("\"Kunai bir çocuğun elinde bile ölümdür, yeter ki nereye gittiğini bil. Şu üç kuklayı yalnız atışla düşür.\""), [])
		2:
			# kanon: Rinnegan beş temel doğanın hepsini kullanır; hoca doğa dönüşümünü öğretir
			var pr: Dictionary = Game.profile
			var nat: Array = pr.get("natures", [])
			var got := []
			for el in ["katon", "suiton", "fuuton", "doton", "raiton"]:
				if not Progress.has_nature(el):
					nat.append(el)
			pr["natures"] = nat
			for jid in ["katon_goukakyuu", "mizudeppo_no_jutsu", "fuuton_shinkuu", "doton_doro_hane", "raiton_nagashi"]:
				if Data.jutsu.has(jid) and Progress.learn(jid, false):
					got.append(String(Data.jutsu[jid]["name"]).split(" (")[0])
			Hud.dialog(L().t(SENNIN), L().t("\"Chakra'nın beş doğası var: ateş, su, rüzgâr, toprak, şimşek. İnsanlar ömrü boyunca birine ulaşır. Senin gözlerin... beşini birden görüyor. Mühürleri izle.\"") + "\n\n" + L().t("Öğrendiklerin: %s") % ", ".join(PackedStringArray(got)), [])
			Hud.banner(L().t("BEŞ DOĞA"), L().t("Rinnegan beş temel doğanın hepsini açtı."), Color(0.75, 0.65, 0.95))
			_lesson_done("lesson2")
		3:
			if not is_instance_valid(_sennin):
				return
			Hud.dialog(L().t(SENNIN), L().t("\"Son ders: bana bütün gücünle gel. Kaybetmekten korkma; dövüşte en iyi öğretmen yenilgidir.\""), [])
			_sennin.set_meta("spar", true)
			_sennin.set_meta("faction", "duel")
			_sennin.team = "enemy"
			_sennin.set_meta("full_power", _sennin.power)
			_sennin.power = _sennin.power * 0.12   # usta gücünü tutar: çocuğu dövmez, sınar
			_sennin.set_physics_process(true)
			_sennin.target = Game.player
			d["job"] = {"kind": "lesson3"}
	Hud.objective_changed()


static func _lesson_done(kind: String) -> void:
	var d := D()
	d["lesson"] = int(d.get("lesson", 0)) + 1
	d["next_lesson"] = Time.get_unix_time_from_system() + LESSON_GAP
	Progress.add_xp(120)
	_bond_mates(4)
	LazyFx.g("Journal").add(L().t("Gezgin hocamdan %d. dersi aldım.") % int(d["lesson"]))
	Hud.objective_changed()


static func _farewell() -> void:
	var d := D()
	var lead := _mate_name(0)
	Hud.dialog(L().t(SENNIN), L().t("\"Size verebileceğim her şeyi verdim. Bu dünyada barış nasıl gelir bilmiyorum; belki cevabı siz bulursunuz.\" Hoca sırt çantasını omzuna atıp yağmurun içinde kayboluyor.\n\n%s ateşe bakarak konuşuyor: \"Artık çocuk değiliz. Bu savaşı bitirecek bir örgüt kuracağım: kılıçla değil, barışla. Benimle misin?\"") % lead, [
		{"label": L().t("Seninleyim"), "cb": func(): _finish(true)},
		{"label": L().t("Kendi yolumu çizeceğim"), "cb": func(): _finish(false)}])


static func _finish(with_lead: bool) -> void:
	var d := D()
	d["stage"] = "done"
	d["with_lead"] = with_lead
	if is_instance_valid(_sennin):
		_sennin.queue_free()
	_sennin = null
	_bond_mates(10 if with_lead else 0)
	Hud.banner(L().t("YOLLAR AYRILDI"), L().t("Gezgin hoca gitti. Bundan sonrasını sen yazacaksın."), Color(0.75, 0.65, 0.95))
	LazyFx.g("Journal").add((L().t("Hocamız gitti. %s barış için bir örgüt kurmaya karar verdi; yanındayım.") if with_lead else L().t("Hocamız gitti. %s barış için bir örgüt kurmaya karar verdi; ben kendi yolumu seçtim.")) % _mate_name(0), "milestone")
	Game.profile.erase("waypoint")
	_genin()
	Hud.objective_changed()
	Game.save_game()


## 2026-12-09 Discord: yetim kökeninde akademi zinciri yok, Genin olmanın yolu da yoktu (rütbe hep "akademi öğrencisi" kalıyordu).
## Gezgin hocanın üç yıl eğittiği çocuk Ame'ye Genin olarak kaydolur (alın koruyucu). Yolu önceden bitirmiş eski kayıtlar da düzelir.
static func _genin() -> void:
	if int(Game.profile.get("rank", 0)) >= 1:
		return
	Progress.promote(1)
	Hud.banner(L().t("GENİN"), L().t("Gezgin hocanın eğittiği yetim olarak Amegakure'ye Genin kaydoldun. Artık köyün görevlerini alabilirsin."), Color(0.6, 0.75, 0.95))
	LazyFx.g("Journal").add(L().t("Amegakure'ye Genin olarak kaydoldum. Alın koruyucum yağmurda parlıyor."), "milestone")


## Yükleme / zaman: yolu bitmiş ama rütbesi açılmamış eski kayıt
static func fix_old() -> void:
	if not Game.profile.is_empty() and bool(Game.profile.get("orphan_start", false)) and String(D().get("stage", "")) == "done" and int(Game.profile.get("rank", 0)) < 1:
		_genin()


# ------------------------------------------------------------------ zaman
static func tick(dt: float) -> void:
	if not active():
		if Game.player != null and int(Game.profile.get("rank", 0)) < 1:
			fix_old()
		return
	if Game.player == null or not is_instance_valid(Game.player):
		return
	_t -= dt
	var d := D()
	var job: Dictionary = d.get("job", {})
	if not job.is_empty():
		job["t"] = float(job.get("t", 0.0)) + dt
	if _t > 0.0:
		return
	_t = 0.4
	if not _pending_corpses.is_empty():
		_corpse_poses()
	_ensure_shelter()
	_ensure_sennin()
	if job.is_empty():
		return
	var pl = Game.player
	match String(job["kind"]):
		"steal":
			var atm := Vector3(float(job["at"][0]), float(job["at"][1]), float(job["at"][2]))
			if not is_instance_valid(_scene) and not job.get("seen", false) and pl.global_position.distance_to(atm) < 160.0:
				_market_scene(atm)
			if job.get("seen", false):
				var at := Vector3(float(job["at"][0]), float(job["at"][1]), float(job["at"][2]))
				if pl.global_position.distance_to(at) > 60.0:
					_job_end(true, L().t("Muhafızı ara sokaklarda ektin. Ekmek ıslak ama sıcak."))
				elif pl.hp <= pl.max_hp * 0.3 or float(job["t"]) > 75.0:
					pl.hp = maxf(pl.hp, pl.max_hp * 0.25)
					_job_end(false, L().t("Muhafız seni yakaladı: dayak yedin, ekmeği geri aldılar."))
		"scavenge":
			var at2 := Vector3(float(job["at"][0]), float(job["at"][1]), float(job["at"][2]))
			if not is_instance_valid(_scene) and pl.global_position.distance_to(at2) < 120.0:
				_scavenge_scene(at2)
		"protect":
			_nodes = _nodes.filter(func(n): return is_instance_valid(n) and not n.is_dead())
			if _nodes.is_empty():
				_job_end(true, L().t("Haydutlar kaçtı. Barınak sizin."))
		"lesson1":
			if is_instance_valid(_scene):
				var down := 0
				for c in _scene.get_children():
					if c.get("dead") == true or c.has_meta("downed"):   # kalkan kukla da sayılır (eskiden 3'ü 4,5 sn içinde yerde olmalıydı)
						down += 1
				job["got"] = down
				if down >= 3:
					_job_end(true, L().t("Üç kukla da yerde. Hoca başını sallıyor: \"Fena değil.\""))
		"lesson3":
			var e = _sennin
			if not is_instance_valid(e):
				_job_end(true, "")
				return
			var lost: bool = pl.hp <= pl.max_hp * 0.25
			var won: bool = e.hp <= e.max_hp * 0.25
			if lost or won:
				e.target = null
				e.team = "player"
				e.remove_meta("spar")
				e.remove_meta("faction")
				e.set_physics_process(false)
				if e.has_meta("full_power"):
					e.power = float(e.get_meta("full_power"))
				pl.hp = maxf(pl.hp, pl.max_hp * 0.3)
				e.hp = e.max_hp
				_job_end(true, L().t("Hoca nefes nefese gülüyor: \"Bu gözlerle... bir gün beni de geçeceksin.\"") if won else L().t("Yerdesin. Hoca elini uzatıyor: \"Yenilgiyi hatırla; bir dahakine nereden vurulduğunu bileceksin.\""))
