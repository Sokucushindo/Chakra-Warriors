extends RefCounted
## Kage korumaları (2026-11-30; kullanıcı: "Kage'lere 2 koruma, yanından ayrılmayan; istediği zaman bırakabilsin").
## Kanon: Kage'ler yanlarında iki seçkin korumayla dolaşır (zirvede Darui–C, Kankurō–Temari, Ao–Chōjūrō...). Oyuncu Kage
## olunca köyünün kayıtlı gerçek jōnin'lerinden en güçlü ikisi korumaları olur: dışarıda yanından ayrılmaz, dövüşür; ölen
## gerçekten ölür (klan kaydından düşer), yerine bir süre sonra yenisi atanır. ANBU komutanından bırakılır / geri çağrılır.
const RESPAWN := 90.0   # ölen korumanın yerine yenisinin gelmesi (gerçek sn)

static var nodes: Array = []    # [{key, node}]
static var _t := 0.0
static var _wait := 0.0


static func D() -> Dictionary:
	if not Game.profile.has("kguard"):
		Game.profile["kguard"] = {"on": true, "ids": []}
	return Game.profile["kguard"]


static func CF():
	return LazyFx.g("ClanFolk")


static func active() -> bool:
	return Kage.is_kage() and bool(D()["on"]) and not Orgs.is_rogue()


## Köyün en güçlü iki jōnin'i (klan başı değil; köyü yönetsin)
static func _pick(vid: String, skip: Array) -> Array:
	var cands := []
	for c in CF().clans(vid):
		if CF().dispersed(vid, c):
			continue
		for p in CF().members(vid, c):
			if int(p["r"]) >= 3 and not p.get("hd", false) and not p.get("d", false) and not ("%s|%s" % [c, p["id"]]) in skip:
				cands.append([c, p])
	cands.sort_custom(func(a, b): return CF().level_of(a[1]) > CF().level_of(b[1]))
	return cands


static func _rec(key: String) -> Array:
	var cp := key.split("|")
	var p: Dictionary = CF().rec(Progress.home(), cp[0]).get("m", {}).get(cp[1], {})
	return [cp[0], p]


## Kayıttaki korumalar sağ mı; değilse yenisini ata
static func _fill() -> void:
	var ids: Array = D()["ids"]
	for k in ids.duplicate():
		var r := _rec(String(k))
		if (r[1] as Dictionary).is_empty() or r[1].get("d", false):
			ids.erase(k)
	while ids.size() < 2:
		var c := _pick(Progress.home(), ids)
		if c.is_empty():
			break
		ids.append("%s|%s" % [c[0][0], c[0][1]["id"]])


static func names() -> Array:
	return (D()["ids"] as Array).map(func(k): var r := _rec(String(k)); return CF().pname(r[1], r[0]) if not (r[1] as Dictionary).is_empty() else "?")


## Kage._process her kare çağırır (iç işi 0.4 sn'de bir)
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.4
	var pl = Game.player
	var out_ok: bool = pl != null and is_instance_valid(pl) and Exams.cur == "" and int(ChuninExam.stage) == 0 \
		and (Interiors.inst == null or Interiors.inst.inside == "" or Interiors.inst.inside.begins_with("lair_"))
	if not active() or not out_ok:
		despawn()
		return
	_fill()
	var ids: Array = D()["ids"]
	# kayıttan çıkanları kaldır
	for m in nodes.duplicate():
		if not String(m["key"]) in ids:
			_free(m)
			nodes.erase(m)
	var pp: Vector3 = pl.global_position
	var back: Vector3 = -pl.face_dir() if pl.has_method("face_dir") else Vector3.BACK
	var i := 0
	for k in ids:
		var m = null
		for x in nodes:
			if String(x["key"]) == String(k):
				m = x
		if m == null:
			if _wait > 0.0:
				_wait -= 0.4
				i += 1
				continue
			m = {"key": k, "node": _spawn(String(k), pp + back * 3.0)}
			nodes.append(m)
		var n = m["node"]
		if n == null or not is_instance_valid(n) or n.is_dead():
			nodes.erase(m)   # ölüm ClanFolk.on_enemy_died ile kayda işlendi; yenisi gelene kadar bekle
			_wait = RESPAWN
			var r := _rec(String(k))
			Hud.msg(LazyFx.g("Lang").t("Korumalarından %s düştü. Yerine yenisi atanıyor.") % (CF().pname(r[1], r[0]) if not (r[1] as Dictionary).is_empty() else "?"), Color(1, 0.6, 0.5), 4.0)
			continue
		# Kage'nin iki yanında, biraz arkasında (kanon duruş)
		var side: Vector3 = back.cross(Vector3.UP).normalized() * (1.6 if i == 0 else -1.6)
		var off: Vector3 = back * 2.2 + side
		n.home = pp + off
		if n.global_position.distance_to(pp) > 60.0:
			var q: Vector3 = pp + off
			q.y = Game.jutsu_floor_at(q).y
			n.global_position = q
			n.target = null
		elif n.target == null:
			n.wander_to = pp + off
		i += 1


static func _spawn(key: String, at: Vector3) -> Node:
	var r := _rec(key)
	if (r[1] as Dictionary).is_empty():
		return null
	var e = CF().make_enemy(Progress.home(), String(r[0]), r[1])
	e.team = "player"
	e.set_meta("teammate", true)
	e.set_meta("respawn", false)
	e.set_meta("kage_guard", true)
	e.set_meta("on_talk", func(n): LazyFx.g("KageGuard").talk_to(n))
	Game.get_tree().current_scene.add_child(e)
	if e.nameplate:
		e.nameplate.modulate = Color(0.55, 0.85, 1.0)
	at.y = Game.jutsu_floor_at(at).y
	e.global_position = at
	e.home = at
	return e


static func _free(m: Dictionary) -> void:
	var n = m.get("node")
	if n != null and is_instance_valid(n) and not n.is_dead():
		n.queue_free()


static func despawn() -> void:
	for m in nodes:
		_free(m)
	nodes.clear()


## Korumayla konuşma (F): yanından ayır
static func talk_to(n: Node) -> void:
	var L = LazyFx.g("Lang")
	var t: String = Progress.kage_title(Progress.home())
	Hud.dialog(String(n.display_name), L.t(["Emredin, %s-sama.", "Yanınızdayız, %s-sama.", "Bir emriniz mi var, %s-sama?"].pick_random()) % t, [
		{"label": L.t("Yanımdan ayrılın, köyde kalın"), "cb": func():
			D()["on"] = false
			Hud.dialog(String(n.display_name), L.t("Anlaşıldı. Çağırdığınızda yanınızda oluruz (ANBU komutanına söylemeniz yeter)."), [])
			for m in nodes:
				var gn = m.get("node")
				if gn != null and is_instance_valid(gn) and not gn.is_dead():
					FX.smoke_puff(gn.global_position + Vector3.UP, 0.8, 8)
			despawn()},
		{"label": L.t("Devam edin"), "cb": func(): pass}])


## ANBU komutanından: korumaları bırak / geri çağır
static func options() -> Array:
	if not Kage.is_kage():
		return []
	var L = LazyFx.g("Lang")
	if bool(D()["on"]):
		return [{"label": L.t("Korumalarımı yanımdan ayır"), "cb": func():
			D()["on"] = false
			despawn()
			Hud.dialog(L.t("ANBU Komutanı"), L.t("Anlaşıldı. Korumalarınız köyde kalacak; çağırdığınızda yanınızda olurlar."), [])}]
	return [{"label": L.t("Korumalarımı yanıma ver"), "cb": func():
		D()["on"] = true
		_fill()
		Hud.dialog(L.t("ANBU Komutanı"), L.t("%s ve %s bundan sonra yanınızdan ayrılmayacak.") % (names() + ["?", "?"]).slice(0, 2), [])}]
