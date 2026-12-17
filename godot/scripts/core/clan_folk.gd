extends RefCounted
## Gerçek klan nüfusu (2026-11-29 istişare): her klan üyesi kayıtlı bir kişi — adı, cinsiyeti, yaşı (born_t, Aging saati),
## rütbesi (0 sivil / çocuk, 1 genin, 2 chūnin, 3 jōnin), hanesi (ev), anne-babası, eşi, mesleği; klanın başı ve büyükleri.
## Sayılar kullanıcının onayladığı kanon tabanlı liste (POP; taban 50 + kanon / bilinen üye / güç). Rastgele değil: her klan
## köy + klan adından türeyen sabit tohumla bir kez kurulur. Yıllar geçtikçe: evlilik, doğum, akademiden genin, terfi, yaşlılık.
## Ölüm: savaş / baskın / kırım / oyuncu (kill). Dünyadaki isimli klan ninjaları (WorldPeople) da nüfusa dahildir (en güçlüler).
## Kayıt: profile["clan_folk"][köy][klan] = {"m": {id: kişi}, "seq": n, "h": hane sayısı}; profile["clan_folk_y"] = işlenen yıl.
## Kişi: {id, g (ad), f, b (born_t), r (rütbe), h (hane), p [anne, baba], s (eş), j (meslek), hd (baş), el (büyük), d (öldü), w (ölüm nedeni)}

const POP := {
	"konoha": {"uchiha": 230, "hyuga": 140, "nara": 95, "akimichi": 95, "aburame": 90, "yamanaka": 85, "inuzuka": 85, "sarutobi": 75,
		"fuma": 59, "mitarashi": 59, "iburi": 58, "senju": 57, "uzumaki": 57, "gekko": 57, "shiranui": 57, "yuhi": 55, "kurama": 54,
		"shimura": 54, "hatake": 52, "tsuchigumo": 52, "namikaze": 51},
	"suna": {"sabaku": 77, "shirogane": 53},
	"kusa": {"tenro": 48},
	"taki": {"suien": 46},
	"kiri": {"funato": 90, "terumi": 69, "karatachi": 68, "hozuki": 64, "hoshigaki": 62, "momochi": 58, "hagoromo": 57, "kurosuki": 55,
		"kaguya": 52, "yuki": 52},
	"kumo": {"yotsuki": 90, "fuma": 59, "chinoike": 52},
	"iwa": {"jugo": 69, "kamizuru": 53},
}
## Kanon klan meslekleri (sivil üyeler): Akimichi yakiniku, Yamanaka çiçekçi, Nara geyik ormanı / ilaç, Inuzuka veteriner
const TRADE := {"akimichi": ["aşçı", "yakiniku ustası"], "yamanaka": ["çiçekçi"], "nara": ["geyik bakıcısı", "ilaççı"],
	"inuzuka": ["veteriner", "köpek eğitmeni"], "aburame": ["böcek bilimci"], "uchiha": ["askerî polis", "pirinç keki ustası"],
	"hyuga": ["dojo bekçisi"], "sarutobi": ["öğretmen"], "kamizuru": ["arıcı"], "hoshigaki": ["balıkçı"], "funato": ["denizci"], "suien": ["pınar bekçisi", "şelale rehberi"],
	"shirogane": ["kukla ustası"], "sabaku": ["kum ustası"]}
const TRADE_ANY := ["tüccar", "zanaatkâr", "demirci", "çiftçi", "terzi", "çay ustası", "marangoz"]
const NINJA_SHARE := 0.72          # yetişkinlerin ninja olma oranı (ninja klanı)
const RANK_LV := [0, 15, 30, 90]   # rütbe -> Güç (rank-power: chūnin 30, jōnin 90)

static var _t := 5.0


static func D() -> Dictionary:
	if Game.profile.is_empty():
		return {}
	if not Game.profile.has("clan_folk"):
		Game.profile["clan_folk"] = {}
	return Game.profile["clan_folk"]


## AİLELER (2026-12-01 kullanıcı: "ahali az olan köylere klan yerine aileler, özelliği olmasına gerek yok, nüfus bilgisi olsun
## boş görünmesin"): köyün toplam nüfusu FOLK_TOTAL'a (kanonda sayı yok: animedeki büyüklük ölçeği) klan nüfusuyla ulaşmazsa
## açık sıradan soyadlı ailelerle kapanır. Soyadı köy + dünya tohumundan (VillageFall'ın yeni aile adı üreticisi). Aile = kayıt
## sisteminde bir birim (ev, sokakta görünen sakin, yaşlanma, doğum, savunma); klan tekniği / görünüşü / siyaseti (konsey, dert, darbe) YOK.
const FOLK_TOTAL := {"suna": 600, "kiri": 700, "kumo": 600, "iwa": 600, "ame": 300, "kusa": 160, "taki": 140, "oto": 80, "yu": 150,
	"shimo": 120, "tani": 100, "nami": 180, "tetsu": 160}


static func is_fam(c: String) -> bool:
	return c.begins_with("fam_")


static func fam_name(c: String) -> String:
	return String(Game.profile.get("folk_fam_n", {}).get(c, c.substr(4).capitalize()))


static func fam_map(vid: String) -> Dictionary:
	if Game.profile.is_empty() or not FOLK_TOTAL.has(vid):
		return {}
	if not Game.profile.has("folk_fam"):
		Game.profile["folk_fam"] = {}
		Game.profile["folk_fam_n"] = {}
	var fm: Dictionary = Game.profile["folk_fam"]
	if fm.has(vid):
		return fm[vid]
	var have := 0
	for c in POP.get(vid, {}):
		have += int(POP[vid][c])
	var left: int = int(FOLK_TOTAL[vid]) - have
	var out := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fam|%s|%s" % [vid, String(Game.profile.get("world_seed", Game.profile.get("created", "cw")))])
	var VF = LazyFx.g("VillageFall")
	var taken := {}
	for c in Data.clans:
		taken[String(Data.clans[c].get("name", c)).to_lower()] = true
	for k in Game.profile["folk_fam_n"]:
		taken[String(Game.profile["folk_fam_n"][k]).to_lower()] = true
	var guard := 0
	while left >= 6 and guard < 400:
		guard += 1
		var nm: String = String(VF.PRE[rng.randi() % VF.PRE.size()]) + String(VF.SUF[rng.randi() % VF.SUF.size()])
		if taken.has(nm.to_lower()) or nm.ends_with("kage") or nm.ends_with("hime"):   # "Kazekage" / "-hime" (prenses) soyadı olmaz
			continue
		taken[nm.to_lower()] = true
		var n: int = mini(left, rng.randi_range(8, 26))
		if left - n < 6:
			n = left
		var key := "fam_" + nm.to_lower()
		out[key] = n
		Game.profile["folk_fam_n"][key] = nm
		left -= n
	fm[vid] = out
	return out


## Köyün toplam yaşayan nüfusu ve aile sayısı (klanlar + aileler)
static func village_pop(vid: String) -> Dictionary:
	var tot := 0
	var fam := 0
	var famp := 0
	for c in pop_map(vid):
		var n := count(vid, c)
		tot += n
		if is_fam(c):
			fam += 1
			famp += n
	return {"total": tot, "families": fam, "family_pop": famp, "clan_pop": tot - famp}


## Köyün klan nüfus tablosu: kanon listesi (POP) + aileler + oyunda köy değiştiren klanlar (Kage'nin sığınma teklifi: KageOrders)
static func pop_map(vid: String) -> Dictionary:
	var m: Dictionary = POP.get(vid, {}).duplicate()
	if Game.profile.is_empty():
		return m
	m.merge(fam_map(vid))
	var mv: Dictionary = Game.profile.get("clan_moves", {})
	for c in mv:
		var fr := String(mv[c][0])
		var to := String(mv[c][1])
		if fr == vid:
			m.erase(c)
		if to == vid and POP.get(fr, {}).has(c):
			m[c] = POP[fr][c]
	return m


## Bir klanı köyden köye taşır: kişiler (kayıt) olduğu gibi gider, mahalleler yeniden dağıtılır
static func move_clan(clan: String, fr: String, to: String) -> void:
	var r := rec(fr, clan)   # kayıt yoksa kanon sayısıyla kurulur
	if not Game.profile.has("clan_moves"):
		Game.profile["clan_moves"] = {}
	var orig := fr
	if (Game.profile["clan_moves"] as Dictionary).has(clan):
		orig = String(Game.profile["clan_moves"][clan][0])
	Game.profile["clan_moves"][clan] = [orig, to]
	var d := D()
	if not d.has(to):
		d[to] = {}
	d[to][clan] = r
	(d.get(fr, {}) as Dictionary).erase(clan)
	_doors.erase(fr)
	_doors.erase(to)


static func clans(vid: String) -> Array:
	var m: Dictionary = pop_map(vid)
	var out := m.keys()
	out.sort_custom(func(a, b): return int(m[a]) > int(m[b]))
	return out


## Klan kaydı (yoksa kanon sayısıyla bir kez kurulur)
static func rec(vid: String, clan: String) -> Dictionary:
	if Game.profile.is_empty() or not pop_map(vid).has(clan):
		return {}
	var d := D()
	if not d.has(vid):
		d[vid] = {}
	if not d[vid].has(clan):
		d[vid][clan] = _build(vid, clan)
	return d[vid][clan]


static func members(vid: String, clan: String) -> Array:
	var r := rec(vid, clan)
	if r.is_empty():
		return []
	return (r["m"] as Dictionary).values().filter(func(p): return not p.get("d", false))


## Yaşayan nüfus: kayıtlı üyeler + dünyadaki isimli klan ninjaları
## Kare içi önbellek (2026-11-30 takılma: klan turu her klan için bütün dünya kişilerini tarıyordu, köy turu 0,77 sn donduruyordu)
static var _cnt := {}
static var _cnt_f := -1
static func count(vid: String, clan: String) -> int:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return members(vid, clan).size() + named(vid, clan).size()
	var f := Engine.get_process_frames()
	if f != _cnt_f:
		_cnt.clear()
		_cnt_f = f
	var k := vid + "|" + clan
	if not _cnt.has(k):
		_cnt[k] = members(vid, clan).size() + named(vid, clan).size()
	return int(_cnt[k])


static func named(vid: String, clan: String) -> Array:
	if not WorldPeople.data().get("init", false):
		return []
	return WorldPeople.all().values().filter(func(p): return String(p.get("clan", "")) == clan and String(p["village"]) == vid and WorldPeople.alive(p) and not WorldPeople.is_rogue(p))


static func years(p: Dictionary) -> float:
	return (Aging.aclock() - float(p["b"])) / Aging.YEAR


static func pname(p: Dictionary, clan: String) -> String:
	return "%s %s" % [fam_name(clan) if is_fam(clan) else ClanWorld.clan_name(clan), String(p["g"])]


static func ninjas(vid: String, clan: String) -> Array:
	return members(vid, clan).filter(func(p): return int(p["r"]) >= 1 and years(p) < 62.0)


## Klanın savaş gücü: ninjaların rütbe gücü + isimli üyelerin Güç'ü
## Hyūga yan kolu kafes mühründen kurtuldu (Kage kararı, ClanIssues "muhur"): yan kol ana kolun gölgesinden çıkar,
## klanın ninjaları güçlenir (kanon: Neji yan koldan ana kolu aşacak dehaydı; mühür yan kolu bastırıyordu)
const FREED_LV := 12
static func freed(vid: String, clan: String) -> bool:
	return clan == "hyuga" and bool(LazyFx.g("ClanPolitics").rec(vid, clan).get("seal_off", false))


static func power(vid: String, clan: String) -> float:
	var s := 0.0
	var fb := float(FREED_LV) if freed(vid, clan) else 0.0
	for p in ninjas(vid, clan):
		s += float(RANK_LV[int(p["r"])]) + fb
	for q in named(vid, clan):
		s += float(q["level"])
	return s


static func head(vid: String, clan: String) -> Dictionary:
	for p in members(vid, clan):
		if p.get("hd", false):
			return p
	return {}


static func extinct(vid: String, clan: String) -> bool:
	return pop_map(vid).has(clan) and count(vid, clan) == 0 and not rec(vid, clan).is_empty()


# ------------------------------------------------------------------ kuruluş (sabit tohum)
static func _build(vid: String, clan: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%s" % [vid, clan, String(Game.profile.get("world_seed", Game.profile.get("created", "cw")))])
	var target: int = int(pop_map(vid).get(clan, 50)) - named(vid, clan).size()
	var r := {"m": {}, "seq": 0, "h": 0}
	var used := {}
	while (r["m"] as Dictionary).size() < target:
		var h: int = int(r["h"])
		r["h"] = h + 1
		var left: int = target - (r["m"] as Dictionary).size()
		# hane: bazen büyükanne / büyükbaba, bir çift, çocuklar (anime klan evleri: üç kuşak bir arada)
		var elder_n: int = (1 if rng.randf() < 0.35 else 0) + (1 if rng.randf() < 0.15 else 0)
		var elders := []
		for i in mini(elder_n, left):
			elders.append(_new(r, rng, clan, h, rng.randf_range(58.0, 82.0), rng.randf() < 0.5, used))
		left = target - (r["m"] as Dictionary).size()
		if left <= 0:
			break
		var ay := rng.randf_range(24.0, 52.0)
		var dad := _new(r, rng, clan, h, ay + rng.randf_range(0.0, 4.0), false, used)
		var mom: Dictionary = {}
		if target - (r["m"] as Dictionary).size() > 0 and rng.randf() < 0.85:
			mom = _new(r, rng, clan, h, ay, true, used)
			dad["s"] = mom["id"]
			mom["s"] = dad["id"]
		for e in elders:
			dad["p"] = [String(e["id"])] if dad.get("p", []).is_empty() else dad["p"]
		var kids: int = rng.randi_range(0, 3) if ay > 26.0 else rng.randi_range(0, 1)
		for i in kids:
			if (r["m"] as Dictionary).size() >= target:
				break
			var ky := rng.randf_range(0.5, minf(ay - 18.0, 24.0))
			var k := _new(r, rng, clan, h, ky, rng.randf() < 0.5, used)
			k["p"] = [String(dad["id"])] + ([String(mom["id"])] if not mom.is_empty() else [])
	# klan başı: en güçlü / en yaşlı jōnin; büyükler: 55+ yaşın en saygınları (ilk 3)
	var all_m: Array = (r["m"] as Dictionary).values()
	var cands := all_m.filter(func(p): return int(p["r"]) == 3 and years(p) < 70.0)
	if cands.is_empty():
		cands = all_m.filter(func(p): return years(p) >= 25.0)
	cands.sort_custom(func(a, b): return years(a) > years(b))
	if not cands.is_empty():
		cands[0]["hd"] = true
	var olds := all_m.filter(func(p): return years(p) >= 55.0 and not p.get("hd", false))
	olds.sort_custom(func(a, b): return years(a) > years(b))
	for i in mini(3, olds.size()):
		olds[i]["el"] = true
	return r


static func _new(r: Dictionary, rng: RandomNumberGenerator, clan: String, h: int, y: float, female: bool, used: Dictionary) -> Dictionary:
	r["seq"] = int(r["seq"]) + 1
	var id := "%s%d" % [clan.substr(0, 3), int(r["seq"])]
	var pool: Array = ClanWorld.GIVEN_F if female else ClanWorld.GIVEN_M
	var g: String = String(pool[rng.randi() % pool.size()])
	var tries := 0
	while used.has(g + str(female)) and tries < 6:   # aynı klanda aynı ad az olsun
		g = String(pool[rng.randi() % pool.size()])
		tries += 1
	used[g + str(female)] = true
	var p := {"id": id, "g": g, "f": female, "b": Aging.aclock() - y * Aging.YEAR, "r": 0, "h": h, "p": [], "s": ""}
	_set_rank(p, rng, clan, y)
	(r["m"] as Dictionary)[id] = p
	return p


static func _set_rank(p: Dictionary, rng: RandomNumberGenerator, clan: String, y: float) -> void:
	if y < 12.0:
		p["r"] = 0
		p["j"] = "akademi öğrencisi" if y >= 6.0 else ""
		return
	if y < 16.0:
		p["r"] = 1 if rng.randf() < NINJA_SHARE else 0
		p["j"] = "" if int(p["r"]) > 0 else "çırak"
		return
	if rng.randf() < NINJA_SHARE:
		var q := rng.randf()
		var jon := 0.18 + clampf((y - 22.0) / 30.0, 0.0, 0.25)
		p["r"] = 3 if q < jon else (2 if q < jon + 0.45 else 1)
		p["j"] = "emekli ninja" if y >= 62.0 else ""
	else:
		p["r"] = 0
		var tr: Array = TRADE.get(clan, []) + TRADE_ANY
		p["j"] = String(tr[rng.randi() % tr.size()]) if y < 70.0 else "emekli"


# ------------------------------------------------------------------ yıllar: evlilik, doğum, akademi, terfi, yaşlılık
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or Game.profile.is_empty():
		return
	_t = 20.0
	var yr := int(floor(Aging.aclock() / Aging.YEAR))
	var last := int(Game.profile.get("clan_folk_y", yr))
	Game.profile["clan_folk_y"] = yr
	if yr <= last:
		return
	for y in mini(yr - last, 5):
		for vid in POP:
			if LazyFx.g("VillageFall").down(vid):
				continue
			for clan in pop_map(vid):
				if not D().get(vid, {}).has(clan):
					continue
				_year(vid, clan)


static func _year(vid: String, clan: String) -> void:
	var r := rec(vid, clan)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var ms := members(vid, clan)
	if ms.is_empty():
		return
	for p in ms:
		var y := years(p)
		# yaşlılık (70'ten sonra artan ihtimal)
		if y > 70.0 and rng.randf() < clampf((y - 70.0) / 25.0, 0.02, 0.6):
			kill_one(vid, clan, p, "yaşlılıktan öldü")
			continue
		# akademiden genin, terfiler
		if int(p["r"]) == 0 and y >= 12.0 and y < 13.0 and String(p.get("j", "")) == "akademi öğrencisi":
			p["r"] = 1 if rng.randf() < NINJA_SHARE else 0
			p["j"] = "" if int(p["r"]) > 0 else String((TRADE.get(clan, []) + TRADE_ANY).pick_random())
		elif int(p["r"]) == 1 and y >= 15.0 and rng.randf() < 0.18:
			p["r"] = 2
		elif int(p["r"]) == 2 and y >= 21.0 and rng.randf() < 0.07:
			p["r"] = 3
		elif int(p["r"]) == 0 and y >= 6.0 and y < 7.0 and String(p.get("j", "")) == "":
			p["j"] = "akademi öğrencisi"
	# evlilik: klan içi bekâr yetişkinler (klan dışı eş klan adını alır, ayrıca sayılmaz)
	var singles := members(vid, clan).filter(func(p): return String(p.get("s", "")) == "" and years(p) >= 19.0 and years(p) <= 40.0)
	for p in singles:
		if String(p.get("s", "")) != "" or rng.randf() > 0.12:
			continue
		var mate := {}
		for q in singles:
			if q != p and bool(q["f"]) != bool(p["f"]) and String(q.get("s", "")) == "" and absf(years(q) - years(p)) < 8.0:
				mate = q
				break
		if mate.is_empty():   # klan dışından gelin / damat: hanenin yeni üyesi
			mate = _new(r, rng, clan, int(p["h"]), clampf(years(p) + rng.randf_range(-4.0, 4.0), 18.0, 45.0), not bool(p["f"]), {})
			mate["j"] = String(mate.get("j", "")) + (" (evlilikle)" if String(mate.get("j", "")) != "" else "evlilikle geldi")
		p["s"] = mate["id"]
		mate["s"] = p["id"]
		mate["h"] = p["h"]
	# doğum: evli, anne 19-42 yaş, hanede son 2 yılda doğan yok
	for p in members(vid, clan):
		if not bool(p["f"]) or String(p.get("s", "")) == "" or years(p) < 19.0 or years(p) > 42.0:
			continue
		if rng.randf() > 0.22:
			continue
		var baby := _new(r, rng, clan, int(p["h"]), 0.0, rng.randf() < 0.5, {})
		baby["p"] = [String(p["id"]), String(p["s"])]


# ------------------------------------------------------------------ ölümler
static func kill_one(vid: String, clan: String, p: Dictionary, why: String) -> void:
	if p.get("d", false):
		return
	p["d"] = true
	p["w"] = why
	p["dt"] = Aging.clock()
	if p.has("beast"):   # köyün jinchūriki'si (Kage'nin seçtiği) başka yoldan öldü: canavar serbest, taşıyıcı kaydı kapanır (#69)
		LazyFx.g("BeastTransfer").folk_died(vid, clan, p, why)
	if p.get("hd", false):   # yeni klan başı: en yaşlı jōnin
		p["hd"] = false
		if LazyFx.g("VillageFall").siege(vid):
			rec(vid, clan)["head_lost"] = true   # kuşatmada başını kaybeden klanın direnci kırılır
		var c := ninjas(vid, clan).filter(func(q): return int(q["r"]) == 3)
		if c.is_empty():
			c = members(vid, clan).filter(func(q): return years(q) >= 25.0)
		c.sort_custom(func(a, b): return years(a) > years(b))
		if not c.is_empty():
			c[0]["hd"] = true
			c[0]["hd_t"] = Aging.clock()   # yeni baş: tanınmak ister (ClanIssues "bas")
			LazyFx.g("Journal").add("%s klanının yeni başı %s." % [ClanWorld.clan_name(clan), pname(c[0], clan)])
	if count(vid, clan) == 0:
		WorldPeople._clan_check({"clan": clan, "village": vid})
	else:
		check_surrender(vid, clan)


## Kuşatmada teslim (2026-11-29 kullanıcı kararı; kanon: Pain Konoha'yı herkesi öldürmeden düşürdü): Kage senin elinden
## öldükten sonra başını kaybeden ve ninjalarının yarısından fazlasını yitiren klan teslim olur, dağılır (sağ kalanlar kaçar);
## bütün klanlar dağılınca köy düşer (VillageFall.check -> WorldPeople.clans_left)
static func siege_start(vid: String) -> void:
	for c in pop_map(vid):
		var r := rec(vid, c)
		if not r.is_empty():
			r["siege_n"] = ninjas(vid, c).size() + named(vid, c).size()
			r.erase("head_lost")


static func dispersed(vid: String, clan: String) -> bool:
	return bool(D().get(vid, {}).get(clan, {}).get("disp", false))


static func check_surrender(vid: String, clan: String) -> void:
	var r := rec(vid, clan)
	if r.is_empty() or r.get("disp", false) or not LazyFx.g("VillageFall").siege(vid):
		return
	var n0: int = int(r.get("siege_n", ninjas(vid, clan).size() + named(vid, clan).size()))
	var n: int = ninjas(vid, clan).size() + named(vid, clan).size()
	if r.get("head_lost", false) and n <= int(ceil(n0 * 0.5)):
		r["disp"] = true
		Hud.banner("%s KLANI TESLİM OLDU" % ClanWorld.clan_name(clan).to_upper(), "Başını ve ninjalarının çoğunu kaybetti. Sağ kalanlar köyden kaçıyor.", Color(0.9, 0.5, 0.3))
		LazyFx.g("Journal").add("%s klanı kuşatmada teslim olup dağıldı." % ClanWorld.clan_name(clan))
		LazyFx.g("VillageFall").check(vid)


static func undisperse(vid: String) -> void:   # köy yeniden kurulunca / kuşatma kalkınca
	for c in pop_map(vid):
		var r := rec(vid, c)
		r.erase("disp")
		r.erase("head_lost")
		r.erase("siege_n")


## n kişi öldür (savaş / kırım / baskın): önce ninjalar (yaşa ve rütbeye göre öne çıkanlar), sonra herkes. Dönen: ölen sayı
static func kill(vid: String, clan: String, n: int, why: String, ninjas_first := true) -> int:
	var pool := members(vid, clan)
	if ninjas_first:
		pool.sort_custom(func(a, b): return int(a["r"]) * 100 - absi(int(years(a)) - 30) > int(b["r"]) * 100 - absi(int(years(b)) - 30))
	else:
		pool.shuffle()
	var k := 0
	for p in pool:
		if k >= n:
			break
		kill_one(vid, clan, p, why)
		k += 1
	return k


## Köyde savaşa çıkan klan ninjası (Enemy) için kayıtlı bir üye: o ölürse kayıtta da ölür
static func pick_fighter(vid: String, clan: String, used: Dictionary) -> Dictionary:
	if dispersed(vid, clan):
		return {}
	var c := ninjas(vid, clan).filter(func(p): return not used.has(String(p["id"])) and years(p) >= 15.0)
	if c.is_empty():
		return {}
	# kuşatmada klan başı önde savaşır (teslim şartı başın düşmesi)
	var sg: bool = LazyFx.g("VillageFall").siege(vid)
	c.sort_custom(func(a, b): return (1000 if sg and a.get("hd", false) else 0) + int(a["r"]) > (1000 if sg and b.get("hd", false) else 0) + int(b["r"]))
	var p: Dictionary = c[0]
	used[String(p["id"])] = true
	return p


## Kayıtlı üyenin klan gözü (Discord 2026-12-14: klan mahallesindeki Uchiha'lar öldürülünce hiç göz çıkmıyordu): kişinin kimliğiyle
## sabit — aynı kişi her doğuşta aynı. Sharingan uyanmış olmak ninjalığa bağlı (rütbe arttıkça olası, WorldPeople ile aynı oran);
## sivil / çocukta Sharingan yok. Byakugan doğuştan, Ketsuryūgan yetişkinde.
static func eye_of(p: Dictionary, clan: String) -> Array:
	var k := int(ClanWorld.EYE_KIND.get(clan, 0))
	var r := int(p.get("r", 0))
	var y := years(p)
	if k == 0 or y < 6.0:
		return [0, 0]
	if k == 2:
		return [2, clampi(r, 1, 3)]
	if k == 3:
		return [3, 1] if y >= 17.0 else [0, 0]
	if r <= 0:
		return [0, 0]
	var roll := float(absi(hash(String(p["id"]) + "|eye")) % 1000) / 1000.0
	return [1, clampi(r, 1, 3)] if roll < 0.35 + r * 0.18 else [0, 0]


static func level_of(p: Dictionary) -> int:
	return int(RANK_LV[int(p["r"])]) + (10 if p.get("hd", false) else 0)


## Bir kayıtlı üyeyi dövüşçüye çevir (klanının görünüşü, teknikleri, Güç'ü); ölünce kayıtta ölür
static func make_enemy(vid: String, clan: String, p: Dictionary) -> Enemy:
	# aynı kişi her doğuşta aynı kıyafet / görünüş (Kage korumaları her iç mekân dönüşünde yeniden doğuyor, kıyafetleri
	# değişiyordu — 2026-11-30): zar kişinin kimliğiyle tohumlanır
	seed(hash("%s|%s|%s" % [vid, clan, String(p["id"])]))
	# köyün kendi ninjası: rütbesinin köy kıyafeti (varsayılan "rogue" kıyafeti + çizik alın bandı veriyordu — Kage korumaları
	# kaçak gibi görünüyordu, 2026-11-30)
	var outfit: String = "rogue" if p.get("rogue", false) else ({3: "jonin", 2: "chunin", 1: "chunin"}.get(int(p.get("r", 0)), "civ"))
	var a: Dictionary = ClanWorld.make_enemy(clan, maxi(8, level_of(p) + (FREED_LV if freed(vid, clan) else 0)), {"female": bool(p["f"]), "village": vid, "outfit": outfit})
	a["name"] = pname(p, clan)
	a["respawn"] = false
	if outfit in ["jonin", "chunin"]:
		# köyün ninjası köyünün formasını giyer (2026-11-30 kullanıcı: "hangi köyün ise onun kıyafetini giysin, çapulcu gibi
		# geziyorlar"): köyün kendi chūnin / jōnin seti + alnında köyün sembollü koruyucusu
		var lk: Dictionary = (a["look"] as Dictionary).duplicate()
		var hi: Dictionary = Progress.HOME_VILLAGES.get(vid, Progress.HOME_VILLAGES["konoha"])
		lk["band"] = hi["band"]
		lk["band_style"] = "head"
		lk["village"] = vid
		LazyFx.g("Outfits").village_set(lk, vid, outfit == "jonin")
		a["look"] = lk
	if p.has("beast"):   # köyün jinchūriki'si (BeastTransfer): canavarın chakrasıyla dövüşür
		a["beast"] = String(p["beast"])
	var e := Enemy.new()
	e.setup(a)
	randomize()
	e.set_meta("clan_folk", [vid, clan, String(p["id"])])
	return e


static func on_enemy_died(e: Node, info: Dictionary) -> void:
	if not e.has_meta("clan_folk"):
		return
	var cf: Array = e.get_meta("clan_folk")
	var r := rec(String(cf[0]), String(cf[1]))
	if r.is_empty() or not (r["m"] as Dictionary).has(String(cf[2])):
		return
	var by_player = info.get("attacker") == Game.player
	var p: Dictionary = r["m"][String(cf[2])]
	if by_player:
		p["by_player"] = true
	kill_one(String(cf[0]), String(cf[1]), p, "%s ile savaşırken öldü" % (String(Game.profile.get("name", "bir ninja")) if by_player else "düşmanları"))


# ------------------------------------------------------------------ köyde görünür yaşam (ClanWorld sakinleri)
static var _stage := {}   # kişi id -> WeakRef(düğüm): aynı kişi aynı anda iki yerde olmasın


static func staged(id: String) -> bool:
	var w = _stage.get(id)
	return w != null and w.get_ref() != null and is_instance_valid(w.get_ref())


static func on_stage(id: String, n: Node) -> void:
	_stage[id] = weakref(n)


## Mahallede görünecek bir üye: sahnede olmayan, yaşayan (bebek değil); çeşitlilik için karışık sıra
static func stage_pick(vid: String, clan: String, prefer_head := false) -> Dictionary:
	var c := members(vid, clan).filter(func(p): return not staged(String(p["id"])) and years(p) >= 4.0)
	if c.is_empty():
		return {}
	if prefer_head:   # klan başı gündüz mahallesinde, evinin önünde bulunur (ziyaret edilebilsin)
		for p in c:
			if p.get("hd", false):
				return p
	return c.pick_random()


static func _nm(vid: String, clan: String, id: String) -> String:
	var p: Dictionary = rec(vid, clan).get("m", {}).get(id, {})
	return String(p.get("g", "")) if not p.is_empty() else ""


## Kişinin kendi hayatından konuşma satırları (rütbesi, mesleği, ailesi, klandaki yeri)
static func life_lines(vid: String, clan: String, p: Dictionary) -> Array:
	var L = LazyFx.g("Lang")
	var out := []
	var y := int(years(p))
	var rk: String = ["", "genin", "chūnin", "jōnin"][int(p["r"])]
	var job := String(p.get("j", ""))
	if p.get("hd", false):
		out.append(L.t("%s klanının başıyım. Klanımızın her kararı benim omzumda.") % ClanWorld.clan_name(clan))
	elif p.get("el", false):
		out.append(L.t("Klanın büyüklerindenim; %d yaşımda gençlere yol gösteriyorum.") % y)
	if rk != "":
		out.append(L.t("Ben %s, %s rütbesinde ninjayım.") % [String(p["g"]), rk])
	elif job == "akademi öğrencisi":
		out.append(L.t("Ben %s, %d yaşındayım; akademide okuyorum.") % [String(p["g"]), y])
	elif job != "":
		out.append(L.t("Ben %s, %s olarak çalışıyorum.") % [String(p["g"]), L.t(job.replace(" (evlilikle)", ""))])
	var sp := String(p.get("s", ""))
	if sp != "":
		var sn := _nm(vid, clan, sp)
		if sn != "":
			out.append(L.t("Eşim %s; aynı evde yaşıyoruz.") % sn)
	var kids: Array = members(vid, clan).filter(func(q): return String(p["id"]) in (q.get("p", []) as Array))
	if not kids.is_empty():
		out.append(L.t("Çocuklarım: %s.") % ", ".join(PackedStringArray(kids.map(func(q): return String(q["g"])))))
	var dead_kin: Array = (rec(vid, clan).get("m", {}) as Dictionary).values().filter(func(q): return q.get("d", false) and (String(q["id"]) == sp or String(p["id"]) in (q.get("p", []) as Array) or String(q["id"]) in (p.get("p", []) as Array)))
	for q in dead_kin.slice(0, 1):
		out.append(L.t("%s'yi kaybettik (%s). Hâlâ yasını tutuyoruz.") % [String(q["g"]), L.t(String(q.get("w", "")))])
	return out


# ------------------------------------------------------------------ haneler = köyün gerçek evleri
## Köyün ev kapıları (köy önbelleğindeki VillageLife.doors) klanlara dağıtılır: Konoha'da Uchiha / Hyūga kendi
## mahallelerindeki evleri alır; diğer klanlar köy merkezi çevresinde birbirine komşu bir dilim (kalabalık klan daha geniş).
## Her hane bir kapıya düşer (kapı azsa haneler paylaşır). Sabit: aynı köy her açılışta aynı dağılım.
static var _doors := {}   # köy -> {klan: [kapı Vector3]}


static func clan_doors(vid: String, clan: String) -> Array:
	var nd: int = _houses_src(vid).size()
	if not _doors.has(vid) or int(_doors[vid].get("_n", -1)) != nd:   # köy yüklendikçe ev listesi dolar: değişince yeniden dağıt
		_assign_doors(vid)
	var base: Array = (_doors.get(vid, {}) as Dictionary).get(clan, [])
	var r := rec(vid, clan)
	if r.is_empty() or (not r.has("xd") and not r.has("ld")):
		return base
	# kalıcı değişiklikler: genişleyen mahallenin devraldığı evler (xd), kaybedilen evler (ld)
	var lost: Dictionary = r.get("ld", {})
	var out := base.filter(func(q): return not lost.has("%d_%d" % [roundi(q.x), roundi(q.z)]))
	for a in r.get("xd", []):
		out.append(Vector3(float(a[0]), float(a[1]), float(a[2])))
	return out


## Mahalle genişler: klanın evlerinin merkezine en yakın komşu klandan k ev devralınır (kayıtta kalıcı). Dönen: [komşu, sayı]
static func extend_district(vid: String, clan: String, k: int) -> Array:
	var mine := clan_doors(vid, clan)
	if mine.is_empty() or k <= 0:
		return []
	var cen := Vector3.ZERO
	for q in mine:
		cen += q
	cen /= mine.size()
	var best_c := ""
	var bd := 1e9
	for c2 in clans(vid):
		if c2 == clan:
			continue
		for q in clan_doors(vid, c2):
			var d: float = Vector2(q.x - cen.x, q.z - cen.z).length()
			if d < bd:
				bd = d
				best_c = c2
	if best_c == "":
		return []
	var theirs: Array = clan_doors(vid, best_c).duplicate()
	theirs.sort_custom(func(a, b): return a.distance_to(cen) < b.distance_to(cen))
	var take: Array = theirs.slice(0, mini(k, maxi(0, theirs.size() - 1)))   # komşuya en az bir ev kalır
	var r := rec(vid, clan)
	var rn := rec(vid, best_c)
	if not r.has("xd"):
		r["xd"] = []
	if not rn.has("ld"):
		rn["ld"] = {}
	for q in take:
		r["xd"].append([q.x, q.y, q.z])
		rn["ld"]["%d_%d" % [roundi(q.x), roundi(q.z)]] = true
	return [best_c, take.size()]


## Köyün evleri: çatı noktaları (köy önbelleği Builder.roof_points; her çatı bir ev) — Kapı listesi (VillageLife.doors)
## Konoha'da yalnız birkaç evi kapsıyor
static func _houses_src(vid: String) -> Array:
	return (Builder.roof_points as Dictionary).get(vid.to_lower(), [])


static func house_pos(vid: String, clan: String, h: int) -> Variant:
	var ds := clan_doors(vid, clan)
	if ds.is_empty():
		return null
	return ds[absi(h) % ds.size()]


static func _assign_doors(vid: String) -> void:
	var roofs: Array = _houses_src(vid)
	var v: Dictionary = Game.village(vid)
	if roofs.is_empty() or v.is_empty():
		_doors[vid] = {"_n": roofs.size()}
		return
	# her evin önü: eve en yakın sokak noktası (20 m ızgara; yoksa evden köy merkezine doğru 6 m)
	var cen: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var life = ClanWorld._life() if Game.get_tree() else null
	var sts: Array = life._streets(v) if life != null and life.has_method("_streets") else []
	var grid := {}
	for q in sts:
		var key := Vector2i(int(floor(q.x / 20.0)), int(floor(q.z / 20.0)))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(q)
	var all_d := []
	var seen := {}
	for rp in roofs:
		var best = null
		var bd := 1e9
		var kc := Vector2i(int(floor(rp.x / 20.0)), int(floor(rp.z / 20.0)))
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for q in grid.get(kc + Vector2i(dx, dz), []):
					var dd: float = Vector2(q.x - rp.x, q.z - rp.z).length()
					if dd < bd:
						bd = dd
						best = q
		var door: Vector3
		if best != null and bd < 26.0:
			door = best
		else:
			var to_c := Vector3(cen.x - rp.x, 0, cen.z - rp.z).normalized()
			door = Vector3(rp.x, 0, rp.z) + to_c * 6.0
		var dk := Vector2i(roundi(door.x), roundi(door.z))
		if seen.has(dk):   # iki ev aynı sokak noktasına düştü: biraz ayır
			door += Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
		seen[dk] = true
		door.y = Game.ground_height(door.x, door.z)
		all_d.append(door)
	var out := {}
	var left: Array = all_d.duplicate()
	if vid == "konoha":
		# 2026-11-30: dizi içinde "in" araması karesel kalıyordu (ilk turda ~0,8 sn donma) -> dizin kümesiyle tek geçiş
		var taken := {}
		for c in ClanWorld.KONOHA_DISTRICT:
			var dd: Array = ClanWorld.KONOHA_DISTRICT[c]
			var dc: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])) + (dd[0] as Vector2))
			var rr: float = float(dd[1]) * 1.1
			var mine := []
			for qi in all_d.size():
				if taken.has(qi):
					continue
				var q: Vector3 = all_d[qi]
				if Vector2(q.x - dc.x, q.z - dc.z).length() < rr:
					mine.append(q)
					taken[qi] = true
			if not mine.is_empty():
				out[c] = mine
		left = []
		for qi in all_d.size():
			if not taken.has(qi):
				left.append(all_d[qi])
	left.sort_custom(func(a, b): return atan2(a.z - cen.z, a.x - cen.x) < atan2(b.z - cen.z, b.x - cen.x))
	var rest := clans(vid).filter(func(c): return not out.has(c))
	var hh := {}
	var tot := 0
	for c in rest:
		hh[c] = maxi(1, int(rec(vid, c).get("h", 1)))
		tot += int(hh[c])
	var i := 0
	for c in rest:
		var k: int = maxi(1, int(round(float(left.size()) * float(hh[c]) / maxf(1.0, float(tot)))))
		out[c] = left.slice(i, mini(left.size(), i + k))
		if (out[c] as Array).is_empty() and not left.is_empty():
			out[c] = [left[i % left.size()]]
		i += k
	out["_n"] = roofs.size()
	_doors[vid] = out
