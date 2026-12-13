class_name WorldAssault
extends RefCounted
## Köy saldırısı (kullanıcı 2026-11-14: "en güçlü takıntılılar dünyayı tehdit etsin — Pain tarzı köy saldırısı, Kage suikastı,
## köy yıkımı"; karar: KALICI YIKIM + ONARIM).
## Güce takmış kişilerden köy yıkacak kadar güçlenen biri (WorldAmbition), KENDİ verisinden çıkan bir sebeple bir köye yürür:
## sırt çevirdiği köyünden hesap sormak, o köyde yaşayan bir jinchūriki'nin canavarı, bir Senju'nun hücreleri, bir Mangekyō
## sahibinin gözleri. Önce haberi gelir (gözcüler yürüyüşünü görür), LEAD kadar sonra saldırı köyün GERÇEK yerinde olur:
##  · oyuncu o köydeyse canlı sahne: saldıran kapıdan girer, köyün gerçek ninjaları ve Kage'si savunur
##  · değilse güçlere göre sonuçlanır
## Sonuç kalıcıdır: savunanlar ölür, Kage ölebilir (halef seçilir), köyün bir bölümü yıkıntıya döner (WorldDamage kalıcı
## yıkıntı bölgesi) ve REBUILD süresinde dışından içine doğru yeniden inşa edilir.
## Kayıt: Game.profile["assault"] = {"next": saat, "plan": {who, vid, why, kind, ref, at}, "ruins": [{vid, x, z, r, t, dur, by}]}

const LEAD_MIN := 300.0
const LEAD_MAX := 480.0
const GAP := 1800.0        # iki saldırı arası en az (dünya saati sn; 450 sn = 1 yıl)
const REBUILD := 1350.0    # yıkıntının tamamen onarılması: 3 yıl
const MIN_POWER := 230.0   # köy yıkacak güç (Kage ~200)
const WIPE_RATIO := 1.5    # köyü tamamen yok edebilmek için saldıranın köy savunmasına üstünlüğü
const WIPE_P := 0.12       # ezici zaferde köyün tamamen yok olma ihtimali (Pain'in Konoha'sı)
const LIVE_MAX := 420.0
static var live := {}      # canlı sahne: {who, vid, e, allies, t, zone, grow_t, max_r}


static func D() -> Dictionary:
	var pr: Dictionary = Game.profile
	if not pr.has("assault") or not pr["assault"] is Dictionary:
		pr["assault"] = {"next": Aging.clock() + GAP * randf_range(0.5, 1.0), "plan": {}, "ruins": []}
	return pr["assault"]


## Yaşayan yıkıntı bölgeleri (süresi dolan silinir). WorldDamage her yarım saniyede okur.
static func ruins() -> Array:
	if Game.profile.is_empty() or not Game.profile.has("assault"):
		return []
	var rs: Array = D()["ruins"]
	var now = Aging.clock()
	for z in rs.duplicate():
		if not z.get("perm", false) and now - float(z["t"]) >= float(z["dur"]):   # perm: yok edilmiş köy, yeniden kurulana kadar kalır
			rs.erase(z)
	return rs


## Bölgenin şu anki yarıçapı: onarım dışından içine doğru ilerler
static func ruin_r(z: Dictionary) -> float:
	if z.get("perm", false):
		return float(z["r"])
	return float(z["r"]) * clampf(1.0 - (Aging.clock() - float(z["t"])) / float(z["dur"]), 0.0, 1.0)


static func _add_ruin(vid: String, at: Vector3, r: float, by: String, is_live := false) -> Dictionary:
	D()["seq"] = int(D().get("seq", 0)) + 1
	var z = {"id": int(D()["seq"]), "vid": vid, "x": at.x, "z": at.z, "r": r, "t": Aging.clock(), "dur": REBUILD, "by": by}
	if is_live:
		z["live"] = true
	(D()["ruins"] as Array).append(z)
	return z


# ------------------------------------------------------------------ kim, nereye, neden
static func power(p: Dictionary) -> float:
	var k = int((p.get("eye", [0, 0]) as Array)[0])
	var x = float(p["level"])
	if k >= 5:
		x *= 1.25
	elif k == 4:
		x *= 1.1
	if WorldAmbition.beast_of(p) != "":
		x *= 1.3
	return x * (1.0 + 0.2 * WorldAmbition.ctrl_of(p).size())


static func _great(vid: String) -> bool:
	return vid in WorldPeople.MAJOR and not Game.village(vid).is_empty()


## Kişinin kendi hayatından çıkan saldırı sebepleri: [köy, sebep metni, tür, ilgili kayıt]
static func reasons(p: Dictionary) -> Array:
	var out = []
	var home = String(p["village"])
	var k = int((p.get("eye", [0, 0]) as Array)[0])
	if WorldPeople.is_rogue(p) and _great(home):
		out.append([home, "Sırt çevirdiği köyünden hesap sormaya geliyor.", "revenge", ""])
	var bs = TailedBeasts.beasts()
	if WorldAmbition.beast_of(p) == "" or (k >= 4 and WorldAmbition.ctrl_of(p).size() < int(WorldAmbition.CTRL_MAX.get(k, 0))):
		for id in bs:
			var b: Dictionary = bs[id]
			if String(b.get("state", "")) != "host":
				continue
			var h: Dictionary = b.get("host", {})
			var hv = String(h.get("village", ""))
			if h.get("rogue", false) or not _great(hv) or String(h.get("wp", "")) == String(p["id"]):
				continue
			out.append([hv, "%s'nin taşıyıcısının peşinde." % TailedBeasts._bname(id), "beast", String(id)])
	if k == 4 or k == 5:
		for q in WorldPeople.all().values():
			if q == p or not WorldPeople.alive(q) or WorldPeople.is_rogue(q) or not _great(String(q["village"])):
				continue
			if k == 4 and int((q.get("eye", [0, 0]) as Array)[0]) in [4, 5]:
				out.append([String(q["village"]), "%s'nin gözlerini istiyor." % String(q["name"]), "eyes", String(q["id"])])
			elif k == 5 and String(q.get("clan", "")) == "senju":
				out.append([String(q["village"]), "Senju %s'nin hücrelerini istiyor." % String(q["name"]), "cells", String(q["id"])])
	return out


static func candidates() -> Array:
	return WorldAmbition.people().filter(func(p): return not p.get("missing", false) and not p.has("run") and String(p.get("kage", "")) == "" and power(p) >= MIN_POWER and not reasons(p).is_empty())


## Dünya turu: sırası gelmişse yıkacak güce ulaşmış biri bir köye yürümeye karar verir
static func world_tick() -> void:
	var d = D()
	if not (d["plan"] as Dictionary).is_empty() or not live.is_empty() or Aging.clock() < float(d["next"]):
		return
	var cs = candidates()
	if cs.is_empty():
		return
	cs.sort_custom(func(a, b): return power(a) > power(b))
	plan(cs[0], randf_range(LEAD_MIN, LEAD_MAX))


static func plan(p: Dictionary, lead: float, vid := "") -> bool:
	var rs = reasons(p)
	if vid != "":
		rs = rs.filter(func(r): return String(r[0]) == vid)
	if rs.is_empty():
		return false
	var r: Array = rs.pick_random()
	D()["plan"] = {"who": String(p["id"]), "vid": String(r[0]), "why": String(r[1]), "kind": String(r[2]), "ref": String(r[3]), "at": Aging.clock() + lead}
	var vn = WorldPeople.vname(String(r[0]))
	WorldPeople.log_event(p, "%s'e doğru yürüyüşe geçti" % vn)
	var text = "%s, %s'e doğru yürüyor. %s Köy alarmda." % [String(p["name"]), vn, String(r[1])]
	WorldNews.headline(text, Color(1.0, 0.4, 0.35))
	if String(r[0]) == Progress.home():
		Hud.banner("KÖYÜN TEHLİKEDE", "%s %s'e yürüyor. %s" % [String(p["name"]), vn, String(r[1])], Color(1.0, 0.35, 0.3))
		Journal.add("%s köyüme doğru yürüyor. %s" % [String(p["name"]), String(r[1])], "milestone")
	return true


## Oyuncu bu köydeki bir binanın içinde mi (kapının dış konumu; değilse INF). Bina içindeki oyuncu iç mekân sahnesine
## taşındığı için köyün dışında sayılıyordu: saklanmak saldırıyı "uzaklaştı" diye bitiriyordu.
static func _hide_pos(vid: String) -> Vector3:
	var I = Interiors.inst
	if I == null or I.inside == "" or I.door.is_empty():
		return Vector3.INF
	var dp: Vector3 = I.door.get("out", I.door["pos"])
	var v = Game.village(vid)
	if v.is_empty() or Game.to_map(dp).distance_to(Vector2(v["x"], v["y"])) > float(v["r"]) * 1.15:
		return Vector3.INF
	return dp


static func _player_in(vid: String, k := 1.15) -> bool:
	var v = Game.village(vid)
	if v.is_empty() or Game.player == null:
		return false
	if _hide_pos(vid) != Vector3.INF:
		return true
	return Game.to_map(Game.player.global_position).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * k


## Her kare: saldırı saati geldiyse vurur; canlı sahneyi izler
static func tick(dt: float) -> void:
	if Game.profile.is_empty() or Game.player == null:
		return
	if not live.is_empty():
		_live_tick(dt)
		return
	if not Game.profile.has("assault"):
		return
	var pl: Dictionary = D()["plan"]
	if pl.is_empty() or Aging.clock() < float(pl["at"]):
		return
	var p = WorldPeople.get_p(String(pl["who"]))
	if p.is_empty() or not WorldPeople.alive(p) or p.get("missing", false):
		D()["plan"] = {}
		return
	var vid = String(pl["vid"])
	if _player_in(vid):
		if Missions.quiet():
			return   # oyuncu o köyde bir işin ortasında: saldıran iş bitene dek kapıya dayanmaz (görev sırasında olay yok)
		_live(p, pl)
	else:
		# saldıran o anda oyuncunun yanında, köyden uzakta sahnedeyse (oyuncu onu kovalıyor / dövüşüyor) aynı anda köyü yıkamaz:
		# kişi gerçek yerindedir, saldırı ertelenir (oyuncu 2026-12-12: "lideri Konoha'dan uzakta kovalarken Konoha'yı ekran dışında yok etti")
		var w = WorldPeople._active.get(String(pl["who"]))
		var body = w.get_ref() if w != null else null
		if body != null and is_instance_valid(body) and not body.is_dead():
			pl["at"] = Aging.clock() + 60.0
			return
		_abstract(p, pl, 1.0, {})
	D()["plan"] = {}


# ------------------------------------------------------------------ sonuç
static func _kage_lv(vid: String) -> float:
	if Kage.is_kage() and vid == Progress.home():
		return 0.0   # Kage oyuncu ve köyde değil: köy lidersiz savunur
	for q in WorldPeople.all().values():
		if String(q.get("kage", "")) == vid and WorldPeople.alive(q):
			return maxf(200.0, float(q["level"]))
	return 200.0


static func _gate_dir(vid: String) -> Vector2:
	var gates: Array = Game.village(vid).get("gates", [180.0])
	var g = deg_to_rad(float(gates.pick_random())) if not gates.is_empty() else randf() * TAU
	return Vector2(sin(g), cos(g))


## Güçlere göre sonuç. zone verilmişse (canlı sahneden kalan) yeni bölge açılmaz, o büyür.
static func _abstract(p: Dictionary, pl: Dictionary, bonus: float, zone: Dictionary) -> void:
	var vid = String(pl["vid"])
	var v = Game.village(vid)
	var vn = WorldPeople.vname(vid)
	var nm = String(p["name"])
	var defs: Array = WorldDay.war_party(vid, 8)
	var dv = _kage_lv(vid)
	for q in defs:
		dv += float(q["level"]) * 0.3
	var ratio = power(p) * randf_range(0.8, 1.2) * bonus / maxf(1.0, dv * randf_range(0.8, 1.2))
	var vr = float(v["r"])
	var c = Vector2(v["x"], v["y"])
	var dir = _gate_dir(vid)
	var r: float
	var depth: float
	var dead_n: int
	var kage_p: float
	var die_p: float
	if ratio < 0.8:
		r = randf_range(40.0, 55.0); depth = 0.78; dead_n = randi_range(1, 2); kage_p = 0.0; die_p = 0.5
	elif ratio < 1.2:
		r = randf_range(80.0, 110.0); depth = 0.5; dead_n = randi_range(3, 5); kage_p = 0.3; die_p = 0.35
	else:
		r = minf(vr * 0.45, randf_range(140.0, 190.0)); depth = 0.2; dead_n = randi_range(6, 9); kage_p = 0.7; die_p = 0.0
	if zone.is_empty():
		zone = _add_ruin(vid, Game.from_map(c + dir * vr * depth), r, nm)
	else:
		zone["r"] = maxf(float(zone["r"]), r)
		zone["t"] = Aging.clock()
	# Pain tarzı tam yıkım (2026-11-28 madde 36: "güçlü NPC'ler köye saldırınca düşük ihtimalle köyü yok edebilsin"):
	# ezici üstünlükte küçük ihtimal; senin Kage olduğun köy bu yoldan düşmez (orada savaşa sen çıkarsın)
	var wipe: bool = ratio >= WIPE_RATIO and randf() < WIPE_P and not (Kage.is_kage() and vid == Progress.home()) 		and not LazyFx.g("VillageFall").down(vid) and OS.get_environment("NOWIPE") != "1" or OS.get_environment("WIPE") == "1"
	if wipe:
		dead_n = defs.size()   # savunmaya çıkan herkes düşer
		kage_p = 0.0           # Kage'nin ölümü aşağıda: yerine kimse seçilmez (köy yok)
		die_p = 0.0
	defs.shuffle()
	var fallen = []
	for q in defs.slice(0, dead_n):
		WorldPeople._die(q, "%s saldırısında köyünü savunurken öldü" % WorldNews.sfx(nm, "in"))
		fallen.append(String(q["name"]))
	var kage_dead = false
	if randf() < kage_p and not (Kage.is_kage() and vid == Progress.home()):
		kage_dead = true
		Kage.kage_killed(vid, false)
	# Kage ölünce köy düşebilir (2026-12-06 Discord): ezici olmasa da üstün saldıran Kage'yi öldürdüyse
	if not wipe and kage_dead and ratio >= 1.2 and randf() < 0.35 and not LazyFx.g("VillageFall").down(vid) and OS.get_environment("NOWIPE") != "1":
		wipe = true
	var txt: String
	if randf() < die_p and not wipe:
		WorldPeople._die(p, "%s saldırısında öldürüldü" % vn)
		var be = WorldPeople.bingo_of(p)
		if not be.is_empty():
			be["status"] = "dead"
		txt = "%s, %s'e saldırdı ve köyün ninjaları tarafından öldürüldü. Köyün bir mahallesi yıkıldı, %d ninja öldü." % [nm, vn, fallen.size()]
	else:
		p["level"] = mini(320, int(p["level"]) + randi_range(4, 10))
		WorldAmbition._crime(p, "%s'e saldırdı; %d ninja öldü%s" % [vn, fallen.size(), ", Kage'yi öldürdü" if kage_dead else ""])
		if ratio >= 0.8:
			_spoils(p, pl)
		if ratio < 0.8:
			txt = "%s, %s'e saldırdı; püskürtüldü ama kaçmayı başardı. %d ninja öldü." % [nm, vn, fallen.size()]
		elif ratio < 1.2:
			txt = "%s, %s'e saldırdı. Köyün büyük bir bölümü yıkıldı, %d ninja öldü; saldıran çekildi." % [nm, vn, fallen.size()]
		else:
			txt = "%s, %s'i yerle bir etti. Köyün yarısı yıkıntı, %d ninja öldü. Kimse onu durduramadı." % [nm, vn, fallen.size()]
	if wipe:
		D()["ruins"].erase(zone)   # kısmi yıkıntı bölgesi kalkar: tüm köyü tek "tam yıkım" bölgesi kaplar (ikisi üst üste binince binalar ayakta kalıyordu)
		LazyFx.g("VillageFall").destroy(vid, nm)
		WorldAmbition._crime(p, "%s'i haritadan sildi" % vn)
		txt = "%s, %s'i haritadan sildi. Kage ve köyü savunan %d ninja öldü; sağ kalanlar başka köylere sığındı." % [nm, vn, fallen.size()]
		_announce(vid, "%s YOK OLDU" % vn.to_upper(), txt)
		D()["next"] = Aging.clock() + GAP * randf_range(0.8, 1.4)
		return
	_announce(vid, "%s SALDIRIYA UĞRADI" % vn.to_upper(), txt)
	D()["next"] = Aging.clock() + GAP * randf_range(0.8, 1.4)


## Saldıran istediğini alır: canavar (taşıyıcı ölür), gözler, hücreler
static func _spoils(p: Dictionary, pl: Dictionary) -> void:
	var ref = String(pl.get("ref", ""))
	match String(pl.get("kind", "")):
		"beast":
			var b: Dictionary = TailedBeasts.beasts().get(ref, {})
			if String(b.get("state", "")) == "host" and String((b.get("host", {}) as Dictionary).get("wp", "")) != String(p["id"]):
				WorldAmbition.claim(p, ref)
		"eyes":
			var q = WorldPeople.get_p(ref)
			if not q.is_empty() and WorldPeople.alive(q) and int(p["eye"][0]) == 4:
				p["eye"] = [5, 3]
				WorldPeople._die(q, "Gözleri için %s tarafından öldürüldü" % String(p["name"]))
				WorldAmbition._crime(p, "%s'yi öldürüp gözlerini nakletti: Ebedi Mangekyō Sharingan" % String(q["name"]))
				WorldPeople._learn(p)
		"cells":
			var q2 = WorldPeople.get_p(ref)
			if not q2.is_empty() and WorldPeople.alive(q2) and int(p["eye"][0]) == 5:
				p["eye"] = [6, 3]
				WorldPeople._die(q2, "Hücreleri için %s tarafından öldürüldü" % String(p["name"]))
				WorldAmbition._crime(p, "Senju %s'yi öldürüp hücrelerini kendine nakletti: Rinnegan uyandı" % String(q2["name"]))
				WorldPeople._learn(p)


static func _announce(vid: String, title: String, text: String) -> void:
	Hud.banner(title, text, Color(1.0, 0.35, 0.3))
	WorldNews.headline(text, Color(1.0, 0.45, 0.4))
	if vid == Progress.home():
		Journal.add(text, "milestone")


# ------------------------------------------------------------------ canlı sahne (oyuncu o köyde)
static func _live(p: Dictionary, pl: Dictionary) -> void:
	var vid = String(pl["vid"])
	var v = Game.village(vid)
	var c = Vector2(v["x"], v["y"])
	var dir = _gate_dir(vid)
	var at = Missions.open_ground(Game.from_map(c + dir * float(v["r"]) * 0.86), 40.0)
	var inward = Game.from_map(c) - at
	inward.y = 0
	inward = inward.normalized() if inward.length() > 1.0 else Vector3.FORWARD
	var zone = _add_ruin(vid, at + inward * 45.0, 42.0, String(p["name"]), true)
	zone["r_max"] = clampf(power(p) * 0.36, 70.0, 150.0)
	live = {"who": String(p["id"]), "vid": vid, "plan": pl.duplicate(), "e": null, "allies": [], "t": 0.0, "zone": zone, "grow_t": 22.0, "max_r": float(zone["r_max"]), "in": inward, "at": at, "on": false}
	Game.profile["waypoint"] = [at.x, at.y, at.z, "Olay: Köy Saldırısı"]
	Game.profile["track"] = "waypoint"
	if Game.world and Game.world.env:
		Game.world.env.add_shake(1.4)
	Sfx.play("boom", null, 1.0, 0.5)
	Hud.banner("%s SALDIRIYOR" % String(p["name"]).to_upper(), "%s'in kapısını yıktı. %s" % [WorldPeople.vname(vid), String(pl["why"])], Color(1.0, 0.3, 0.25))


## Dövüşçüler oyuncu savaş alanına yaklaşınca sahneye çıkar (uzaktaki dövüşçü işlemez: 1 km ötede kimse vuruşmuyordu).
## Oyuncu hiç gelmezse saldırı FAR_MAX sonra güçlere göre biter; o sırada yıkım büyümeye devam eder.
const NEAR := 320.0
const FAR_MAX := 150.0
static func _enter() -> void:
	var p = WorldPeople.get_p(String(live["who"]))
	var vid = String(live["vid"])
	var at: Vector3 = live["at"]
	var inward: Vector3 = live["in"]
	var tree = Game.player.get_tree()
	var e = Enemy.new()
	e.setup(WorldPeople.arch_of(p))
	tree.current_scene.add_child(e)
	var q0 = Missions.open_ground(at + inward * 30.0, 25.0)
	e.global_position = q0
	e.home = q0
	live["e"] = e
	live["on"] = true
	var guards: Array = WorldDay.war_party(vid, 8, false)
	for wp in guards:
		var d: Enemy = Kage._real_ninja(wp, "player")
		tree.current_scene.add_child(d)
		var q = Missions.open_ground(at + inward * randf_range(48.0, 62.0) + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14)), 25.0)
		d.global_position = q
		d.home = q
		d.wander_to = q0
		WorldPeople.log_event(wp, "Köyü %s saldırısına karşı savundu" % WorldNews.sfx(String(p["name"]), "in"))
		(live["allies"] as Array).append(d)
	if not (Kage.is_kage() and vid == Progress.home()):
		var kg: Enemy = Orgs.kage_fighter(vid)
		kg.team = "player"
		kg.set_meta("teammate", true)
		kg.set_meta("respawn", false)
		kg.remove_meta("village_guard")
		kg.remove_meta("faction")
		kg.display_name = Kage.kage_name(vid)
		var q2 = Missions.open_ground(at + inward * 66.0, 25.0)
		kg.global_position = q2
		kg.home = q2
		kg.wander_to = q0
		(live["allies"] as Array).append(kg)
		live["kage"] = kg


static func _live_tick(dt: float) -> void:
	live["t"] = float(live["t"]) + dt
	# yıkım saldıranla birlikte büyür (oyuncu görse de görmese de)
	live["grow_t"] = float(live["grow_t"]) - dt
	if float(live["grow_t"]) <= 0.0:
		live["grow_t"] = 22.0
		var z: Dictionary = live["zone"]
		if float(z["r"]) < float(live["max_r"]):
			z["r"] = minf(float(live["max_r"]), float(z["r"]) + 14.0)
			z["t"] = Aging.clock()
			if Game.world and Game.world.env and (live["at"] as Vector3).distance_to(Game.player.global_position) < 250.0:
				Game.world.env.add_shake(0.6)
	if not live["on"]:
		if (live["at"] as Vector3).distance_to(Game.player.global_position) < NEAR and not Missions.quiet():
			_enter()
		elif float(live["t"]) > FAR_MAX or not _player_in(String(live["vid"]), 1.6):
			_live_end("away")
		return
	var e = live["e"]
	if not is_instance_valid(e) or e.is_dead():
		_live_end("dead")
		return
	if float(live["t"]) > LIVE_MAX or not _player_in(String(live["vid"]), 1.6):
		_live_end("away")
		return
	var allies: Array = (live["allies"] as Array).filter(func(d): return is_instance_valid(d) and not d.is_dead())
	# savunanlar boşta beklemez; saldıran da en yakın savunana / oyuncuya döner
	for d in allies:
		if d.target != null and is_instance_valid(d.target) and not d.target.is_dead():
			continue
		d.home = e.global_position
		if d.global_position.distance_to(e.global_position) < 45.0:
			d.target = e
			d.state = "chase"
		else:
			d.wander_to = e.global_position
	# saklanılan bina (2026-12-05 Cottos fikri): oyuncu bir binaya girip beklerse saldıran binayı dışarıdan yıkar
	var hp0: Vector3 = _hide_pos(String(live["vid"]))
	if hp0 != Vector3.INF:
		var near_b: bool = e.global_position.distance_to(hp0) < 70.0
		if near_b:
			live["hide_t"] = float(live.get("hide_t", 0.0)) + dt
		else:   # binaya yürür: oyuncu içerideyken uzaktaki dövüşçü uyur, bu yüzden saldıran saniyede ~9 m elle ilerletilir (içeriden görünmez)
			live["hide_walk"] = float(live.get("hide_walk", 0.0)) - dt
			if float(live["hide_walk"]) <= 0.0:
				live["hide_walk"] = 1.0
				var to2: Vector3 = hp0 - e.global_position
				to2.y = 0.0
				var nx: Vector3 = Missions.open_ground(e.global_position + to2.normalized() * minf(9.0, to2.length()), 6.0)
				e.target = null
				e.state = "idle"
				e.global_position = nx
				e.home = nx
				e.wander_to = nx
		if near_b and float(live["hide_t"]) > 6.0:
			live["hide_t"] = -30.0
			_bomb_hideout(e, hp0)
		return
	live["hide_t"] = 0.0
	_march(dt, e)
	if live.is_empty():
		return   # köy düştü (sahne bitti)
	if e.target == null or not is_instance_valid(e.target) or e.target.is_dead():
		var best: Node3D = null
		var bd = 35.0   # yakındakine döner; uzaktakiler için yürüyüşünü sürdürür (eskiden 90 m)
		for d in allies + [Game.player]:
			var dd = e.global_position.distance_to(d.global_position)
			if dd < bd:
				bd = dd
				best = d
		if best != null:
			e.target = best
			e.state = "chase"


## Saklanılan binayı yıkar: canavar taşıyan saldıran Kuyruklu Canavar Topu atar (canavarın kendi tekniği), öteki kendi
## gücüyle duvarı indirir. Bina gerçekten yıkılır (önemli bina da: "total" yıkıntı bölgesi), oyuncu enkazın içinden fırlar.
static func _bomb_hideout(e: Node3D, at: Vector3) -> void:
	var vid := String(live["vid"])
	var p = WorldPeople.get_p(String(live["who"]))
	var nm := String(p.get("name", "?"))
	var bijuu: bool = WorldAmbition.beast_of(p) != ""
	var z = _add_ruin(vid, at, 16.0, nm, true)
	z["total"] = true
	var tr: Array = live.get("trail", [live["zone"]])
	tr.append(z)
	live["trail"] = tr
	Hud.banner(Lang.t("BİNA YIKILIYOR"), (Lang.t("%s saklandığın binaya Kuyruklu Canavar Topu attı!") if bijuu else Lang.t("%s saklandığın binayı yıktı!")) % nm, Color(1.0, 0.3, 0.25))
	Interiors.inst.exit()
	var pl = Game.player
	pl.get_tree().create_timer(1.15).timeout.connect(func():
		if pl == null or not is_instance_valid(pl) or pl.is_dead():
			return
		if bijuu:
			LazyFx.g("BijudamaFX").explode(at, 12.0)
		if Game.world and Game.world.env:
			Game.world.env.add_shake(1.6)
		Sfx.play("boom", at, 0.8, 1.0)
		pl.take_hit({"dmg": pl.max_hp * (0.45 if bijuu else 0.25), "attacker": e if is_instance_valid(e) else null, "kind": "heavy", "knock": 26.0, "launch": 10.0})
		if is_instance_valid(e):
			e.target = pl
			e.state = "chase")


## Saldıran kapıda kalmaz (2026-12-06 Discord iyifiqirovic.png): dövüşmediği anlarda köyün merkezine doğru yürür, yıkım izi
## peşinden gelir (her ~40 m'de yeni yıkıntı bölgesi). Kage savunurken öldüyse ve saldıran meydana varıp CENTER_HOLD kadar
## orada kalırsa köy düşer (VillageFall.destroy: oyuncunun köyüyse kamp). Oyuncunun Kage olduğu köy bu yoldan düşmez.
const CENTER_HOLD := 25.0
static func _march(dt: float, e: Node3D) -> void:
	var vid = String(live["vid"])
	var VF = LazyFx.g("VillageFall")
	var vc: Vector3 = VF.center(vid)
	var vr = float(Game.village(vid)["r"])
	var engaged: bool = e.target != null and is_instance_valid(e.target) and not e.target.is_dead() and e.global_position.distance_to(e.target.global_position) < 35.0
	live["march_t"] = float(live.get("march_t", 3.0)) - dt
	var to: Vector3 = vc - e.global_position
	to.y = 0.0
	if not engaged and float(live["march_t"]) <= 0.0:
		live["march_t"] = 4.0
		if e.target != null and is_instance_valid(e.target) and e.global_position.distance_to(e.target.global_position) > 35.0:
			e.target = null   # uzaktaki hedefi kovalamaz (havada / çatıda bekleyen oyuncu yürüyüşü durduruyordu): köyün içine yürür
			e.state = "idle"
		if to.length() > 12.0:
			var nxt: Vector3 = Missions.open_ground(e.global_position + to.normalized() * minf(26.0, to.length()), 10.0)
			e.home = nxt
			e.wander_to = nxt
	# yıkım izi saldıranla birlikte ilerler
	var tr: Array = live.get("trail", [live["zone"]])
	live["trail"] = tr
	var lz: Dictionary = tr[tr.size() - 1]
	if Vector2(e.global_position.x - float(lz["x"]), e.global_position.z - float(lz["z"])).length() > 40.0:
		var nz = _add_ruin(vid, e.global_position, 38.0, String(e.get("display_name")) if e.get("display_name") != null else "", true)
		tr.append(nz)
		if Game.world and Game.world.env and e.global_position.distance_to(Game.player.global_position) < 250.0:
			Game.world.env.add_shake(0.5)
	# Kage savunmada düştü mü
	var kg = live.get("kage")
	if not bool(live.get("kage_dead", false)) and live.has("kage") and (not is_instance_valid(kg) or kg.is_dead()):   # silinmiş nesne null'a eşit görünür
		live["kage_dead"] = true
		Kage.kage_killed(vid, false)
		Hud.banner(Lang.t("KAGE DÜŞTÜ"), Lang.t("Köyün Kage'si savunurken öldü. Saldıran meydana ulaşırsa köy düşecek!"), Color(1.0, 0.35, 0.3))
	if to.length() < vr * 0.18:
		live["center_t"] = float(live.get("center_t", 0.0)) + dt
		if bool(live.get("kage_dead", false)) and float(live["center_t"]) > CENTER_HOLD and not (Kage.is_kage() and vid == Progress.home()) and not VF.down(vid):
			var p = WorldPeople.get_p(String(live["who"]))
			var nm = String(p.get("name", "?"))
			var lv = live
			live = {}
			for z in lv.get("trail", []):
				D()["ruins"].erase(z)   # parça yıkıntılar tek "tam yıkım" bölgesine katılır
			for d in lv["allies"]:
				if is_instance_valid(d) and not d.is_dead():
					d.queue_free()
			if is_instance_valid(e):
				e.queue_free()   # saldıran işini bitirip gider
			if Game.profile.has("waypoint") and String(Game.profile["waypoint"][3]) == "Olay: Köy Saldırısı":
				Game.profile.erase("waypoint")
				Game.profile["track"] = ""
			if not p.is_empty():
				WorldAmbition._crime(p, "%s'i yerle bir etti" % WorldPeople.vname(vid))
				_spoils(p, lv["plan"])
			VF.destroy(vid, nm)
			if vid != Progress.home():
				_announce(vid, "%s YOK OLDU" % WorldPeople.vname(vid).to_upper(), "%s, %s'in meydanına ulaştı ve köyü yerle bir etti." % [nm, WorldPeople.vname(vid)])
			D()["next"] = Aging.clock() + GAP * randf_range(0.8, 1.4)


## Oyuncu canlı sahnede yenildi: saldırı onsuz sürer ve güçlere göre biter
static func player_defeated() -> void:
	if not live.is_empty():
		_live_end("lost")


static func _live_end(kind: String) -> void:
	var lv = live
	live = {}
	var p = WorldPeople.get_p(String(lv["who"]))
	var vid = String(lv["vid"])
	var zone: Dictionary = lv["zone"]
	zone.erase("live")
	zone.erase("r_max")
	for z in lv.get("trail", []):
		z.erase("live")
	for d in lv["allies"]:
		if is_instance_valid(d) and not d.is_dead():
			d.queue_free()
	if Game.profile.has("waypoint") and String(Game.profile["waypoint"][3]) == "Olay: Köy Saldırısı":
		Game.profile.erase("waypoint")
		Game.profile["track"] = ""
	var e = lv["e"]
	if kind == "dead":
		if not p.is_empty() and WorldPeople.alive(p):
			WorldPeople._die(p, "%s saldırısında öldürüldü" % WorldPeople.vname(vid))
		var be = WorldPeople.bingo_of(p) if not p.is_empty() else {}
		if not be.is_empty():
			be["status"] = "dead"
		Missions._rep(vid, 40)
		_announce(vid, "KÖY KURTULDU", "%s, %s'e saldırırken öldürüldü. Yıkılan mahalle yeniden inşa edilecek." % [String(p.get("name", "Saldıran")), WorldPeople.vname(vid)])
		D()["next"] = Aging.clock() + GAP * randf_range(0.8, 1.4)
		return
	if e != null and is_instance_valid(e):
		e.queue_free()
	if not p.is_empty() and WorldPeople.alive(p):
		_abstract(p, lv["plan"], 1.1 if kind == "lost" else 1.0, zone)
