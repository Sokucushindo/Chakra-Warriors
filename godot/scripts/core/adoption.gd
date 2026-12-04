class_name Adoption
extends RefCounted
## Evlat edinme (Discord önerisi 2026-12-03: "şehir yetimleri, önce arkadaş ol, bağ yeterince yükselince evlat edin; büyüyünce yolunu devralsın").
## · Yetimler dünya verisinden: anne de baba da ölmüş GERÇEK dünya çocukları (WorldKin çocukları; savaş, görev, yaşlılık...). Kalıp liste yok;
##   köyünde yetim yoksa yuvada çocuk da yoktur.
## · Gündüz ev köyünün akademisinin yanındaki yuva bahçesinde oynarlar; başlarında Shūdō Zukin'li yuva annesi (kanon: Konoha yetimhanesi).
## · Bağ: kovalamaca (koşan çocuğu süresi içinde yakala), dango ısmarla. Bağ 60'ı geçince "Evlat edin": çocuk evine taşınır, kendi
##   çocuğun gibi büyür (ders, akademi, mezuniyet), mezun olunca yolunun mirasçısı olabilir (Lineage.heirs).
## · Dünya da evlat edinir (AI eşitliği): çocuksuz evli dünya çiftleri zamanla aynı köyün yetimini yanına alır.

const BOND_ADOPT := 60
const PLAY_CD := 150.0
const SNACK_CD := 300.0
const SNACK_COST := 30
const TAG_TIME := 12.0
const SHOW_R := 70.0

static var nodes: Array = []        # yuva bahçesindeki düğümler (bakıcı + çocuklar)
static var _spot := Vector3.INF
static var _t := 0.0
static var _tag: Dictionary = {}    # {node, kid_id, t}
static var _wt := 0.0


static func pr() -> Dictionary:
	return Game.profile


static func L():
	return LazyFx.g("Lang")


static func WK():
	return LazyFx.g("WorldKin")


## Yetim mi: iki ebeveyni de hayatta değil (kaydı silinmiş ebeveyn de ölü sayılır)
static func is_orphan(k: Dictionary) -> bool:
	if String(k.get("adopted_by", "")) != "":
		return false
	for pid in [String(k.get("fa", "")), String(k.get("mo", ""))]:
		var q: Dictionary = WorldPeople.get_p(pid)
		if not q.is_empty() and WorldPeople.alive(q):
			return false
	return true


static func orphans(vid: String) -> Array:
	var o: Array = []
	for k in WK().D()["kids"].values():
		if String(k.get("village", "")) == vid and is_orphan(k):
			o.append(k)
	return o


static func bond(kid_id: String) -> int:
	return int((pr().get("orphan_bond", {}) as Dictionary).get(kid_id, 0))


static func add_bond(kid_id: String, n: int) -> void:
	if not pr().has("orphan_bond"):
		pr()["orphan_bond"] = {}
	pr()["orphan_bond"][kid_id] = clampi(bond(kid_id) + n, 0, 100)


static func _cd_ok(kid_id: String, what: String, cd: float) -> bool:
	var m: Dictionary = pr().get("orphan_cd", {})
	return Time.get_unix_time_from_system() - float(m.get(kid_id + what, -1e9)) >= cd


static func _mark(kid_id: String, what: String) -> void:
	if not pr().has("orphan_cd"):
		pr()["orphan_cd"] = {}
	pr()["orphan_cd"][kid_id + what] = Time.get_unix_time_from_system()


# ------------------------------------------------------------------ dünya
## Dünya turu (WorldPeople her 90 sn): çocuksuz evli dünya çifti köyünün bir yetimini evlat edinir
static func world_tick(_dt: float) -> void:
	for k in WK().D()["kids"].values():
		if not is_orphan(k) or randf() > 0.04:
			continue
		var vid = String(k.get("village", ""))
		for p in WorldPeople.all().values():
			if String(p.get("village", "")) != vid or not WorldPeople.alive(p) or WorldPeople.is_rogue(p) or String(p.get("spouse", "")) == "":
				continue
			if not WK().kids_of(p).is_empty():
				continue
			var sp: Dictionary = WorldPeople.get_p(String(p["spouse"]))
			if sp.is_empty() or not WorldPeople.alive(sp):
				continue
			var fem = bool(p.get("female", false))
			k["fa"] = String(sp["id"]) if fem else String(p["id"])
			k["mo"] = String(p["id"]) if fem else String(sp["id"])
			k["adopted_by"] = String(p["id"])
			if k.get("orphan", false):
				var wr: Dictionary = LazyFx.g("WarHome").rec(vid)
				wr["orphans"] = maxi(0, int(wr["orphans"]) - 1)
			WorldPeople.log_event(p, "%s adlı yetimi evlat edindi" % String(k["name"]))
			WorldPeople.log_event(sp, "%s adlı yetimi evlat edindi" % String(k["name"]))
			break


# ------------------------------------------------------------------ yuva bahçesi
## Her kare (WorldPeople.tick): ev köyünde gündüz akademinin yanındaki bahçede yetimler oynar
static func tick(dt: float) -> void:
	_t -= dt
	if not _tag.is_empty():
		_tag_tick(dt)
	if _t > 0.0:
		return
	_t = 1.5
	var pl = Game.player
	if pl == null or pr().is_empty():
		return
	nodes = nodes.filter(func(n): return is_instance_valid(n))
	var want = not HomeLife.night() and not Orgs.is_rogue() and not Orgs.blood_on() and not Missions.quiet() and LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) == Progress.home()
	if want and _spot == Vector3.INF:
		_spot = _find_spot()
	if want and _spot != Vector3.INF and pl.global_position.distance_to(_spot) < SHOW_R:
		if nodes.is_empty():
			_spawn()
	elif not nodes.is_empty() and (not want or pl.global_position.distance_to(_spot) > SHOW_R + 30.0):
		clear()


static func _find_spot() -> Vector3:
	var ac: Vector3 = Exams.find_point(["academy"])
	if ac == Vector3.ZERO:
		return Vector3.INF
	var v = Game.village(Progress.home())
	var c = Game.from_map(Vector2(float(v.get("x", 0)), float(v.get("y", 0))))
	var to_c = c - ac
	to_c.y = 0
	var side = Vector3(-to_c.z, 0, to_c.x).normalized() if to_c.length() > 1.0 else Vector3.RIGHT
	var p = ac + side * 22.0 + to_c.normalized() * 8.0
	p.y = Game.ground_height(p.x, p.z)
	return p


static func clear() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	nodes.clear()
	_tag = {}


static func _spawn() -> void:
	var list = orphans(Progress.home())
	list.sort_custom(func(a, b): return bond(String(a["id"])) > bond(String(b["id"])))
	var tree = Game.player.get_tree()
	# bakıcı: yuva annesi (Shūdō Zukin)
	var cg = Villager.new()
	cg.role = "teacher"
	cg.display_override = L().t("Yuva Annesi")
	var cl = CharacterModel.default_look()
	cl["gender"] = "f"
	cl["age"] = "adult"
	cl.merge((Gear.ITEMS["shudo_zukin"]["look"] as Dictionary).duplicate(), true)   # yetimhane rahibelerinin başlığı
	cg.look_extra = cl
	cg.lines_override = [L().t("Bu çocukların kimsesi yok. Biri onlarla oynasa yüzleri güler."), L().t("Her biri bir savaşın, bir görevin bıraktığı yük... Ama hepsi umut dolu."),
		L().t("Bir çocuğu evlat edinmek istersen önce seni tanısın, sana güvensin.")] if not list.is_empty() else [L().t("Şu an yuvada çocuk yok, hepsi bir yuvaya kavuştu. Köyde biri kimsesiz kalırsa buraya gelir.")]
	tree.current_scene.add_child(cg)
	cg.global_position = _spot
	cg.home = _spot
	cg.goal = _spot
	cg.wander_r = 3.0
	nodes.append(cg)
	var i := 0
	for k in list.slice(0, 4):
		var kv = _kid_node(k)
		tree.current_scene.add_child(kv)
		var at = _spot + Vector3(cos(i * 1.9) * 4.0, 0, sin(i * 1.9) * 4.0)
		at.y = Game.ground_height(at.x, at.z)
		kv.global_position = at
		kv.home = _spot
		kv.goal = at
		nodes.append(kv)
		i += 1


static func _kid_node(k: Dictionary) -> Villager:
	var kv = Villager.new()
	kv.role = "kid"
	var vid = String(k.get("village", Progress.home()))
	var lk = CharacterModel.default_look()
	lk.merge(Outfits.roll("kid", vid), true)
	var kl: Dictionary = k.get("look", {})
	for key in kl:
		var v = kl[key]
		if v != null:
			lk[key] = Color.html(v) if v is String and v.length() == 6 and v.is_valid_hex_number() else v
	lk["gender"] = "f" if k.get("female", false) else "m"
	lk["hair_style"] = String(ClanWorld.clan_look(String(k.get("clan", "")), "genin", vid, bool(k.get("female", false)), "child").get("hair_style", "diken"))
	if CharacterModel.CLAN_FACE_PAINT.has(String(k.get("clan", ""))):
		lk["face_paint"] = CharacterModel.CLAN_FACE_PAINT[String(k["clan"])]
	lk["age"] = "child"
	lk["keep_hair"] = true
	kv.look_extra = lk
	# görünen hâl kalıcı (2026-12-05 oyuncu bildirimi: sarı saçlı yetim evlat edinilince başka birine dönüştü): rastgele gelen
	# saç / ten / göz / yüz kayda yazılır; her doğuşta ve evlat edinmede aynı çocuk
	var kl2: Dictionary = k.get("look", {})
	for key in ["hair", "skin", "eye", "face", "face_id", "face_v", "eye_art", "face_mark", "hair2"]:
		if not kl2.has(key) and lk.has(key) and lk[key] != null:
			kl2[key] = (lk[key] as Color).to_html(false) if lk[key] is Color else lk[key]
	k["look"] = kl2
	kv.display_override = String(k["name"])
	kv.lines_override = _kid_lines(k)
	kv.set_meta("orphan_kid", String(k["id"]))
	return kv


static func _kid_lines(k: Dictionary) -> Array:
	var b = bond(String(k["id"]))
	var who: Array = []
	for pid in [String(k.get("fa", "")), String(k.get("mo", ""))]:
		var q: Dictionary = WorldPeople.get_p(pid)
		if not q.is_empty():
			who.append(String(q["name"]).split(" ")[-1])
	var par = (L().t("Annemle babamı hatırlıyorum... %s.") % L().t(" ve ").join(who)) if not who.is_empty() else L().t("Annemle babamı hiç tanımadım.")
	if b >= BOND_ADOPT:
		return [L().t("Yine mi geldin? Yaşasın!"), L().t("Keşke... keşke seninle yaşasam."), par]
	if b >= 25:
		return [L().t("Bugün oynayalım mı? Bu sefer beni yakalayamazsın!"), par]
	return [L().t("Sen kimsin? ...Ninja mısın?"), L().t("Yuva annesi yabancılarla konuşma dedi."), par]


static func kid_of(v: Node) -> Dictionary:
	var kid_id = String(v.get_meta("orphan_kid", ""))
	return WK().D()["kids"].get(kid_id, {}) if kid_id != "" else {}


## Köylü konuşmasına eklenen seçenekler (Villager.talk)
static func opts(v: Node) -> Array:
	var k := kid_of(v)
	if k.is_empty() or not is_orphan(k):
		return []
	var kid_id = String(k["id"])
	var o: Array = []
	var b = bond(kid_id)
	o.append({"label": L().t("Kovalamaca oyna (bağ %d / %d)") % [b, BOND_ADOPT], "tip": L().t("Çocuk kaçar; %d saniye içinde yakala.") % int(TAG_TIME), "cb": func():
		if not _cd_ok(kid_id, "play", PLAY_CD):
			v.say(L().t("Yoruldum... biraz sonra yine oynarız!"))
			return
		_start_tag(v, kid_id)})
	o.append({"label": L().t("Dango ısmarla (%d Ryō)") % SNACK_COST, "cb": func():
		if not _cd_ok(kid_id, "snack", SNACK_CD):
			v.say(L().t("Daha karnım tok!"))
			return
		if int(pr().get("ryo", 0)) < SNACK_COST:
			Hud.msg(L().t("Yeterli Ryō yok."), Color(1, 0.5, 0.45))
			return
		pr()["ryo"] = int(pr()["ryo"]) - SNACK_COST
		_mark(kid_id, "snack")
		add_bond(kid_id, 8)
		v.model.play("yes", 0.2)
		v.say(L().t("Dango! Teşekkürler!"))
		Hud.msg(L().t("%s ile bağın: %d") % [String(k["name"]).split(" ")[-1], bond(kid_id)], Color(1, 0.8, 0.88))})
	if b >= BOND_ADOPT:
		o.append({"label": L().t("Evlat edin ♥"), "tip": L().t("Evine taşınır, kendi çocuğun gibi büyür; mezun olunca mirasçın olabilir."), "cb": func(): _ask_adopt(v, k)})
	return o


static func _start_tag(v: Node, kid_id: String) -> void:
	_mark(kid_id, "play")
	_tag = {"node": v, "kid_id": kid_id, "t": TAG_TIME}
	v.speed = 4.6
	v.wait = 0.0
	v.say(L().t("Yakala beni!"))
	Hud.msg(L().t("Kovalamaca! %d saniye içinde yakala.") % int(TAG_TIME), Color(1, 0.85, 0.5))


static func _tag_tick(dt: float) -> void:
	var v = _tag.get("node")
	if not is_instance_valid(v) or Game.player == null:
		_tag = {}
		return
	_tag["t"] = float(_tag["t"]) - dt
	var kid_id = String(_tag["kid_id"])
	if Game.player.global_position.distance_to(v.global_position) < 1.7:
		add_bond(kid_id, 15)
		v.speed = 2.6
		v.wait = 2.0
		v.model.play("yes", 0.2)
		v.say(L().t("Ahh, yakalandım! Bir daha oynayalım!"))
		Hud.msg(L().t("Yakaladın! %s ile bağın: %d") % [String(v.display_override).split(" ")[-1], bond(kid_id)], Color(1, 0.8, 0.88))
		_tag = {}
	elif float(_tag["t"]) <= 0.0:
		add_bond(kid_id, 6)
		v.speed = 2.6
		v.say(L().t("Hah! Beni yakalayamadın!"))
		Hud.msg(L().t("Kaçtı ama çok eğlendi. Bağınız: %d") % bond(kid_id), Color(1, 0.85, 0.6))
		_tag = {}


static func _ask_adopt(v: Node, k: Dictionary) -> void:
	var nm = String(k["name"])
	Hud.dialog(L().t("Yuva Annesi"), L().t("%s seni çok sevdi. Onu evine alıp kendi çocuğun gibi büyütecek misin? Bu bir ömürlük söz.") % nm, [
		{"label": L().t("Evet, artık benim çocuğum"), "cb": func(): adopt(k, v)},
		{"label": L().t("Biraz daha düşüneyim"), "cb": func(): Hud.close_dialog()}])


## Evlat edin: dünya çocuğu kaydından çıkar, senin çocuğun olur (KidLife evreleri, HomeLife evde, mezuniyette mirasçı)
static func adopt(k: Dictionary, v: Node = null) -> Dictionary:
	Hud.close_dialog()
	var now = Time.get_unix_time_from_system()
	var frac = clampf(float(k.get("age", 0.0)) / float(WK().KID_GROW), 0.0, 0.95)
	var fem = bool(k.get("female", false))
	var lk: Dictionary = (k.get("look", {}) as Dictionary).duplicate()
	if is_instance_valid(v) and v.get("model") != null:   # gördüğün çocuk: görünen saç / ten / göz rengi aynen
		for key in ["hair", "skin", "eye", "face", "face_id", "face_v", "eye_art", "face_mark", "hair2"]:
			var mv = v.model.look.get(key)
			if mv != null:
				lk[key] = (mv as Color).to_html(false) if mv is Color else mv
	for key in lk.keys():   # dünya kaydı renkleri metin ("ffd040"); aile kaydı onu okumuyordu → saç / ten varsayılana dönüyordu
		var cv = lk[key]
		if cv is String and String(cv).length() in [6, 8] and String(cv).is_valid_hex_number():
			lk[key] = Color.html(String(cv))
	lk["keep_hair"] = true
	lk["gender"] = "f" if fem else "m"
	lk["hair_style"] = String(ClanWorld.clan_look(String(k.get("clan", "")), "genin", Progress.home(), fem, "child").get("hair_style", "diken"))
	var kid = {"name": String(k["name"]), "gender": "f" if fem else "m", "clans": [String(k["clan"])] if String(k.get("clan", "")) != "" else [],
		"born": now - frac * float(Friends.CHILD_GROW), "adopted": true, "look": Friends._ser(lk), "element": String(k.get("el", "katon")), "from": "", "tr": {}}
	if not pr().has("children"):
		pr()["children"] = []
	pr()["children"].append(kid)
	WK().D()["kids"].erase(String(k["id"]))
	if k.get("orphan", false):
		var wr: Dictionary = LazyFx.g("WarHome").rec(String(k.get("village", Progress.home())))
		wr["orphans"] = maxi(0, int(wr["orphans"]) - 1)
	(pr().get("orphan_bond", {}) as Dictionary).erase(String(k["id"]))
	var sid = Friends.spouse_id()
	if sid != "" and Friends.all().has(sid):
		Friends.log_event(Friends.all()[sid], "%s adlı yetimi birlikte evlat edindiniz" % String(k["name"]))
	if is_instance_valid(v):
		v.model.play("yes", 0.2)
		v.say(L().t("Gerçekten mi?! ...Evim olacak!"), 3.5)
		nodes.erase(v)
		var tw = v.create_tween()
		tw.tween_interval(3.5)
		tw.tween_callback(v.queue_free)
	Hud.msg(L().t("%s artık senin çocuğun. Evinde seni bekliyor.") % String(k["name"]), Color(1, 0.75, 0.85), 7.0)
	Game.save_game()
	return kid
