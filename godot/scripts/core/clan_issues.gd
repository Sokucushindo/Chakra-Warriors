extends RefCounted
## Dinamik klan dertleri (2026-11-29 istişare, aşama 2): dert dünyanın GERÇEK durumundan doğar, çözümü para değil bir karar ya
## da gerçek bir iştir; her kararın başka klanlarda bedeli olur. Oyuncu Kage ise Kage masası > Klanlar'da karar verir; NPC Kage
## kendi mizacına göre aynı seçeneklerden birini seçer (aynı sonuçlar). Çözülmeyen dert her dönem bağlılığı biraz düşürür.
## Kayıt: ClanPolitics.rec(köy, klan)["issues"] = [{id, t, since, ...}], ["iss_cd"][tür] = bir sonraki en erken zaman
##  · sehit   : son bir yılda savaşta / baskında ölen üyeler (ClanFolk ölüm kaydı)
##  · yer     : hane sayısı klanın evlerini aşıyor (ClanFolk haneleri / evleri) -> mahalle komşu evlere genişler
##  · polis   : (Konoha Uchiha, kanon) askerî polis yetkisi talebi
##  · muhur   : (Konoha Hyūga, kanon) yan kolun kafes mührüne isyanı
##  · kan_avi : (Kiri, kanon Kanlı Sis) kan soyu klanlarının avlanması — Yuki / Kaguya
##  · cekisme : (Konoha, kanon) Uchiha – Senju
##  · bas     : klanın yeni başı tanınmak ister (ClanFolk: baş öldü, yerine geçen)
##  · goz     : dōjutsu klanının üyesi düşman elinde öldü; gözlerinin peşine düşülmesi istenir (gerçek görev)
const YEAR := 450.0   # dünya saati (VillageFall / ClanFolk ile aynı birim)
const DOJUTSU := ["uchiha", "hyuga", "chinoike"]


static func CP():
	return LazyFx.g("ClanPolitics")


static func CF():
	return LazyFx.g("ClanFolk")


static func issues(vid: String, c: String) -> Array:
	var r: Dictionary = CP().rec(vid, c)
	if not r.has("issues"):
		r["issues"] = []
	return r["issues"]


static func _cd_ok(r: Dictionary, t: String) -> bool:
	return Aging.clock() >= float((r.get("iss_cd", {}) as Dictionary).get(t, -1.0))


static func _cd(r: Dictionary, t: String, years: float) -> void:
	if not r.has("iss_cd"):
		r["iss_cd"] = {}
	r["iss_cd"][t] = Aging.clock() + years * YEAR


static func _has(vid: String, c: String, t: String) -> bool:
	return issues(vid, c).any(func(e): return String(e["t"]) == t)


static var _msg_ms := -100000
## Oyuncu Kage'yken dertler arada gelir (2026-11-30 kullanıcı: "tek tek gelsin ya da en çok 3; her çıktığımda biri geliyor"):
## köyde aynı anda en çok OPEN_MAX bekleyen dert, iki yeni dert arasında en az OPEN_GAP gerçek saniye. Açılamayan dert
## bekleme süresine girmez; sırası gelince açılır.
const OPEN_MAX := 3
const OPEN_GAP := 480.0
static var _open_ms := {}


static func open_count(vid: String) -> int:
	var n := 0
	for c in CF().clans(vid):
		if CF().is_fam(c):
			continue
		for e in issues(vid, c):
			if not e.get("mission", false):
				n += 1
	return n


static func _open(vid: String, c: String, t: String, data := {}) -> void:
	if CP().player_kage_of(vid):
		if open_count(vid) + (Kage.st()["events"] as Array).size() >= OPEN_MAX or Time.get_ticks_msec() - int(_open_ms.get(vid, -10000000)) < int(OPEN_GAP * 1000.0):
			return
		_open_ms[vid] = Time.get_ticks_msec()
	var e := {"id": randi(), "t": t, "since": Aging.clock()}
	e.merge(data, true)
	e["rep"] = _rep_of(vid, c)
	issues(vid, c).append(e)
	_cd(CP().rec(vid, c), t, 1.0)
	if CP().player_kage_of(vid):
		Kage.add_log("%s klanı: %s" % [CP().cn(c), title(vid, c, e)])
		if Time.get_ticks_msec() - _msg_ms < 45000:
			return   # aynı anda birden çok ulak yürümez (her biri model kurar: takılma); sözcü yine makamda bekler
		_msg_ms = Time.get_ticks_msec()
		messenger(vid, c, LazyFx.g("Lang").t("Kage-sama, %s klanı adına geldim: %s. Temsilcimiz makamınızda sizi bekliyor.") % [CP().cn(c), title(vid, c, e)])


## Klanın sözcüsü: klan başı, yoksa en yaşlı büyük, yoksa en yaşlı yetişkin (kayıttaki gerçek kişi)
static func _rep_of(vid: String, c: String) -> String:
	var hd: Dictionary = CF().head(vid, c)
	if not hd.is_empty():
		return String(hd["id"])
	var ms: Array = CF().members(vid, c).filter(func(p): return CF().years(p) >= 25.0)
	ms.sort_custom(func(a, b): return CF().years(a) > CF().years(b))
	return String(ms[0]["id"]) if not ms.is_empty() else ""


## Köydeysen klanın bir üyesi yanına yürüyüp haber verir ve Kage kulesini işaretler (iç mekânda / köy dışında haber kulede bekler)
static func messenger(vid: String, c: String, msg: String, anbu := false, wp_vid := "", who := "", look := {}, opts := []) -> void:
	var pl = Game.player
	if pl == null or LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) != vid or (Interiors.inst != null and Interiors.inst.inside != ""):
		return
	var v := Villager.new()
	v.role = "walker"
	var p: Dictionary = {} if anbu else CF().stage_pick(vid, c)
	if who != "":
		v.display_override = who
		v.look_extra = look
	elif anbu:
		v.display_override = LazyFx.g("Lang").t("ANBU Ulak")
		v.look_extra = Interiors.anbu_look("anbu_kurt", randi(), vid)
	elif not p.is_empty():
		v.display_override = CF().pname(p, c)
		v.look_extra = ClanWorld.clan_look(c, "chunin" if int(p["r"]) > 0 else "civ", vid, bool(p["f"]), Aging.stage(CF().years(p)))
	else:
		v.display_override = CP().cn(c)
	v.lines_override = [msg]
	Game.get_tree().current_scene.add_child(v)
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var at: Vector3 = pl.global_position + dir * 16.0
	at.y = Game.ground_height(at.x, at.z)
	v.global_position = at
	v.home = at
	v.goal = pl.global_position
	v.set_meta("messenger", true)
	var t := 0.0
	while is_instance_valid(v) and t < 40.0:
		await Game.get_tree().create_timer(0.3).timeout
		t += 0.3
		if not is_instance_valid(v) or Game.player == null:
			return
		v.goal = Game.player.global_position
		v.wait = 0.0
		if v.global_position.distance_to(Game.player.global_position) < 2.6 and not Hud.dialog_open():
			v.model.play("talk", 0.2)
			Hud.dialog(String(v.display), msg, opts)
			var tp = office_pos(vid) if wp_vid == "" else null   # zirve daveti: işaret zaten ev sahibi köyde
			if tp != null:
				Game.profile["waypoint"] = [tp.x, tp.y, tp.z, LazyFx.g("Lang").t("Kage makamı")]
				Game.profile["track"] = "waypoint"
			break
	await Game.get_tree().create_timer(6.0).timeout
	if is_instance_valid(v):
		v.vanish()


## Kage binasının (makamın) kapısı
static func office_pos(vid: String) -> Variant:
	var v: Dictionary = Game.village(vid)
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and (String(it.get("room", "")).begins_with("kage") or String(it.get("room", "")) == "hokage"):
			if not v.is_empty() and Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
				return it["pos"]
	return null


## Makamdaki görüşme: sözcü derdini kendi ağzından anlatır, kararı orada verirsin
static func audience(it: Dictionary) -> void:
	var vid := String(it["vid"])
	var c := String(it["clan"])
	var e := {}
	for x in issues(vid, c):   # klanın sözcüsü dertlerini sırayla anlatır (görev bekleyen hariç)
		if not x.get("mission", false):
			e = x
			break
	if e.is_empty():
		Hud.dialog(String(it.get("who", "")), LazyFx.g("Lang").t("Derdimiz çözüldü, Kage-sama. Teşekkür ederiz."), [])
		var n0 = it.get("npc")
		if n0 != null and is_instance_valid(n0):
			n0.vanish()
		return
	var opts := []
	for o in options(vid, c, e):
		var key: String = o[0]
		opts.append({"label": LazyFx.g("Lang").t(String(o[1])), "cb": func():
			var r := resolve(vid, c, int(e["id"]), key)
			var more: bool = issues(vid, c).any(func(x): return not x.get("mission", false))
			var nxt := [] if not more else [{"label": LazyFx.g("Lang").t("Başka bir derdiniz var mı?"), "cb": func(): audience(it)}]
			Hud.dialog(String(it.get("who", "")), r if r != "" else "...", nxt)
			if r != "" and not more:
				var n = it.get("npc")
				if n != null and is_instance_valid(n):
					n.going_home = false
					n.vanish()})
	Hud.dialog(String(it.get("who", "")), text(vid, c, e), opts)


## Makamda bekleyen sözcüler (Interiors._kage_office kurar): [{vid, clan, iid, who, look}]
static func waiting(vid: String) -> Array:
	var out := []
	for c in CP().clans_of(vid):
		for e in issues(vid, c):   # klan başına tek sözcü (ilk açık dert)
			if e.get("mission", false):
				continue
			var p: Dictionary = CF().rec(vid, c).get("m", {}).get(String(e.get("rep", "")), {})
			var who: String = CF().pname(p, c) if not p.is_empty() and not p.get("d", false) else CP().cn(c)
			var lk: Dictionary = ClanWorld.clan_look(c, "jonin" if not p.is_empty() and int(p["r"]) == 3 else "chunin", vid, bool(p.get("f", false)), Aging.stage(CF().years(p)) if not p.is_empty() else "adult")
			out.append({"vid": vid, "clan": c, "iid": int(e["id"]), "who": who, "look": lk, "title": title(vid, c, e)})
			break
	return out


## Dönemlik tarama (ClanPolitics._village_tick her klan için çağırır)
static func scan(vid: String, c: String) -> void:
	var r: Dictionary = CP().rec(vid, c)
	var now := Aging.clock()
	var all_m: Array = (CF().rec(vid, c).get("m", {}) as Dictionary).values()
	# şehitler: son bir yılda yaşlılık dışı ölümler
	if not _has(vid, c, "sehit") and _cd_ok(r, "sehit"):
		var upto := float(r.get("sehit_upto", -1e9))
		var fallen := all_m.filter(func(p): return p.get("d", false) and now - float(p.get("dt", -1e9)) < YEAR and float(p.get("dt", -1e9)) > upto and not "yaşlılık" in String(p.get("w", "")))
		if fallen.size() >= 2:
			_open(vid, c, "sehit", {"n": fallen.size()})
	# yer darlığı: hane > ev × 1.4
	if not _has(vid, c, "yer") and _cd_ok(r, "yer"):
		var hh: int = int(CF().rec(vid, c).get("h", 0))
		var ev: int = CF().clan_doors(vid, c).size()
		if ev > 0 and hh > int(ev * 1.4):
			_open(vid, c, "yer", {"hh": hh, "ev": ev})
	# yeni klan başı
	var hd: Dictionary = CF().head(vid, c)
	if not hd.is_empty() and not _has(vid, c, "bas") and now - float(hd.get("hd_t", -1e9)) < YEAR and not hd.get("hd_ok", false) and not hd.get("hd_seen", false):
		_open(vid, c, "bas", {"who": String(hd["id"])})
	# göz: dōjutsu klanından düşman elinde ölen
	if c in DOJUTSU and not _has(vid, c, "goz") and _cd_ok(r, "goz"):
		var lost := all_m.filter(func(p): return p.get("d", false) and now - float(p.get("dt", -1e9)) < YEAR and "düşmanları" in String(p.get("w", "")))
		if not lost.is_empty():
			_open(vid, c, "goz", {"who": String(lost[0]["id"])})
	# kanon dertleri (ihtimalli, uzun aralıklı)
	if vid == "konoha" and c == "uchiha" and not r.get("police", false) and int(r["rel"]) < 25 and not _has(vid, c, "polis") and _cd_ok(r, "polis") and randf() < 0.25:
		_open(vid, c, "polis")
	if vid == "konoha" and c == "hyuga" and not r.get("seal_off", false) and not _has(vid, c, "muhur") and _cd_ok(r, "muhur") and randf() < 0.15:
		_open(vid, c, "muhur")
	if vid == "kiri" and c in ["yuki", "kaguya"] and int(r["rel"]) < 10 and not r.get("kan_safe", false) and not _has(vid, c, "kan_avi") and _cd_ok(r, "kan_avi") and randf() < 0.25:
		_open(vid, c, "kan_avi")
	if vid == "konoha" and c == "uchiha" and CP().pop(vid, "senju") > 0 and not r.get("cekisme_done", false) and not _has(vid, c, "cekisme") and _cd_ok(r, "cekisme") and randf() < 0.12:
		_open(vid, c, "cekisme")
	# gündelik konular (80+ çeşit, ClanTopics): klan başına aynı anda bir tane, iki yılda bir aynı konu
	if not _has(vid, c, "konu") and _cd_ok(r, "konu") and randf() < 0.3:
		var tid: String = LazyFx.g("ClanTopics").pick(vid, c)
		if tid != "":
			_open(vid, c, "konu", {"k": tid})
	# çözülmeyen dert bağlılığı aşındırır; NPC Kage kendisi karar verir
	for e in issues(vid, c).duplicate():
		if CP().player_kage_of(vid):
			if now - float(e["since"]) > YEAR * 0.5:
				CP().change(vid, c, -1)
		elif randf() < 0.35:
			_npc_decide(vid, c, e)


static func title(vid: String, c: String, e: Dictionary) -> String:
	var L = LazyFx.g("Lang")
	if String(e["t"]) == "konu":
		return LazyFx.g("ClanTopics").title(c, String(e.get("k", "")))
	match String(e["t"]):
		"sehit": return L.t("Şehitlerimiz (%d üye)") % int(e.get("n", 0))
		"yer": return L.t("Mahallemiz dar geliyor (%d hane, %d ev)") % [int(e.get("hh", 0)), int(e.get("ev", 0))]
		"polis": return L.t("Askerî polis yetkisi istiyoruz")
		"muhur": return L.t("Yan kol kafes mühründen kurtulmak istiyor")
		"kan_avi": return L.t("Kan soyumuz avlanıyor")
		"cekisme": return L.t("Senju ile eski kan davası")
		"bas": return L.t("Yeni klan başımızı tanıyın")
		"goz": return L.t("Ölen üyemizin gözleri çalındı")
	return String(e["t"])


static func text(vid: String, c: String, e: Dictionary) -> String:
	var L = LazyFx.g("Lang")
	var cn: String = CP().cn(c)
	if String(e["t"]) == "konu":
		return LazyFx.g("ClanTopics").text(c, String(e.get("k", "")))
	match String(e["t"]):
		"sehit": return L.t("Son bir yılda %d üyemiz köy için öldü. Aileleri yasta; klan, fedakârlığının görülmesini istiyor.") % int(e.get("n", 0))
		"yer": return L.t("%s ailelerinin %d hanesi %d eve sığmaya çalışıyor. Yeni aileler kuruldukça mahalle daralıyor.") % [cn, int(e.get("hh", 0)), int(e.get("ev", 0))]
		"polis": return L.t("Uchiha, köyün güvenliğini kendi ellerine almak istiyor: askerî polis olarak suçluları yakalama ve yargılama yetkisi.")
		"muhur": return L.t("Hyūga yan kolu, ana kolun kafes mührüyle kendilerini köle gibi tuttuğunu söylüyor. Mührün kaldırılmasını istiyorlar.")
		"kan_avi": return L.t("Köyde kan soyu taşıyanlar 'lanetli' diye avlanıyor. %s ailesi saklanıyor; koruma istiyor.") % cn
		"cekisme": return L.t("Uchiha ile Senju arasındaki eski düşmanlık yeniden alevlendi. İki klan da Kage'nin hangi tarafta olduğunu görmek istiyor.")
		"bas": return L.t("%s klanının yeni başı %s, makamının Kage tarafından tanınmasını istiyor.") % [cn, _who(vid, c, e)]
		"goz": return L.t("%s düşman elinde öldü; bedeni bulunduğunda gözleri yoktu. Klan, gözlerin peşine düşülmesini istiyor.") % _who(vid, c, e)
	return ""


static func _who(vid: String, c: String, e: Dictionary) -> String:
	var p: Dictionary = CF().rec(vid, c).get("m", {}).get(String(e.get("who", "")), {})
	return CF().pname(p, c) if not p.is_empty() else CP().cn(c)


## Seçenekler: [anahtar, etiket]
static func options(vid: String, c: String, e: Dictionary) -> Array:
	if String(e["t"]) == "konu":
		return LazyFx.g("ClanTopics").options(String(e.get("k", "")))
	match String(e["t"]):
		"sehit": return [["toren", "Anma töreni düzenle (−5.000)"], ["muaf", "Bir yıl köy savunmasından muaf tut"], ["ret", "Reddet"]]
		"yer": return [["genislet", "Mahalleyi komşu evlere genişlet"], ["ret", "Yer yok, idare etsinler"]]
		"polis": return [["ver", "Askerî polis yetkisi ver"], ["ret", "Reddet"]]
		"muhur": return [["kaldir", "Yan kol mührünü kaldır"], ["koru", "Mühür kalsın"]]
		"kan_avi": return [["koru", "Kan soyunu koru"], ["avla", "Ava göz yum"]]
		"cekisme": return [["arabul", "Arabulucu ol"], ["uchiha", "Uchiha'nın yanında dur"], ["senju", "Senju'nun yanında dur"]]
		"bas": return [["tani", "Törenle tanı"], ["yok", "Görmezden gel"]]
		"goz": return [["iz", "Gözlerin peşine düş (görev)"], ["anbu", "ANBU'ya bırak"]]
	return []


## Karar: sonuçlar gerçek (ev el değiştirir, klan savunmadan muaf olur, ölümler kayda geçer, görev açılır)
static func resolve(vid: String, c: String, id: int, key: String, by_npc := false) -> String:
	var e := {}
	for x in issues(vid, c):
		if int(x["id"]) == id:
			e = x
	if e.is_empty():
		return ""
	var L = LazyFx.g("Lang")
	var cn: String = CP().cn(c)
	var others: Array = CP().clans_of(vid).filter(func(x): return x != c)
	var out := ""
	var close := true
	if String(e["t"]) == "konu":
		out = LazyFx.g("ClanTopics").apply(vid, c, String(e.get("k", "")), key, by_npc)
		if out == "":
			return ""   # hazine yetmedi: dert açık kalır
		issues(vid, c).erase(e)
		_cd(CP().rec(vid, c), "konu", 0.25)   # bir sonraki konu en erken bir mevsim sonra
		if CP().player_kage_of(vid):
			Kage.add_log("%s: %s" % [cn, out])
		return out
	match [String(e["t"]), key]:
		["sehit", "toren"]:
			if not by_npc:
				var k = Kage.st()
				if int(k["funds"]) < 5000:
					return L.t("Hazinede yeterli para yok.")
				k["funds"] = int(k["funds"]) - 5000
			CP().change(vid, c, 10)
			for o in others:
				CP().change(vid, o, 2)
			out = L.t("%s şehitleri için köy meydanında anma töreni yapıldı.") % cn
		["sehit", "muaf"]:
			CP().rec(vid, c)["exempt_until"] = Aging.clock() + YEAR
			CP().change(vid, c, 14)
			for o in others:
				CP().change(vid, o, -3)
			out = L.t("%s klanı bir yıl köy savunmasına çağrılmayacak. Diğer klanlar yükün kendilerine kaldığını söylüyor.") % cn
		["sehit", "ret"], ["yer", "ret"], ["polis", "ret"], ["bas", "yok"]:
			CP().change(vid, c, -10 if String(e["t"]) != "bas" else -5)
			out = L.t("%s klanının isteği reddedildi.") % cn
		["yer", "genislet"]:
			var got: Array = CF().extend_district(vid, c, int(ceil((int(e.get("hh", 0)) - int(e.get("ev", 0))) * 0.6)))
			CP().change(vid, c, 15)
			if not got.is_empty():
				CP().change(vid, String(got[0]), -12)
				out = L.t("%s mahallesi %d ev genişledi; evler %s klanından alındı.") % [cn, int(got[1]), CP().cn(String(got[0]))]
			else:
				out = L.t("%s mahallesi genişletildi.") % cn
		["polis", "ver"]:
			CP().rec(vid, c)["police"] = true
			CP().change(vid, c, 20)
			for o in others:
				CP().change(vid, o, -5)
			out = L.t("Uchiha artık köyün askerî polisi. Diğer klanlar bu gücü tedirginlikle izliyor.")
		["muhur", "kaldir"]:
			CP().rec(vid, c)["seal_off"] = true
			CP().change(vid, c, 15)
			out = L.t("Hyūga yan kolunun kafes mührü kaldırıldı. Ana kol bu kararı güçlükle kabul etti; prangadan kurtulan yan kol ninjaları artık tüm güçleriyle dövüşüyor.")
		["muhur", "koru"]:
			CP().change(vid, c, -8)
			out = L.t("Mühür kaldı. Yan kolun öfkesi büyüyor.")
		["kan_avi", "koru"]:
			CP().change(vid, c, 18)
			for o in others:
				CP().change(vid, o, -6)
			CP().rec(vid, c)["kan_safe"] = true
			out = L.t("%s kan soyu Kage'nin koruması altına alındı.") % cn
		["kan_avi", "avla"]:
			var k2: int = CF().kill(vid, c, int(ceil(CF().members(vid, c).size() * 0.3)), "kan soyu avında öldürüldü", false)
			CP().change(vid, c, -40)
			for o in others:
				CP().change(vid, o, 4)
			out = L.t("Kan soyu avında %d %s öldürüldü. Sağ kalanlar intikam yemini etti.") % [k2, cn]
		["cekisme", "arabul"]:
			CP().change(vid, "uchiha", 5)
			CP().change(vid, "senju", 5)
			CP().rec(vid, c)["cekisme_done"] = true
			out = L.t("Kage iki klanın büyüklerini aynı masaya oturttu; gerginlik şimdilik yatıştı.")
		["cekisme", "uchiha"], ["cekisme", "senju"]:
			var win: String = key
			var lose: String = "senju" if key == "uchiha" else "uchiha"
			CP().change(vid, win, 12)
			CP().change(vid, lose, -12)
			out = L.t("Kage %s klanının yanında durdu; %s klanı öfkeli.") % [CP().cn(win), CP().cn(lose)]
		["bas", "tani"]:
			var hd: Dictionary = CF().head(vid, c)
			if not hd.is_empty():
				hd["hd_ok"] = true
			CP().change(vid, c, 8)
			out = L.t("%s, %s klanının başı olarak törenle tanındı.") % [_who(vid, c, e), cn]
		["goz", "iz"]:
			if by_npc:
				CP().change(vid, c, 10)
				out = L.t("Gözlerin peşine bir av takımı gönderildi.")
			else:
				_eye_mission(vid, c, e)
				close = false
				e["mission"] = true
				out = L.t("Gözlerin peşine düşüyorsun. İz, köyün dışında.")
		["goz", "anbu"]:
			CP().change(vid, c, 3)
			out = L.t("Soruşturma ANBU'ya bırakıldı.")
		_:
			return ""
	if close:
		issues(vid, c).erase(e)
		# aynı dert hemen geri gelmesin (2026-11-30 "reddetsem de aynı şikâyetle tekrar geliyor"): süre kararın verildiği
		# andan sayılır; reddedilen dert en erken bir buçuk yıl, karşılanan iki yıl sonra yeniden açılabilir
		var r0: Dictionary = CP().rec(vid, c)
		# kanon dertleri tek seferlik karar: kabul edilince bir daha açılmaz (bayrak); reddedilirse arada bir (4 yıl) yeniden gelir
		var canon: bool = String(e["t"]) in ["polis", "muhur", "kan_avi", "cekisme"]
		_cd(r0, String(e["t"]), (4.0 if canon else 1.5) if key in ["ret", "yok", "koru", "avla", "uchiha", "senju"] else 2.0)
		if String(e["t"]) == "sehit":
			r0["sehit_upto"] = Aging.clock()   # bu ölüler konuşuldu: yeni şikâyet yalnız sonraki ölümlerle
		if String(e["t"]) == "bas":
			var hd0: Dictionary = CF().head(vid, c)
			if not hd0.is_empty():
				hd0["hd_seen"] = true   # tanınsa da tanınmasa da bu baş için bir kez gelir
	if CP().player_kage_of(vid):
		Kage.add_log("%s: %s" % [cn, out])
		if not by_npc:
			LazyFx.g("ClanScene").on_decision(vid, c, String(e["t"]), key, 0)   # kararın dünyada karşılığı
	return out


## NPC Kage: mizacına göre (atılgan sert seçer, sıcak uzlaşır)
static func _npc_decide(vid: String, c: String, e: Dictionary) -> void:
	var opts: Array = options(vid, c, e)
	if opts.is_empty():
		return
	var kw: Dictionary = CP()._kage_person(vid)
	var tm: Vector2 = WorldDay.temper(kw) if not kw.is_empty() else Vector2(randf_range(-1, 1), randf_range(-1, 1))
	var kclan := Kage.kage_clan(vid)
	var pick: String = String(opts[0][0])
	if tm.x > 0.3 and tm.y < 0.0:
		pick = String(opts[opts.size() - 1][0])   # sert: reddet / ava göz yum / mühür kalsın
	if String(e["t"]) == "cekisme" and kclan in ["uchiha", "senju"]:
		pick = kclan   # Kage kendi klanını tutar
	if String(e["t"]) == "sehit" and pick == "toren" and randf() < 0.5:
		pick = "muaf"
	resolve(vid, c, int(e["id"]), pick, true)


static func exempt(vid: String, c: String) -> bool:
	return Aging.clock() < float(CP().rec(vid, c).get("exempt_until", -1.0))


## Göz avı: köyün dışında iz sürme + gözleri taşıyan kaçakları yenme (gerçek görev)
static func _eye_mission(vid: String, c: String, e: Dictionary) -> void:
	var M = Missions
	var start: Array = M._spot(vid, 260, 420)
	var hide: Array = M._spot(vid, 600, 900)
	M.accept({"title": LazyFx.g("Lang").t("Çalınan gözler"), "rank": "B", "village": vid, "giver": CP().cn(c),
		"brief": text(vid, c, e), "clan_issue": [vid, c, int(e["id"])],
		"steps": [{"kind": "track", "from": start, "to": hide, "text": LazyFx.g("Lang").t("Gözleri çalanların izini sür.")},
			{"kind": "kill", "at": hide, "enemy": "rogue", "n": 3, "camp": true, "text": LazyFx.g("Lang").t("Göz hırsızlarını yen.")},
			{"kind": "goto", "at": M._inside(vid, 0.0, 0.2), "r": 18.0, "name": "Köy", "text": LazyFx.g("Lang").t("Gözleri klana teslim et.")}]})


static func on_mission_done(ci: Array) -> void:
	var vid := String(ci[0])
	var c := String(ci[1])
	for e in issues(vid, c).duplicate():
		if int(e["id"]) == int(ci[2]):
			issues(vid, c).erase(e)
	CP().change(vid, c, 22)
	Hud.banner(LazyFx.g("Lang").t("GÖZLER GERİ GELDİ"), LazyFx.g("Lang").t("%s klanı ölüsünü gözleriyle birlikte toprağa verdi. Klan sana borçlu.") % CP().cn(c), Color(1.0, 0.85, 0.45))


## Bir kararın oy veren klana etkisi: +1 lehine, −1 aleyhine, 0 etkisiz (konsey oylaması)
static func stance(vid: String, c: String, e: Dictionary, key: String, voter: String) -> int:
	var me := voter == c
	if String(e["t"]) == "konu":
		return LazyFx.g("ClanTopics").stance(String(e.get("k", "")), key, me)
	match [String(e["t"]), key]:
		["sehit", "toren"], ["bas", "tani"], ["goz", "iz"], ["muhur", "kaldir"]:
			return 1 if me else 0
		["sehit", "muaf"]:
			return 1 if me else -1   # yük öbür klanlara kalır
		["sehit", "ret"], ["yer", "ret"], ["polis", "ret"], ["bas", "yok"], ["goz", "anbu"], ["muhur", "koru"]:
			return -1 if me else 0
		["yer", "genislet"]:
			if me:
				return 1
			return -1 if voter == neighbor_of(vid, c) else 0   # evini kaybedecek komşu
		["polis", "ver"]:
			return 1 if me else -1   # Uchiha'nın gücü öbürlerini tedirgin eder
		["kan_avi", "koru"]:
			return 1 if voter in ["yuki", "kaguya"] else -1
		["kan_avi", "avla"]:
			return -1 if voter in ["yuki", "kaguya"] else 1
		["cekisme", "uchiha"]:
			return 1 if voter == "uchiha" else (-1 if voter == "senju" else 0)
		["cekisme", "senju"]:
			return 1 if voter == "senju" else (-1 if voter == "uchiha" else 0)
		["cekisme", "arabul"]:
			return 0
	return 0


## Mahallesi genişlerse evini kaybedecek komşu klan (ClanFolk.extend_district ile aynı seçim)
static func neighbor_of(vid: String, c: String) -> String:
	var mine: Array = CF().clan_doors(vid, c)
	if mine.is_empty():
		return ""
	var cen := Vector3.ZERO
	for q in mine:
		cen += q
	cen /= mine.size()
	var best := ""
	var bd := 1e9
	for c2 in CF().clans(vid):
		if c2 == c:
			continue
		for q in CF().clan_doors(vid, c2):
			var d: float = Vector2(q.x - cen.x, q.z - cen.z).length()
			if d < bd:
				bd = d
				best = c2
	return best
