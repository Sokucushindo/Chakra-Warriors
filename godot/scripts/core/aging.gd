class_name Aging
## Yaş + vücut tipi. Tek oyun saati (profile "clock", sn) işler; herkesin doğum anı ("born_t") tutulur, yaş ondan çıkar.
## Görünüş CharacterModel'de (look "years" / "fat" / "mus"): evre boyu, ağaran saç, yüz çizgileri, kambur, göbek / kas.
## Güce ya da ölüme etkisi YOK (yalnız görünüş).

const YEAR := 2400.0   # sn / yıl (oyunda 2 gün): 450'de karakter günde ~2.7 yaş büyüyordu (kullanıcı: çok hızlı yaşlanıyor)
const AGE_RATE := 0.5   # oyun saatinin yaş saatine oranı
const RANK_START := [8.0, 12.0, 16.0, 22.0, 26.0]   # yaşı bilinmeyen eski kayıt
const GREY := Color(0.7, 0.7, 0.72)
const WHITE := Color(0.94, 0.94, 0.95)

static var _chk := 0.0
static var _shown := {}


static func clock() -> float:
	return float(Game.profile.get("clock", 0.0))


## Yaş saati: doğum anları (born_t) ve yaşlar bununla ölçülür (dünya saatinden yavaş, bkz. AGE_RATE)
static func aclock() -> float:
	return clock() - float(Game.profile.get("age_lag", 0.0))


static func years(d: Dictionary) -> float:
	return (aclock() - float(d.get("born_t", aclock()))) / YEAR


static func set_years(d: Dictionary, y: float) -> void:
	d["born_t"] = aclock() - y * YEAR


static func stage(y: float) -> String:
	return "child" if y < 12.0 else "teen" if y < 15.5 else "young" if y < 19.0 else "adult"


static func _h(seed_s: String, salt: int) -> float:
	return float(absi(hash("%s#%d" % [seed_s, salt])) % 10000) / 10000.0


# ---------------------------------------------------------------------- görünüş (CharacterModel.setup çağırır)
## look "years" varsa: evre, ağaran saç (kişiye göre 40-58 arası başlar), solan ten, çizgi ve yaşlılık oranları
static func apply_look(look: Dictionary) -> void:
	if not look.has("years") or look.get("aged", false):
		return
	var y = float(look["years"])
	look["aged"] = true   # aynı görünüm ikinci kez kurulursa (klon) saç bir daha ağarmasın
	if not look.has("age_fixed"):
		look["age"] = stage(y)
	var sd = String(look.get("age_seed", "x"))
	if look.get("hair") is Color:
		if not look.has("hair0"):
			look["hair0"] = look["hair"]
		var onset = 40.0 + _h(sd, 1) * 18.0
		var k = clampf((y - onset) / 18.0, 0.0, 1.0)
		var c: Color = look["hair0"]
		c = c.lerp(GREY, clampf(k * 1.5, 0.0, 1.0)).lerp(WHITE, clampf((k - 0.55) / 0.45, 0.0, 1.0))
		look["hair"] = c
	var old = smoothstep(55.0, 84.0, y)
	look["old"] = old
	look["lines"] = smoothstep(36.0, 72.0, y)
	if look.get("skin") is Color and old > 0.0:
		if not look.has("skin0"):
			look["skin0"] = look["skin"]
		var s: Color = look["skin0"]
		var g = s.get_luminance()
		look["skin"] = s.lerp(Color(g, g * 0.97, g * 0.95), 0.22 * old)


# ---------------------------------------------------------------------- oyuncu
static func player_years() -> float:
	var pr: Dictionary = Game.profile
	var rk = clampi(int(pr.get("rank", 0)), 0, 4)
	if not pr.has("born_t"):
		set_years(pr, float(RANK_START[rk]))
	var y = years(pr)
	var b0 = float(pr.get("born_t", 0.0))
	# 2026-12-11 kullanıcı: rütbe atlayınca yaş sıçraması / akademide yaşın donması yok — kanonda Itachi 7'de mezun, 10'da chūnin,
	# 13'te ANBU; karakter yalnız oyun saatiyle doğal büyür (RANK_MIN artık kullanılmıyor)
	var shift = b0 - float(pr.get("born_t", 0.0))
	if absf(shift) > 0.01:
		_kin_shift(shift)   # senin yaşın sıçradı / durdu: aile aynı farkla kayar (ağabey senden küçük kalmasın)
	if not pr.get("kin_age_ok", false):
		pr["kin_age_ok"] = true
		_kin_repair(y)
	return y


## Ailenin doğum anını senin kaymanla aynı miktarda kaydırır
static func _kin_shift(shift: float) -> void:
	for f in LazyFx.g("Friends").all().values():
		if f is Dictionary and String(f.get("kin", "")) in ["baba", "anne", "kardeş"] and f.has("born_t"):
			f["born_t"] = float(f["born_t"]) - shift


## Eski kayıt onarımı: ağabey/abla senden büyük, küçük kardeş küçük, anne-baba en az 20 yaş büyük
static func _kin_repair(me: float) -> void:
	for f in LazyFx.g("Friends").all().values():
		if not (f is Dictionary) or not f.has("born_t"):
			continue
		var k = String(f.get("kin", ""))
		var y = years(f)
		var r = _h(String(f.get("id", f.get("name", "?"))), 3)
		if k == "kardeş" and f.get("elder", false) and y < me + 1.0:
			set_years(f, me + 2.0 + r * 3.0)
		elif k == "kardeş" and not f.get("elder", false) and y > me - 1.0:
			set_years(f, maxf(6.0, me - 2.0 - r * 3.0))
		elif k in ["baba", "anne"] and y < me + 20.0:
			set_years(f, me + 23.0 + r * 9.0)


## Ömür: kişiye göre 76-92 yıl. Dolunca mezun çocuğun varsa yol ona geçer (Legacy.old_age)
static func lifespan() -> float:
	var pr: Dictionary = Game.profile
	if not pr.has("life"):
		pr["life"] = 76.0 + _h(String(pr.get("name", "?")), 11) * 16.0
	return float(pr["life"])


static func player_stage() -> String:
	return stage(player_years())


static func body() -> Dictionary:
	var pr: Dictionary = Game.profile
	if not pr.has("body") or not pr["body"] is Dictionary:
		pr["body"] = {"fat": 0.0, "mus": 0.0}
	return pr["body"]


## Oyuncunun görünen vücudu: Akimichi kanonda kalori klanı (tabanı dolgun)
static func player_shape() -> Vector2:
	var b = body()
	# 2026-12-09 kullanıcı: "hepsi domuz gibi, animede ince; sorun kilo sistemiyse kaldır": yemekle kilo alma kalktı, oyuncu
	# bedeni ince tabanda (kilo en çok 0), kas görünüşe yarı yansır. Akimichi kanonda dolgun (Chōji): yalnız onlar.
	var fat = minf(float(b["fat"]), 0.0)
	if String(Game.profile.get("clan", "")) == "akimichi":
		fat = 0.5
	return Vector2(fat, float(b["mus"]) * 0.5)


static func dress_player(look: Dictionary) -> void:
	var y = player_years()
	var sh = player_shape()
	look["years"] = y
	look["age_seed"] = String(Game.profile.get("name", "oyuncu"))
	look["fat"] = sh.x
	look["mus"] = sh.y
	look.erase("aged")
	_shown = {"stage": stage(y), "y": y, "fat": sh.x, "mus": sh.y}


## Yemek: kilo (ramen, ev sofrası, bento)
static func feed(n: float) -> void:
	if Game.profile.is_empty():
		return
	LazyFx.g("MealInvite").fed()   # hafif açlık: tok karın (2026-12-14)
	return   # yemek artık kilo aldırmaz (bkz. player_shape)


## Beden zorlandı (stamina harcaması): kas yapar, yağ yakar
static func effort(n: float) -> void:
	if Game.profile.is_empty() or n <= 0.0:
		return
	var b = body()
	var f = float(b["fat"])
	b["fat"] = clampf(f - n * 0.00003 * (1.0 if f > 0.0 else 0.25), -0.6, 1.0)
	b["mus"] = clampf(float(b["mus"]) + n * 0.00004 * (1.0 - float(b["mus"])), 0.0, 1.0)


## Vuruş / ağır antrenman: kas
static func train(n: float) -> void:
	if Game.profile.is_empty():
		return
	var b = body()
	b["mus"] = clampf(float(b["mus"]) + n * (1.0 - float(b["mus"])), 0.0, 1.0)


static func tick(dt: float) -> void:
	var pr: Dictionary = Game.profile
	pr["clock"] = clock() + dt
	# 2026-12-16 Discord: Güç 100'e varınca karakter 50-60 yaşında oluyordu -> yaşlanma yarı hızda (yıl ~80 dk). Sabit YEAR ve
	# dünya saati değişmez (bekleme süreleri, mevsimler aynı; mevcut kayıtlarda herkesin yaşı olduğu gibi kalır): yaş saati
	# (aclock) dünya saatinin gerisinde kalır. Zaman atlamaları (mühür bekleyişi, Sonsuz Tsukuyomi uykusu) yaşa tam yansır.
	pr["age_lag"] = float(pr.get("age_lag", 0.0)) + dt * (1.0 - AGE_RATE)
	var b = body()
	b["mus"] = maxf(0.0, float(b["mus"]) - dt * 0.000017)   # çalışmazsan günde ~0,02 erir
	_chk -= dt
	if _chk > 0.0:
		return
	_chk = 4.0
	var pl = Game.player
	if pl == null or not is_instance_valid(pl) or pl.get("model") == null or _shown.is_empty():
		return
	preload("res://scripts/core/vessel.gd").tick(pl)   # Fushi Tensei: beden reddi
	var y = player_years()
	if y >= lifespan() - 3.0 and not Cheats.on("noage"):   # Hileler > Yaşlılıktan ölüm yok
		LazyFx.g("Legacy").old_age(y, lifespan())
	var sh = player_shape()
	var m = pl.model
	if stage(y) != String(_shown["stage"]):
		pl.rebuild_model()   # boy evresi değişti (çocuk -> genç -> yetişkin)
		return
	if absf(sh.x - float(_shown["fat"])) > 0.015 or absf(sh.y - float(_shown["mus"])) > 0.015:
		_shown["fat"] = sh.x
		_shown["mus"] = sh.y
		m.look["fat"] = sh.x
		m.look["mus"] = sh.y
		m.apply_shape()
	if y - float(_shown["y"]) >= 0.5 and y > 34.0:
		_shown["y"] = y
		m.refresh_years(y)


# ---------------------------------------------------------------------- dünya ninjaları (WorldPeople kaydı)
static func person_years(p: Dictionary) -> float:
	if not p.has("born_t"):
		var id = String(p.get("id", p.get("name", "?")))
		var rk = clampi(int(p.get("rank", 0)), 0, 3)
		var lo = [12.0, 16.0, 22.0, 30.0][rk]
		var span = [7.0, 20.0, 38.0, 40.0][rk]
		var r = _h(id, 3)
		# kendi ailen / eşin: yaşı senin yaşına bağlı
		var kin = String(p.get("kin", ""))
		var me = player_years()
		if p.get("child", false) or p.get("pupil", false):
			set_years(p, clampf(12.0 + r * 3.0, 12.0, maxf(12.0, me - 15.0)) if p.get("child", false) else 12.0 + r * 3.0)
			return years(p)
		if kin in ["baba", "anne"]:
			set_years(p, me + 23.0 + r * 9.0)
			return years(p)
		if kin == "kardeş":
			set_years(p, maxf(6.0, me + (2.0 + r * 3.0) * (1.0 if p.get("elder", false) else -1.0)))
			return years(p)
		if String(p.get("romance", "")) in ["sevgili", "eş"] or p.has("squad_key") and String(p.get("squad_key", "")) != "sensei":
			set_years(p, maxf(12.0, me - 2.0 + r * 4.0))
			return years(p)
		set_years(p, lo + span * pow(r, 1.3) + float(p.get("level", 20)) / 200.0 * 6.0)
	return years(p)


## Kişinin vücudu: doğuştan yapı (sabit tohum) + bugünkü hâli (Güç'ü arttıkça kaslanır, yaş aldıkça kilo alır)
static func person_shape(p: Dictionary) -> Vector2:
	var id = String(p.get("id", p.get("name", "?")))
	var y = person_years(p)
	var r1 = _h(id, 5)
	var fat = -0.45 + r1 * 0.7
	if _h(id, 6) < 0.07:
		fat = 0.4 + r1 * 0.5   # nadiren iri yapılı ninja
	if String(p.get("clan", "")) == "akimichi":
		fat = 0.55 + r1 * 0.45
	fat += clampf((y - 35.0) / 40.0, 0.0, 0.3)
	var mus = float(p.get("level", 20)) / 200.0 * 0.6 + (_h(id, 7) - 0.35) * 0.5
	if String(p.get("village", "")) == "kumo":
		mus += 0.15   # Kumo: iri, kaslı yapı (Raikage, Darui, Killer B)
	return Vector2(clampf(fat, -0.6, 1.0), clampf(mus, 0.0, 1.0))


static func dress_person(look: Dictionary, p: Dictionary) -> void:
	var sh = person_shape(p)
	look["years"] = person_years(p)
	look["age_seed"] = String(p.get("id", p.get("name", "?")))
	look["fat"] = sh.x
	look["mus"] = sh.y
	look.erase("aged")


# ---------------------------------------------------------------------- kayıtsız kişiler (köylü, görev kişisi)
## Evresi verilmişse o evrenin içinde, yoksa yetişkin nüfus dağılımından bir yaş; yapı işe göre (job: 0..1 beden işi)
static func dress_civil(look: Dictionary, labor := 0.2, elder := false) -> void:
	if look.has("years"):
		return
	var st = String(look.get("age", "adult"))
	var y: float
	match st:
		"child":
			y = randf_range(6.0, 11.5)
		"teen":
			y = randf_range(12.0, 15.4)
		"young":
			y = randf_range(15.6, 18.9)
		_:
			y = randf_range(66.0, 86.0) if elder else 19.0 + 60.0 * pow(randf(), 1.7)
	look["years"] = y
	look["age_seed"] = str(randi())
	var r = randf()
	look["fat"] = clampf(-0.5 + r * r * 0.7 - labor * 0.3 + clampf((y - 35.0) / 40.0, 0.0, 0.2), -0.6, 0.25)   # 2026-12-09: halk da ince (en çok hafif dolgun)
	look["mus"] = clampf(labor * 0.4 + randf_range(-0.1, 0.15), 0.0, 0.5)
