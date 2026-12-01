extends RefCounted
## Köy yatırımları (2026-11-30 kullanıcı: "köylere yatırım, gelir artırma olsun ki klanların isteklerini karşılayalım; yapıların
## haritada karşılığı olsun, yerlerini dikkatli seç, köyün temasına uysun; para yoksa yapılamasın").
## Kage İmar Sorumlusu'yla (Fushin Bugyō, makamda) ya da defterden yatırım yapar: hazineden bedel düşer (yetmezse olmaz), yapının
## yeri köyde dikkatle seçilir (yola yakın ama yolda değil, bina / ağaç / sur yok, zemin düz, öbür yatırımlardan uzak), birkaç gün
## inşaat iskelesi durur, sonra köyün kendi üslubunda (Builder + VillageStyles evleri) yapı çıkar, günlük gelire eklenir, haritada
## işaretlenir. Yapılar köyün kaydında kalır: Kage değişse de köyündür.
const P := {
	# ortak: her köyde
	"ichiba": {"name": "Ichiba", "desc": "Pazar sokağı: tezgâhlar, tüccarlar", "cost": 30000, "days": 2, "inc": 1800, "w": 15.0, "d": 9.0, "ring": [0.2, 0.55]},
	"ryokan": {"name": "Ryokan", "desc": "Han: yolcular, tüccarlar, elçiler konaklar", "cost": 50000, "days": 3, "inc": 2500, "w": 14.0, "d": 13.0, "ring": [0.3, 0.65], "rep": 4},
	"dojo": {"name": "Dōjō", "desc": "Eğitim salonu: takımların gücü artar, öğrenci ücretleri", "cost": 40000, "days": 3, "inc": 800, "w": 16.0, "d": 17.0, "ring": [0.35, 0.75], "squad": 6},
	# köyün kendi teması
	"hatake": {"name": "Hatake", "desc": "Pirinç ve sebze tarlaları (Ateş Ülkesi'nin bereketli toprağı)", "cost": 25000, "days": 2, "inc": 1500, "w": 22.0, "d": 17.0, "ring": [0.6, 0.9], "only": "konoha"},
	"oashisu": {"name": "Oashisu", "desc": "Vaha sarnıcı ve hurma bahçesi (çölde su altından değerli)", "cost": 35000, "days": 3, "inc": 1800, "w": 18.0, "d": 18.0, "ring": [0.35, 0.8], "only": "suna", "rep": 3},
	"uogashi": {"name": "Uogashi", "desc": "Balık hali: Su Ülkesi'nin sisli denizinden gelen av", "cost": 30000, "days": 2, "inc": 2000, "w": 18.0, "d": 9.0, "ring": [0.35, 0.85], "only": "kiri"},
	"kajiba": {"name": "Kajiba", "desc": "Demirhane: Yıldırım Ülkesi'nin dağ demirinden silah", "cost": 40000, "days": 3, "inc": 2200, "w": 14.0, "d": 12.0, "ring": [0.3, 0.8], "only": "kumo"},
	"ishikiriba": {"name": "Ishikiriba", "desc": "Taş ocağı: Toprak Ülkesi'nin kayasından yapı taşı", "cost": 35000, "days": 3, "inc": 2200, "w": 18.0, "d": 16.0, "ring": [0.45, 0.9], "only": "iwa"},
}
const KANJI := {"ichiba": "市", "ryokan": "宿", "dojo": "道", "hatake": "畑", "oashisu": "泉", "uogashi": "魚", "kajiba": "鍛", "ishikiriba": "石"}
const STYLE := {"konoha": "konoha", "suna": "suna", "kiri": "kiri", "kumo": "kumo", "iwa": "iwa"}
## köyün renkleri: [ana, vurgu, ahşap]
const PAL := {
	"konoha": [Color(0.86, 0.8, 0.68), Color(0.78, 0.24, 0.18), Color(0.42, 0.28, 0.16)],
	"suna": [Color(0.8, 0.66, 0.46), Color(0.62, 0.36, 0.2), Color(0.5, 0.38, 0.24)],
	"kiri": [Color(0.62, 0.68, 0.72), Color(0.26, 0.42, 0.58), Color(0.32, 0.3, 0.3)],
	"kumo": [Color(0.86, 0.86, 0.84), Color(0.25, 0.45, 0.72), Color(0.4, 0.34, 0.28)],
	"iwa": [Color(0.56, 0.46, 0.36), Color(0.6, 0.26, 0.18), Color(0.36, 0.27, 0.2)],
}

static var built := {}   # "vid|pid" -> {node, state}
static var _t := 0.0
static var _konoha: Node = null


static func L():
	return LazyFx.g("Lang")


static func D(vid: String) -> Dictionary:
	if not Game.profile.has("invest"):
		Game.profile["invest"] = {}
	if not Game.profile["invest"].has(vid):
		Game.profile["invest"][vid] = {}
	return Game.profile["invest"][vid]


## Klan mahallesi işleri (ClanScene: klan kararının dünyadaki yapısı); gelir getirmez, kalıcıdır
const WORK := {
	"okul": ["Klan okulu", 12.0, 10.0, "学"], "kanal": ["Su kanalı", 4.0, 16.0, "水"], "kuyu": ["Kuyu", 4.0, 4.0, "井"],
	"ev": ["Yeni evler", 10.0, 9.0, "家"], "dukkan": ["Klan dükkânı", 10.0, 9.0, "店"], "yasli": ["Yaşlılar evi", 12.0, 10.0, "老"],
	"tapinak": ["Ata tapınağı", 8.0, 10.0, "社"], "kule": ["Nöbet kulesi", 5.0, 5.0, "見"], "yol": ["Taş yol", 4.0, 22.0, "道"],
	"kovan": ["Böcek kovanları", 10.0, 8.0, "蟲"], "duvar": ["Kum fırtınası duvarı", 20.0, 3.0, "壁"], "atolye": ["Kukla atölyesi", 11.0, 9.0, "傀"],
	"maden": ["Maden girişi", 10.0, 8.0, "鉱"], "salon": ["Klan meclis salonu", 14.0, 11.0, "会"], "restoran": ["Klan lokantası", 11.0, 9.0, "食"],
}


## Yatırımın ya da klan işinin bilgisi: {name, desc, inc, w, d, kanji}
static func spec(vid: String, pid: String) -> Dictionary:
	var r: Dictionary = D(vid).get(pid, {})
	if r.has("work"):
		var w: Array = WORK[String(r["work"])]
		return {"name": "%s — %s" % [LazyFx.g("ClanPolitics").cn(String(r["clan"])), L().t(String(w[0]))], "desc": L().t(String(w[0])), "inc": 0, "w": w[1], "d": w[2], "kanji": w[3], "work": String(r["work"])}
	var p: Dictionary = P[pid].duplicate()
	p["kanji"] = KANJI[pid]
	return p


## Klan kararının yapısı (ClanScene.on_decision): klanın mahallesinde, bir gün iskele, sonra kalıcı yapı
static func add_work(vid: String, c: String, sub: String) -> void:
	if not WORK.has(sub):
		return
	var pid := "cw_%s_%s" % [c, sub]
	if D(vid).has(pid):
		return
	var w: Array = WORK[sub]
	var center: Vector3 = LazyFx.g("ClanScene").district(vid, c)
	var sp := find_spot_near(vid, center, float(w[1]), float(w[2]))
	if sp.is_empty():
		return
	D(vid)[pid] = {"state": "insaat", "left": 1, "x": sp["x"], "n": sp["n"], "yaw": sp["yaw"], "work": sub, "clan": c}
	Hud.msg(L().t("%s mahallesinde inşaat başladı: %s (haritada ◆).") % [LazyFx.g("ClanPolitics").cn(c), L().t(String(w[0]))], Color(1, 0.85, 0.5), 5.0)
	refresh(vid)


static func projects(vid: String) -> Array:
	return P.keys().filter(func(k): return not P[k].has("only") or String(P[k]["only"]) == vid)


## Bitmiş yatırımların günlük geliri (Kage.daily_income ekler)
static func income(vid: String) -> int:
	var s := 0
	for k in D(vid):
		if String(D(vid)[k]["state"]) == "hazir" and not D(vid)[k].has("work"):
			s += inc_of(k, lvl(vid, k))
	return s


## Kademe (1..3): geliştirme (2026-11-30 kullanıcı: "üç dört bina yapıyorsun, sonrası yok")
const MAX_LV := 3
static func lvl(vid: String, k: String) -> int:
	return int((D(vid).get(k, {}) as Dictionary).get("lv", 1))


## Kademeye göre gelir: her kademe +%60
static func inc_of(k: String, lv: int) -> int:
	return int(round(float(P[k]["inc"]) * (1.0 + 0.6 * (lv - 1)) / 100.0)) * 100


## Geliştirme bedeli: 2. kademe 1.5x, 3. kademe 2.5x
static func up_cost(k: String, lv: int) -> int:
	return int(float(P[k]["cost"]) * (1.5 if lv == 1 else 2.5))


## Günlük bakım: kurulu her yatırım bedelinin %1.5'i x kademe
static func upkeep(vid: String) -> int:
	var s := 0
	for k in D(vid):
		var r: Dictionary = D(vid)[k]
		if r.has("work") or not P.has(k) or String(r["state"]) != "hazir":
			continue
		s += int(float(P[k]["cost"]) * 0.015 * lvl(vid, k))
	return s


static func upgrade(vid: String, pid: String, who: String) -> void:
	var lv := lvl(vid, pid)
	var c := up_cost(pid, lv)
	var k = Kage.st()
	if int(k["funds"]) < c:
		Hud.dialog(who, L().t("Hazinede yeterli para yok, Kage-sama: %s geliştirmesi %d Ryō, hazinede %d var.") % [P[pid]["name"], c, int(k["funds"])], [])
		return
	k["funds"] = int(k["funds"]) - c
	var r: Dictionary = D(vid)[pid]
	r["state"] = "insaat"
	r["left"] = int(P[pid]["days"]) + lv
	r["up"] = lv + 1
	Kage.add_log(L().t("Yatırım: %s %d. kademeye geliştiriliyor (−%d Ryō).") % [P[pid]["name"], lv + 1, c])
	Hud.dialog(who, L().t("İskeleler kuruluyor. %s %d gün sonra %d. kademede açılır; geliştirme sürerken gelir getirmez.") % [P[pid]["name"], int(r["left"]), lv + 1], [])
	refresh(vid)
	Game.save_game()


static func squad_bonus(vid: String) -> int:
	var d: Dictionary = D(vid)
	return int(P["dojo"]["squad"]) if d.has("dojo") and String(d["dojo"]["state"]) == "hazir" else 0


# ------------------------------------------------------------------ İmar Sorumlusu
static func talk() -> void:
	var vid := Progress.home()
	var who: String = L().t("İmar Sorumlusu")
	var d: Dictionary = D(vid)
	var lines := []
	for k in d:
		var r: Dictionary = d[k]
		if r.has("work"):
			continue
		lines.append(L().t("%s: inşaatta, %d gün kaldı") % [P[k]["name"], int(r["left"])] if String(r["state"]) == "insaat" else L().t("%s (%d. kademe): günlük +%d Ryō, bakım −%d") % [P[k]["name"], lvl(vid, k), inc_of(k, lvl(vid, k)), int(float(P[k]["cost"]) * 0.015 * lvl(vid, k))])
	var kst: Dictionary = Kage.st()
	var txt: String = L().t("Köyün yatırımları, Kage-sama. Hazinede %d Ryō var; köyün günlük net geliri %d Ryō (takım maaşları −%d, bina bakımı −%d dahil).") % [int(kst["funds"]), Kage.daily_income(), (kst["squads"] as Array).reduce(func(acc, q): return acc + (Kage.SQUAD_WAGE if String(q.get("status", "")) == "görevde" else Kage.IDLE_WAGE), 0), upkeep(vid)]
	if not lines.is_empty():
		txt += "\n" + "\n".join(PackedStringArray(lines))
	var opts := []
	for k in projects(vid):
		if d.has(k):
			continue
		var pid: String = k
		var p: Dictionary = P[k]
		opts.append({"label": L().t("%s — %s (%d Ryō, %d gün, günlük +%d)") % [p["name"], L().t(String(p["desc"])), int(p["cost"]), int(p["days"]), int(p["inc"])], "cb": func(): order(vid, pid, who)})
	for k in d:   # açık yatırımların geliştirilmesi
		var r2: Dictionary = d[k]
		if r2.has("work") or not P.has(k) or String(r2["state"]) != "hazir" or lvl(vid, k) >= MAX_LV:
			continue
		var uk: String = k
		var lv2 := lvl(vid, k)
		opts.append({"label": L().t("Geliştir: %s → %d. kademe (%d Ryō, günlük +%d)") % [P[k]["name"], lv2 + 1, up_cost(k, lv2), inc_of(k, lv2 + 1) - inc_of(k, lv2)], "cb": func(): upgrade(vid, uk, who)})
	if opts.is_empty():
		txt += "\n" + L().t("Şimdilik yapılacak her şey yapıldı.")
	opts.append({"label": L().t("Kendi cebinden hazineye koy (bugün en çok %d Ryō daha)") % deposit_left(), "cb": func(): deposit_menu(who)})
	Hud.dialog(who, txt, opts)


## Kage kendi cebinden hazineye para koyar; oyun günü başına en çok DEP_CAP (2026-12-01 kullanıcı: "abartı koyamasın, günde 5 k max")
const DEP_CAP := 5000
const GAME_DAY := 1200.0   # Aging saati: bir oyun günü (yıl = 2 gün)


static func deposit_left() -> int:
	var kst: Dictionary = Kage.st()
	var day := int(Aging.clock() / GAME_DAY)
	if int(kst.get("dep_day", -1)) != day:
		return DEP_CAP
	return maxi(0, DEP_CAP - int(kst.get("dep_amt", 0)))


static func deposit_menu(who: String) -> void:
	var left := deposit_left()
	var ryo := int(Game.profile.get("ryo", 0))
	if left <= 0:
		Hud.dialog(who, L().t("Bugün hazineye yeterince koydunuz, Kage-sama. Yarın yine konuşalım."), [])
		return
	var opts := []
	var last := -1
	for amt in [1000, 2500, 5000]:
		var a: int = mini(amt, left)
		if a <= 0 or a == last:
			continue
		last = a
		var aa := a
		opts.append({"label": L().t("%d Ryō koy") % aa, "cb": func(): _deposit(who, aa)})
	opts.append({"label": L().t("Vazgeç"), "cb": func(): pass})
	Hud.dialog(who, L().t("Cebinizde %d Ryō var. Hazineye bugün en çok %d Ryō daha koyabilirsiniz.") % [ryo, left], opts)


static func _deposit(who: String, amt: int) -> void:
	var kst: Dictionary = Kage.st()
	if int(Game.profile.get("ryo", 0)) < amt:
		Hud.dialog(who, L().t("Cebinizde o kadar para yok, Kage-sama."), [])
		return
	amt = mini(amt, deposit_left())
	if amt <= 0:
		return
	var day := int(Aging.clock() / GAME_DAY)
	if int(kst.get("dep_day", -1)) != day:
		kst["dep_day"] = day
		kst["dep_amt"] = 0
	kst["dep_amt"] = int(kst["dep_amt"]) + amt
	Progress.add_ryo(-amt)
	kst["funds"] = int(kst["funds"]) + amt
	Sfx.play("coin")
	Kage.add_log(L().t("Kage kendi cebinden hazineye %d Ryō koydu.") % amt)
	Hud.dialog(who, L().t("%d Ryō hazineye geçti. Hazinede artık %d Ryō var.") % [amt, int(kst["funds"])], [])


static func order(vid: String, pid: String, who: String) -> void:
	var p: Dictionary = P[pid]
	var k = Kage.st()
	if int(k["funds"]) < int(p["cost"]):
		Hud.dialog(who, L().t("Hazinede yeterli para yok, Kage-sama: %s için %d Ryō gerekiyor, hazinede %d var.") % [p["name"], int(p["cost"]), int(k["funds"])], [])
		return
	var sp := find_spot(vid, pid)
	if sp.is_empty():
		Hud.dialog(who, L().t("Köyde %s için uygun boş arsa bulamadık, Kage-sama. (Köye yakınken yeniden deneyin.)") % p["name"], [])
		return
	k["funds"] = int(k["funds"]) - int(p["cost"])
	D(vid)[pid] = {"state": "insaat", "left": int(p["days"]), "x": sp["x"], "n": sp["n"], "yaw": sp["yaw"]}
	var wp := world_pos(vid, pid)
	Game.profile["waypoint"] = [wp.x, wp.y, wp.z, L().t("İnşaat: %s") % p["name"]]
	Game.profile["track"] = "waypoint"
	Kage.add_log(L().t("Yatırım: %s inşaatı başladı (−%d Ryō).") % [p["name"], int(p["cost"])])
	Hud.dialog(who, L().t("Ustalar işe başlıyor. %s %d gün içinde açılır; yeri haritada işaretledim.") % [p["name"], int(p["days"])], [])
	refresh(vid)
	Game.save_game()


## Kage günü dönünce (Kage._process): inşaatlar ilerler
static func day() -> void:
	var vid := Progress.home()
	for k in D(vid):
		var r: Dictionary = D(vid)[k]
		if String(r["state"]) != "insaat":
			continue
		r["left"] = int(r["left"]) - 1
		if int(r["left"]) <= 0:
			r["state"] = "hazir"
			if r.has("up"):   # geliştirme bitti
				r["lv"] = int(r["up"])
				r.erase("up")
				Hud.banner(L().t("GELİŞTİRME TAMAMLANDI"), L().t("%s artık %d. kademede: günlük +%d Ryō.") % [P[k]["name"], int(r["lv"]), inc_of(k, int(r["lv"]))], Color(1, 0.85, 0.4))
				refresh(vid)
				continue
			if r.has("work"):
				Hud.msg(L().t("%s tamamlandı.") % String(spec(vid, k)["name"]), Color(1, 0.85, 0.5), 5.0)
				refresh(vid)
				continue
			if P[k].has("rep"):
				Missions._rep(vid, int(P[k]["rep"]))
			Hud.banner(L().t("YATIRIM TAMAMLANDI"), L().t("%s açıldı: köyün günlük geliri +%d Ryō.") % [P[k]["name"], int(P[k]["inc"])], Color(1, 0.85, 0.4))
			Kage.add_log(L().t("%s açıldı (günlük +%d Ryō).") % [P[k]["name"], int(P[k]["inc"])])
			refresh(vid)


static func world_pos(vid: String, pid: String) -> Vector3:
	var v: Dictionary = Game.village(vid)
	var r: Dictionary = D(vid).get(pid, {})
	if v.is_empty() or r.is_empty():
		return Vector3.ZERO
	var p := Vector3(float(v["x"]) + float(r["x"]), 0.0, -(float(v["y"]) + float(r["n"])))
	p.y = Game.ground_height(p.x, p.z)
	return p


# ------------------------------------------------------------------ yer seçimi
## Arsa: halkada (köy yarıçapının kesri) yola 6-30 m yakın ama ayak izi yolda değil; ayak izinin her noktası boş zemin
## (bina / ağaç / sur / kaya yok — Missions._og_ok), eğim düşük, öbür yatırımlardan 12 m uzak. Önü en yakın yola bakar.
static func find_spot(vid: String, pid: String) -> Dictionary:
	var v: Dictionary = Game.village(vid)
	if v.is_empty() or Game.world == null:
		return {}
	var p: Dictionary = P[pid]
	var space = Game.world.get_world_3d().direct_space_state
	var R := float(v["r"])
	var c0 := Vector2(float(v["x"]), float(v["y"]))
	var hw := float(p["w"]) * 0.5 + 2.0
	var hd := float(p["d"]) * 0.5 + 2.0
	var ring: Array = p["ring"]
	var cands := []
	for ri in 6:
		var fr: float = lerpf(float(ring[0]), float(ring[1]), (ri + 0.5) / 6.0)
		for ai in 36:
			var a := TAU * (ai + 0.5 * (ri % 2)) / 36.0
			cands.append(c0 + Vector2(cos(a), sin(a)) * R * fr)
	cands.shuffle()
	var others := []
	for k in D(vid):
		others.append(Vector2(float(D(vid)[k]["x"]), float(D(vid)[k]["n"])))
	var tested := 0
	for m in cands:
		var wc: Vector3 = Game.from_map(m)
		var rd: float = Game.road_dist(wc.x, wc.z)
		if rd < hd + 1.0 or rd > 30.0 or Game.in_village_wall(wc.x, wc.z):
			continue
		var loc: Vector2 = m - c0
		if others.any(func(o): return o.distance_to(loc) < maxf(hw, hd) + 12.0):
			continue
		# önü en yakın yola: 8 yönde 8 m ötede yol uzaklığı en az olan yön
		var best_a := 0.0
		var best_r := 1e9
		for k in 8:
			var a2 := TAU * k / 8.0
			var q: Vector3 = wc + Vector3(sin(a2), 0, -cos(a2)) * 8.0
			var r2: float = Game.road_dist(q.x, q.z)
			if r2 < best_r:
				best_r = r2
				best_a = a2
		var yaw := rad_to_deg(best_a)
		tested += 1
		if tested > 160:
			break
		if _foot_ok(wc, hw, hd, yaw, space):
			return {"x": loc.x, "n": loc.y, "yaw": yaw}
	return {}


static func find_spot_near(vid: String, center: Vector3, w: float, d: float) -> Dictionary:
	var v: Dictionary = Game.village(vid)
	if v.is_empty() or Game.world == null:
		return {}
	var space = Game.world.get_world_3d().direct_space_state
	var c0 := Vector2(float(v["x"]), float(v["y"]))
	var hw := w * 0.5 + 1.5
	var hd := d * 0.5 + 1.5
	var others := []
	for k in D(vid):
		others.append(Vector2(float(D(vid)[k]["x"]), float(D(vid)[k]["n"])))
	# sık sokaklı köylerde (Suna, Kiri) ilk turda yer çıkmazsa daha geniş halka + yola daha yakın ayak izi
	for pass_i in 2:
		var sp := _near_pass(vid, center, hw, hd, others, c0, space, [8.0, 14.0, 20.0, 28.0, 38.0, 50.0, 65.0] if pass_i == 0 else [80.0, 95.0, 110.0, 130.0], 3.0 if pass_i == 0 else 1.2)
		if not sp.is_empty():
			return sp
	return {}


static func _near_pass(vid: String, center: Vector3, hw: float, hd: float, others: Array, c0: Vector2, space, rings: Array, road_m: float) -> Dictionary:
	for rr in rings:
		for ai in 16:
			var a := TAU * (ai + 0.37) / 16.0
			var wc: Vector3 = center + Vector3(cos(a), 0, sin(a)) * rr
			var loc: Vector2 = Game.to_map(wc) - c0
			if others.any(func(o): return o.distance_to(loc) < maxf(hw, hd) + 8.0):
				continue
			var best_a := 0.0
			var best_r := 1e9
			for k in 8:   # önü mahallenin ortasına (klan halkına) bakar
				var a2 := TAU * k / 8.0
				var q: Vector3 = wc + Vector3(sin(a2), 0, -cos(a2)) * 6.0
				var r2: float = q.distance_to(center)
				if r2 < best_r:
					best_r = r2
					best_a = a2
			var yaw := rad_to_deg(best_a)
			if _foot_ok(wc, hw, hd, yaw, space, road_m):
				return {"x": loc.x, "n": loc.y, "yaw": yaw}
	return {}


static func _foot_ok(wc: Vector3, hw: float, hd: float, yaw: float, space, road_m := 3.0) -> bool:
	var g0: float = Game.ground_height(wc.x, wc.z)
	var nu := maxi(2, ceili(hw * 2.0 / 3.0))
	var nv := maxi(2, ceili(hd * 2.0 / 3.0))
	for i in nu + 1:
		for j in nv + 1:
			var o: Vector2 = Builder.rot((float(i) / nu - 0.5) * hw * 2.0, (float(j) / nv - 0.5) * hd * 2.0, yaw)
			var q := Vector3(wc.x + o.x, 0.0, wc.z - o.y)
			if absf(Game.ground_height(q.x, q.z) - g0) > 1.3:
				return false
			if Game.road_dist(q.x, q.z) < road_m or Game.in_village_wall(q.x, q.z):
				return false
			if not Missions._og_ok(q, space):
				return false
	return true


# ------------------------------------------------------------------ dünyada yapı
static func _village_node(vid: String) -> Node:
	if vid == "konoha":
		if _konoha == null or not is_instance_valid(_konoha):
			_konoha = Game.world.find_child("Konoha", true, false) if Game.world else null
		return _konoha.get_parent() if _konoha != null else null
	var vs = Game.world.find_child("VillageStream", true, false) if Game.world else null
	if vs == null or not vs.built.has(vid) or not bool(vs.built[vid].get("done", false)):
		return null
	return vs.built[vid]["node"]


## Kage._process her kare çağırır (iç işi 1.5 sn'de bir): yüklü köyün yatırımları sahnede mi
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or Game.profile.is_empty() or not Game.profile.has("invest"):
		return
	_t = 1.5
	for vid in Game.profile["invest"]:
		var par := _village_node(String(vid))
		for pid in Game.profile["invest"][vid]:
			var key := "%s|%s" % [vid, pid]
			var r: Dictionary = Game.profile["invest"][vid][pid]
			var cur: Dictionary = built.get(key, {})
			var alive: bool = not cur.is_empty() and is_instance_valid(cur.get("node"))
			if par == null:
				if alive:
					_free(key)
				continue
			if alive and String(cur["state"]) == String(r["state"]):
				continue
			_free(key)
			_spawn(String(vid), String(pid), par)
			return   # karede bir yapı


static func refresh(vid: String) -> void:
	for key in built.keys():
		if String(key).begins_with(vid + "|"):
			_free(key)
	_t = 0.0


static func _free(key: String) -> void:
	var cur: Dictionary = built.get(key, {})
	if is_instance_valid(cur.get("node")):
		cur["node"].queue_free()
	Interact.items = Interact.items.filter(func(it): return String(it.get("invest", "")) != key)
	built.erase(key)


## Geliştirilen yatırım dünyada büyür: 2. kademede yanında depo (kura), 3. kademede öbür yanda ikinci ek yapı + fener direkleri
static func _annex(b: Builder, x: float, n: float, yaw: float, sp: Dictionary, lv: int, rng: RandomNumberGenerator) -> void:
	if lv < 2:
		return
	var w := float(sp["w"])
	var d := float(sp["d"])
	var wall := Color(0.88, 0.85, 0.78)
	var wood := Color(0.36, 0.24, 0.15)
	var tile := Color(0.25, 0.24, 0.27)
	var sides: Array = [1.0] if lv == 2 else [1.0, -1.0]
	for s in sides:
		var o: Vector2 = Builder.rot(s * (w * 0.5 + 3.6), -d * 0.15, yaw)
		var c := Vector3(x + o.x, 0.0, n + o.y)
		b.box(c + Vector3(0, 0.25, 0), Vector3(5.2, 0.5, 5.2), Color(0.42, 0.4, 0.38), yaw)            # taş kaide
		b.box(c + Vector3(0, 2.0, 0), Vector3(4.6, 3.0, 4.6), wall, yaw)                                # kura gövdesi (sıvalı)
		b.box(c + Vector3(0, 0.95, 0), Vector3(4.7, 0.9, 4.7), wood, yaw, false)                       # ahşap etek
		b.roof(c + Vector3(0, 3.5, 0), Vector3(5.6, 1.6, 5.6), tile, yaw)
		var dr: Vector2 = Builder.rot(0.0, 2.32, yaw)
		b.box(c + Vector3(dr.x, 1.4, dr.y), Vector3(1.3, 2.0, 0.08), wood.darkened(0.3), yaw, false)   # kapı
	if lv >= 3:
		for s2 in [-1.0, 1.0]:   # önde iki fener direği
			var lo: Vector2 = Builder.rot(s2 * (w * 0.5 + 0.8), d * 0.5 + 2.4, yaw)
			b.lantern(x + lo.x, n + lo.y, 3.0)


static func _spawn(vid: String, pid: String, par: Node) -> void:
	var v: Dictionary = Game.village(vid)
	var r: Dictionary = D(vid)[pid]
	var key := "%s|%s" % [vid, pid]
	var b := Builder.new(par, float(v["x"]), float(v["y"]), float(v["base"]), "Yatirim_%s_%s" % [vid, pid])
	b.landscape = false
	b.road_guard = false
	b.view_dist = 900.0
	var x := float(r["x"])
	var n := float(r["n"])
	var yaw := float(r["yaw"])
	var wc := world_pos(vid, pid)
	b.yoff = wc.y - float(v["base"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var sp := spec(vid, pid)
	if String(r["state"]) == "insaat":
		_scaffold(b, x, n, yaw, sp, vid, rng)
	elif r.has("work"):
		_work(b, x, n, yaw, vid, String(r["work"]), rng)
		_sign(b, x, n, yaw, pid, vid)
	else:
		match pid:
			"ichiba": _b_ichiba(b, x, n, yaw, vid, rng)
			"ryokan": _b_ryokan(b, x, n, yaw, vid, rng)
			"dojo": _b_dojo(b, x, n, yaw, vid, rng)
			"hatake": _b_hatake(b, x, n, yaw, vid, rng)
			"oashisu": _b_oashisu(b, x, n, yaw, vid, rng)
			"uogashi": _b_uogashi(b, x, n, yaw, vid, rng)
			"kajiba": _b_kajiba(b, x, n, yaw, vid, rng)
			"ishikiriba": _b_ishikiriba(b, x, n, yaw, vid, rng)
		_annex(b, x, n, yaw, sp, lvl(vid, pid), rng)
		_sign(b, x, n, yaw, pid, vid)
	b.finish()
	# etkileşim + harita işareti: yapının önünde
	var f: Vector2 = Builder.rot(0.0, float(sp["d"]) * 0.5 + 1.5, yaw)
	var lbl: String = L().t("[F] %s — inşaat (%d gün kaldı)") % [sp["name"], int(r["left"])] if String(r["state"]) == "insaat" else (L().t("[F] %s") % sp["name"] if r.has("work") else L().t("[F] %s (köy yatırımı)") % sp["name"])
	var ip: Vector3 = b.w(Vector3(x + f.x, 0.0, n + f.y))
	ip.y = Game.ground_height(ip.x, ip.z)
	Interact.add({"pos": ip, "radius": 3.0, "kind": "invest_site", "label": lbl, "invest": key, "pid": pid, "vid": vid})
	built[key] = {"node": b.root, "state": String(r["state"])}


static func site_talk(it: Dictionary) -> void:
	var vid := String(it.get("vid", ""))
	var pid := String(it.get("pid", ""))
	if not D(vid).has(pid):
		return
	var p: Dictionary = spec(vid, pid)
	var r: Dictionary = D(vid)[pid]
	if String(r["state"]) == "insaat":
		Hud.dialog(L().t("Usta"), L().t("%s yükseliyor. %d gün sonra açılır; temel atıldı, kirişler yerinde.") % [p["name"], int(r["left"])], [])
	elif r.has("work"):
		Hud.dialog(String(p["name"]), L().t("%s klanının mahallesi için yapıldı; klan halkı burayı kullanıyor.") % LazyFx.g("ClanPolitics").cn(String(r["clan"])), [])
	else:
		Hud.dialog(String(p["name"]), L().t("%s. Köyün hazinesine her gün %d Ryō giriyor.") % [L().t(String(p["desc"])), int(p["inc"])], [])


# ------------------------------------------------------------------ yapı çizimleri (yerel: önü +n, yaw ile döner)
static func _at(x: float, n: float, yaw: float, lx: float, ln: float, y: float) -> Vector3:
	var o: Vector2 = Builder.rot(lx, ln, yaw)
	return Vector3(x + o.x, y, n + o.y)


static func _sign(b: Builder, x: float, n: float, yaw: float, pid: String, vid: String) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var sp := spec(vid, pid)
	var dd := float(sp["d"]) * 0.5
	var sx := float(sp["w"]) * 0.5 - 0.8
	b.box(_at(x, n, yaw, sx, dd + 0.6, 1.2), Vector3(0.14, 2.4, 0.14), pal[2], yaw)
	b.box(_at(x, n, yaw, sx, dd + 0.6, 2.4), Vector3(1.0, 1.3, 0.08), Color(0.92, 0.88, 0.78), yaw, false)
	b.kanji(_at(x, n, yaw, sx, dd + 0.66, 2.4), String(sp["kanji"]), 0.9, pal[1].darkened(0.3), yaw + 180.0)


static func _scaffold(b: Builder, x: float, n: float, yaw: float, p: Dictionary, vid: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var hw := float(p["w"]) * 0.5
	var hd := float(p["d"]) * 0.5
	var wood := Color(0.62, 0.48, 0.3)
	b.box(_at(x, n, yaw, 0, 0, 0.15), Vector3(hw * 2.0 - 1.0, 0.3, hd * 2.0 - 1.0), pal[0].darkened(0.25), yaw)   # temel
	var nx := maxi(2, int(hw / 2.2))
	var nz := maxi(2, int(hd / 2.2))
	for i in nx + 1:
		for j in [0, nz]:
			var lx := -hw + 0.5 + (hw * 2.0 - 1.0) * i / nx
			var ln: float = -hd + 0.5 + (hd * 2.0 - 1.0) * j / nz
			b.box(_at(x, n, yaw, lx, ln, 3.0), Vector3(0.16, 6.0, 0.16), wood, yaw, false)
	for j in nz + 1:
		for i in [0, nx]:
			var lx2: float = -hw + 0.5 + (hw * 2.0 - 1.0) * i / nx
			var ln2 := -hd + 0.5 + (hd * 2.0 - 1.0) * j / nz
			b.box(_at(x, n, yaw, lx2, ln2, 3.0), Vector3(0.16, 6.0, 0.16), wood, yaw, false)
	for h in [2.0, 4.0]:   # iskele katları (yürünür kalaslar)
		for s in [-1.0, 1.0]:
			b.box(_at(x, n, yaw, 0, s * (hd - 0.5), h), Vector3(hw * 2.0 - 0.6, 0.1, 0.9), wood.darkened(0.1), yaw)
			b.box(_at(x, n, yaw, s * (hw - 0.5), 0, h), Vector3(0.9, 0.1, hd * 2.0 - 0.6), wood.darkened(0.1), yaw)
	# yarım duvarlar (yükselen yapı)
	b.box(_at(x, n, yaw, 0, -hd + 1.4, 1.2), Vector3(hw * 2.0 - 3.0, 2.1, 0.4), pal[0], yaw)
	b.box(_at(x, n, yaw, -hw + 1.4, 0, 0.9), Vector3(0.4, 1.5, hd * 2.0 - 3.0), pal[0], yaw)
	# kereste ve taş yığınları, el arabası
	for k in 4:
		b.box(_at(x, n, yaw, hw + 1.6, -hd + 1.5 + k * 0.32, 0.18 + k * 0.0), Vector3(0.28, 0.28, 3.6), wood.lightened(0.1), yaw + 90.0)
	for k in 6:
		b.box(_at(x, n, yaw, -hw - 1.6 + rng.randf_range(-0.4, 0.4), hd - 1.2 - k * 0.45, 0.25 + (k % 2) * 0.5), Vector3(0.8, 0.5, 0.45), pal[0].darkened(0.15), yaw)
	b.kanji(_at(x, n, yaw, 0, hd + 0.4, 2.6), "工事", 0.9, Color(0.85, 0.3, 0.2), yaw + 180.0)
	b.box(_at(x, n, yaw, 0, hd + 0.35, 2.6), Vector3(2.0, 1.0, 0.06), Color(0.95, 0.92, 0.82), yaw, false)


static func _stall(b: Builder, x: float, n: float, yaw: float, lx: float, ln: float, pal: Array, cloth: Color, rng: RandomNumberGenerator) -> void:
	for sx in [-1.2, 1.2]:
		for sz in [-0.9, 0.9]:
			b.box(_at(x, n, yaw, lx + sx, ln + sz, 1.25), Vector3(0.12, 2.5, 0.12), pal[2], yaw, false)
	b.box(_at(x, n, yaw, lx, ln + 0.5, 0.5), Vector3(2.6, 1.0, 0.8), pal[2].lightened(0.15), yaw)   # tezgâh
	b.box(_at(x, n, yaw, lx, ln, 2.6), Vector3(2.9, 0.08, 2.3), cloth, yaw, false, Vector3(-8, 0, 0))   # tente
	for k in 3:   # mallar
		var gc: Color = [Color(0.85, 0.3, 0.2), Color(0.95, 0.75, 0.3), Color(0.4, 0.65, 0.3), Color(0.9, 0.9, 0.85)][rng.randi() % 4]
		b.box(_at(x, n, yaw, lx - 0.8 + k * 0.8, ln + 0.5, 1.12), Vector3(0.55, 0.22, 0.45), gc, yaw, false)
	b.box(_at(x, n, yaw, lx + 1.6, ln - 0.6, 0.3), Vector3(0.6, 0.6, 0.6), pal[2], yaw)   # sandık


static func _b_ichiba(b: Builder, x: float, n: float, yaw: float, vid: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var cloths := [pal[1], pal[1].lightened(0.25), Color(0.9, 0.86, 0.75)]
	for k in 4:
		_stall(b, x, n, yaw, -5.4 + k * 3.6, 1.2, pal, cloths[k % 3], rng)
	b.box(_at(x, n, yaw, 0, -2.4, 0.02), Vector3(14.0, 0.06, 3.0), pal[0].darkened(0.3), yaw, false)   # taş döşeme
	for k in 3:   # fenerler
		b.box(_at(x, n, yaw, -5.5 + k * 5.5, 3.2, 1.6), Vector3(0.1, 3.2, 0.1), pal[2], yaw, false)
		b.sphere(_at(x, n, yaw, -5.5 + k * 5.5, 3.2, 3.2), Vector3(0.45, 0.6, 0.45), Color(0.95, 0.45, 0.25))


static func _b_ryokan(b: Builder, x: float, n: float, yaw: float, vid: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var hc := _at(x, n, yaw, 0, -0.6, 0)
	b.house(hc.x, hc.z, 12.0, 10.0, 2, yaw + 180.0, STYLE.get(vid, "konoha"), rng)
	for sx in [-2.2, 2.2]:   # girişte fenerler
		b.box(_at(x, n, yaw, sx, 5.6, 1.0), Vector3(0.12, 2.0, 0.12), pal[2], yaw, false)
		b.sphere(_at(x, n, yaw, sx, 5.6, 2.1), Vector3(0.5, 0.7, 0.5), Color(0.95, 0.88, 0.7))
	b.box(_at(x, n, yaw, 0, 5.2, 0.05), Vector3(3.0, 0.1, 2.0), pal[0].darkened(0.3), yaw)


static func _b_dojo(b: Builder, x: float, n: float, yaw: float, vid: String, rng: RandomNumberGenerator) -> void:
	# alçak, geniş çatılı ahşap salon (kanon: Konoha'nın klan dōjō'ları / Hyūga eğitim salonu): taş kaide üstünde ahşap döşeme,
	# kalın direkler, beyaz shōji paneller, köyün renginde büyük kırma çatı; önünde kum avlu ve tahta antrenman kuklaları
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var wood: Color = pal[2]
	var c := -3.0   # salon arkada, avlu önde
	if vid != "konoha":
		# öbür köylerde salon köyün kendi bina üslubunda (Suna kum kubbe, Kiri beton blok, Kumo beyaz kule, Iwa taş): tema korunur
		var hc := _at(x, n, yaw, 0, c, 0)
		b.house(hc.x, hc.z, 13.0, 9.0, 1, yaw + 180.0, STYLE.get(vid, "konoha"), rng)
		_dojo_yard(b, x, n, yaw, pal, wood)
		return
	b.box(_at(x, n, yaw, 0, c, 0.3), Vector3(14.0, 0.6, 9.0), Color(0.55, 0.53, 0.5), yaw)   # taş kaide
	b.box(_at(x, n, yaw, 0, c, 0.65), Vector3(13.4, 0.1, 8.4), wood.lightened(0.2), yaw)   # döşeme
	for i in 6:
		for s2 in [-1.0, 1.0]:
			b.box(_at(x, n, yaw, -6.4 + i * 2.56, c + s2 * 4.0, 2.4), Vector3(0.32, 3.5, 0.32), wood, yaw)
	for s3 in [-1.0, 1.0]:
		b.box(_at(x, n, yaw, s3 * 6.4, c, 2.4), Vector3(0.32, 3.5, 7.6), Color(0.95, 0.93, 0.86), yaw)   # yan shōji duvarlar
	b.box(_at(x, n, yaw, 0, c - 4.0, 2.4), Vector3(12.6, 3.5, 0.2), Color(0.95, 0.93, 0.86), yaw)   # arka duvar
	for i in 5:   # ön: açık sürgü kapılar arası ızgara
		b.box(_at(x, n, yaw, -5.1 + i * 2.56, c + 4.05, 2.4), Vector3(0.08, 3.5, 0.08), wood.darkened(0.2), yaw, false)
	b.box(_at(x, n, yaw, 0, c + 4.05, 4.1), Vector3(13.2, 0.3, 0.3), wood.darkened(0.15), yaw)   # kiriş
	b.roof(_at(x, n, yaw, 0, c, 4.25), Vector3(16.0, 2.6, 11.0), pal[1].darkened(0.35), yaw + 90.0)   # büyük çatı
	b.box(_at(x, n, yaw, 0, c + 4.6, 0.35), Vector3(3.0, 0.35, 1.0), Color(0.55, 0.53, 0.5), yaw)   # basamak
	b.kanji(_at(x, n, yaw, 0, c + 4.25, 3.3), "道場", 0.8, Color(0.15, 0.12, 0.1), yaw + 180.0)
	b.box(_at(x, n, yaw, 0, c + 4.2, 3.3), Vector3(2.0, 0.9, 0.08), Color(0.9, 0.84, 0.7), yaw, false)
	_dojo_yard(b, x, n, yaw, pal, wood)


static func _dojo_yard(b: Builder, x: float, n: float, yaw: float, pal: Array, wood: Color) -> void:
	b.box(_at(x, n, yaw, 0, 4.4, 0.03), Vector3(13.0, 0.06, 6.5), Color(0.82, 0.74, 0.58), yaw, false)   # kum avlu
	for k in 4:   # tahta kuklalar (antrenman direkleri)
		var lx := -4.5 + k * 3.0
		b.cyl(_at(x, n, yaw, lx, 5.6, 0.85), 0.32, 1.7, wood)
		b.box(_at(x, n, yaw, lx, 5.6, 1.25), Vector3(0.9, 0.12, 0.12), wood.darkened(0.1), yaw, false)
	for s4 in [-1.0, 1.0]:
		b.box(_at(x, n, yaw, s4 * 6.6, 4.4, 0.6), Vector3(0.2, 1.2, 6.5), wood, yaw)   # çit


static func _b_hatake(b: Builder, x: float, n: float, yaw: float, vid: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var soil := Color(0.36, 0.25, 0.16)
	for px in [-5.5, 5.5]:
		for pz in [-3.5, 3.5]:
			b.box(_at(x, n, yaw, px, pz, 0.08), Vector3(9.5, 0.16, 6.0), soil, yaw, false)
			var rice: bool = pz > 0.0
			for row in 5:
				b.box(_at(x, n, yaw, px, pz - 2.3 + row * 1.15, 0.32 if rice else 0.38), Vector3(9.0, 0.36 if rice else 0.5, 0.42), Color(0.45, 0.68, 0.28) if rice else Color(0.3, 0.55, 0.22), yaw, false)
	# korkuluk + küçük çiftlik kulübesi
	b.cyl(_at(x, n, yaw, 0, 0, 1.1), 0.14, 2.2, pal[2], false)
	b.box(_at(x, n, yaw, 0, 0, 1.8), Vector3(1.4, 0.1, 0.1), pal[2], yaw, false)
	b.cone(_at(x, n, yaw, 0, 0, 2.4), 0.9, 0.4, Color(0.8, 0.7, 0.45))
	b.house(x + Builder.rot(-8.8, -7.0, yaw).x, n + Builder.rot(-8.8, -7.0, yaw).y, 5.0, 4.0, 1, yaw + 180.0, STYLE.get(vid, "konoha"), rng)


static func _b_oashisu(b: Builder, x: float, n: float, yaw: float, vid: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	b.cyl(_at(x, n, yaw, 0, 0, 0.35), 9.0, 0.7, pal[0].darkened(0.15))   # sarnıç taş halkası
	b.cyl(_at(x, n, yaw, 0, 0, 0.45), 8.0, 0.3, Color(0.25, 0.5, 0.6), false)   # su
	for k in 7:   # hurma ağaçları
		var a := TAU * k / 7.0
		var px := cos(a) * 6.6
		var pz := sin(a) * 6.6
		var h := rng.randf_range(4.5, 6.5)
		b.cyl(_at(x, n, yaw, px, pz, h * 0.5), 0.32, h, Color(0.5, 0.38, 0.24))
		for q in 5:
			var qa := TAU * q / 5.0
			b.box(_at(x, n, yaw, px + cos(qa) * 0.9, pz + sin(qa) * 0.9, h - 0.1), Vector3(2.0, 0.08, 0.5), Color(0.32, 0.55, 0.25), yaw + rad_to_deg(qa), false, Vector3(0, 0, -18))
	b.box(_at(x, n, yaw, 0, -6.2, 1.3), Vector3(1.6, 2.6, 1.6), pal[0], yaw)   # kuyu çıkrığı
	b.box(_at(x, n, yaw, 0, -6.2, 2.8), Vector3(2.2, 0.15, 0.2), pal[2], yaw, false)


static func _b_uogashi(b: Builder, x: float, n: float, yaw: float, vid: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	for i in 6:
		for s in [-1.0, 1.0]:
			b.box(_at(x, n, yaw, -7.5 + i * 3.0, s * 3.4, 1.6), Vector3(0.2, 3.2, 0.2), pal[2], yaw, false)
	b.roof(_at(x, n, yaw, 0, 0, 3.2), Vector3(17.0, 1.4, 8.2), pal[1].darkened(0.2), yaw)
	for i in 4:   # balık tezgâhları
		var lx := -6.0 + i * 4.0
		b.box(_at(x, n, yaw, lx, 0, 0.45), Vector3(3.0, 0.9, 1.6), pal[0], yaw)
		for f in 5:
			b.sphere(_at(x, n, yaw, lx - 1.1 + f * 0.55, rng.randf_range(-0.4, 0.4), 0.98), Vector3(0.5, 0.16, 0.18), Color(0.55, 0.62, 0.68).lerp(Color(0.85, 0.45, 0.35), rng.randf() * 0.4))
	for k in 5:   # fıçılar
		b.cyl(_at(x, n, yaw, -8.0 + k * 0.9, -3.0, 0.5), 0.7, 1.0, pal[2].lightened(0.1))


static func _b_kajiba(b: Builder, x: float, n: float, yaw: float, vid: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var hc := _at(x, n, yaw, 0, -1.5, 0)
	b.house(hc.x, hc.z, 10.0, 8.0, 1, yaw + 180.0, STYLE.get(vid, "konoha"), rng)
	b.cyl(_at(x, n, yaw, 3.4, -3.0, 4.5), 1.4, 9.0, Color(0.38, 0.36, 0.36))   # ocak bacası
	b.box(_at(x, n, yaw, -2.0, 4.0, 0.0), Vector3(3.2, 0.12, 3.2), Color(0.3, 0.28, 0.27), yaw, false)
	b.box(_at(x, n, yaw, -2.0, 4.0, 0.55), Vector3(0.7, 0.9, 0.5), Color(0.25, 0.25, 0.27), yaw)   # örs
	b.box(_at(x, n, yaw, -2.0, 4.0, 1.05), Vector3(1.0, 0.18, 0.4), Color(0.2, 0.2, 0.22), yaw, false)
	b.box(_at(x, n, yaw, 2.2, 4.2, 0.7), Vector3(1.8, 1.4, 1.4), Color(0.4, 0.18, 0.1), yaw)   # kömür ateşi
	b.sphere(_at(x, n, yaw, 2.2, 4.2, 1.45), Vector3(1.2, 0.3, 0.9), Color(1.0, 0.45, 0.15))
	for k in 4:   # silah rafı
		b.box(_at(x, n, yaw, -5.0, 2.8 + k * 0.5, 1.1), Vector3(0.08, 2.0, 0.08), Color(0.7, 0.72, 0.75), yaw, false, Vector3(0, 0, 8))


static func _b_ishikiriba(b: Builder, x: float, n: float, yaw: float, vid: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var rock: Color = pal[0]
	b.crag(_at(x, n, yaw, 0, -5.5, 0.0), 9.0, 7.0, rock.darkened(0.1), 1)   # kesilen kaya
	b.crag(_at(x, n, yaw, -6.0, -4.0, 0.0), 5.0, 4.5, rock.darkened(0.2), 2)
	for k in 9:   # kesme taş blokları (yığın)
		var lx := -5.0 + (k % 3) * 1.7
		var ly := 0.45 + int(k / 3) * 0.9
		b.box(_at(x, n, yaw, lx, 3.0, ly), Vector3(1.5, 0.85, 1.0), rock.lightened(0.08), yaw)
	# tahta vinç
	b.box(_at(x, n, yaw, 4.5, 1.0, 3.5), Vector3(0.3, 7.0, 0.3), pal[2], yaw)
	b.box(_at(x, n, yaw, 4.5, 2.2, 6.8), Vector3(0.24, 0.24, 4.4), pal[2], yaw, false)
	b.box(_at(x, n, yaw, 4.5, 4.2, 5.2), Vector3(0.05, 3.2, 0.05), Color(0.6, 0.55, 0.45), yaw, false)
	b.box(_at(x, n, yaw, 4.5, 4.2, 3.2), Vector3(1.2, 0.8, 0.9), rock, yaw, false)
	b.box(_at(x, n, yaw, 1.0, 5.5, 0.5), Vector3(1.6, 0.6, 2.4), pal[2], yaw)   # el arabası


# ------------------------------------------------------------------ klan mahallesi işleri
static func _work(b: Builder, x: float, n: float, yaw: float, vid: String, sub: String, rng: RandomNumberGenerator) -> void:
	var pal: Array = PAL.get(vid, PAL["konoha"])
	var st: String = STYLE.get(vid, "konoha")
	var wood: Color = pal[2]
	var stone := Color(0.56, 0.54, 0.5)
	var w: Array = WORK[sub]
	match sub:
		"okul", "ev", "dukkan", "yasli", "atolye", "salon", "restoran":
			var hc := _at(x, n, yaw, 0, -0.5, 0)
			b.house(hc.x, hc.z, float(w[1]) - 1.5, float(w[2]) - 2.0, 2 if sub in ["okul", "salon", "yasli"] else 1, yaw + 180.0, st, rng)
			match sub:
				"dukkan", "restoran":
					_stall(b, x, n, yaw, 0.0, float(w[2]) * 0.5 - 0.2, pal, pal[1], rng)
					if sub == "restoran":
						for sx in [-2.6, 2.6]:
							b.sphere(_at(x, n, yaw, sx, float(w[2]) * 0.5 - 0.3, 2.6), Vector3(0.5, 0.7, 0.5), Color(0.95, 0.35, 0.2))
				"okul":
					b.box(_at(x, n, yaw, 0, float(w[2]) * 0.5 + 1.8, 0.03), Vector3(9.0, 0.06, 3.0), Color(0.8, 0.72, 0.56), yaw, false)   # okul bahçesi
					for k in 3:
						b.cyl(_at(x, n, yaw, -3.0 + k * 3.0, float(w[2]) * 0.5 + 2.6, 0.75), 0.28, 1.5, wood)
				"atolye":
					for k in 2:   # kukla iskeletleri (ahşap gövde + kollar)
						var px := -2.0 + k * 4.0
						b.box(_at(x, n, yaw, px, float(w[2]) * 0.5 + 1.0, 1.1), Vector3(0.5, 0.8, 0.3), wood.darkened(0.1), yaw)
						b.sphere(_at(x, n, yaw, px, float(w[2]) * 0.5 + 1.0, 1.75), Vector3(0.36, 0.4, 0.36), wood.lightened(0.1))
						b.box(_at(x, n, yaw, px, float(w[2]) * 0.5 + 1.0, 1.2), Vector3(1.4, 0.1, 0.1), wood, yaw, false)
		"kuyu":
			b.cyl(_at(x, n, yaw, 0, 0, 0.45), 1.8, 0.9, stone)
			b.cyl(_at(x, n, yaw, 0, 0, 0.92), 1.4, 0.04, Color(0.2, 0.35, 0.45), false)
			for sx in [-0.85, 0.85]:
				b.box(_at(x, n, yaw, sx, 0, 1.4), Vector3(0.14, 2.0, 0.14), wood, yaw)
			b.roof(_at(x, n, yaw, 0, 0, 2.4), Vector3(2.4, 0.8, 1.6), pal[1].darkened(0.3), yaw)
			b.cyl(_at(x, n, yaw, 0.3, 0.2, 1.0), 0.4, 0.4, wood.lightened(0.1), false)   # kova
		"kanal":
			b.box(_at(x, n, yaw, -1.4, 0, 0.3), Vector3(0.5, 0.6, float(w[2])), stone, yaw)
			b.box(_at(x, n, yaw, 1.4, 0, 0.3), Vector3(0.5, 0.6, float(w[2])), stone, yaw)
			b.box(_at(x, n, yaw, 0, 0, 0.18), Vector3(2.3, 0.04, float(w[2])), Color(0.25, 0.48, 0.62), yaw, false)
			b.box(_at(x, n, yaw, 0, 2.0, 0.55), Vector3(3.6, 0.15, 1.2), wood, yaw)   # küçük köprü
		"tapinak":
			b.box(_at(x, n, yaw, 0, -1.5, 0.3), Vector3(5.0, 0.6, 4.0), stone, yaw)
			b.box(_at(x, n, yaw, 0, -1.5, 1.8), Vector3(4.0, 2.4, 3.2), Color(0.88, 0.84, 0.74), yaw)
			b.roof(_at(x, n, yaw, 0, -1.5, 3.0), Vector3(5.6, 1.4, 4.6), Color(0.3, 0.3, 0.32), yaw + 90.0)
			for sx in [-1.4, 1.4]:   # torii
				b.cyl(_at(x, n, yaw, sx, 3.6, 1.6), 0.3, 3.2, Color(0.78, 0.18, 0.12))
			b.box(_at(x, n, yaw, 0, 3.6, 3.2), Vector3(4.0, 0.25, 0.35), Color(0.1, 0.1, 0.1), yaw)
			b.box(_at(x, n, yaw, 0, 3.6, 2.7), Vector3(3.2, 0.18, 0.25), Color(0.78, 0.18, 0.12), yaw)
		"kule":
			for sx in [-1.6, 1.6]:
				for sz in [-1.6, 1.6]:
					b.box(_at(x, n, yaw, sx, sz, 4.0), Vector3(0.28, 8.0, 0.28), wood, yaw)
			b.box(_at(x, n, yaw, 0, 0, 6.6), Vector3(4.0, 0.2, 4.0), wood.lightened(0.1), yaw)
			for s2 in [-1.0, 1.0]:
				b.box(_at(x, n, yaw, 0, s2 * 1.95, 7.2), Vector3(4.0, 1.0, 0.1), wood, yaw)
				b.box(_at(x, n, yaw, s2 * 1.95, 0, 7.2), Vector3(0.1, 1.0, 4.0), wood, yaw)
			b.roof(_at(x, n, yaw, 0, 0, 8.0), Vector3(4.8, 1.4, 4.8), pal[1].darkened(0.3), yaw)
			for k in 7:   # merdiven
				b.box(_at(x, n, yaw, 0, -2.0, 0.8 + k * 0.9), Vector3(0.9, 0.08, 0.12), wood, yaw, false)
		"yol":
			for k in 11:
				var lx := rng.randf_range(-0.2, 0.2)
				b.box(_at(x, n, yaw, lx, -10.0 + k * 2.0, 0.04), Vector3(3.4, 0.1, 1.8), stone.lightened(rng.randf_range(-0.05, 0.08)), yaw + rng.randf_range(-4, 4), false)
			for k in 3:
				b.box(_at(x, n, yaw, 2.4, -8.0 + k * 8.0, 0.8), Vector3(0.18, 1.6, 0.18), wood, yaw, false)
				b.sphere(_at(x, n, yaw, 2.4, -8.0 + k * 8.0, 1.7), Vector3(0.4, 0.5, 0.4), Color(0.95, 0.88, 0.7))
		"kovan":
			for k in 6:   # ahşap kovan kutuları, örtü sundurma
				var px := -3.6 + (k % 3) * 3.6
				var pz := -1.6 + int(k / 3) * 3.2
				b.box(_at(x, n, yaw, px, pz, 0.6), Vector3(1.0, 1.2, 0.8), wood.lightened(0.15), yaw)
				b.box(_at(x, n, yaw, px, pz, 1.25), Vector3(1.2, 0.1, 1.0), wood.darkened(0.2), yaw, false)
			for k in 4:
				b.box(_at(x, n, yaw, -4.6 + k * 3.07, 0, 1.6), Vector3(0.16, 3.2, 0.16), wood, yaw, false)
			b.box(_at(x, n, yaw, 0, 0, 3.2), Vector3(10.0, 0.1, 6.0), Color(0.3, 0.32, 0.28), yaw, false, Vector3(-6, 0, 0))
		"duvar":
			for k in 8:
				var h := rng.randf_range(3.2, 4.2)
				b.box(_at(x, n, yaw, -8.75 + k * 2.5, 0, h * 0.5), Vector3(2.5, h, 2.0), pal[0].darkened(rng.randf_range(0.0, 0.12)), yaw)
		"maden":
			b.crag(_at(x, n, yaw, 0, -3.0, 0.0), 9.0, 6.0, pal[0].darkened(0.15), 3)
			for sx in [-1.6, 1.6]:   # giriş direkleri
				b.box(_at(x, n, yaw, sx, 1.2, 1.4), Vector3(0.35, 2.8, 0.35), wood, yaw)
			b.box(_at(x, n, yaw, 0, 1.2, 2.9), Vector3(3.8, 0.35, 0.45), wood, yaw)
			b.box(_at(x, n, yaw, 0, 0.9, 1.3), Vector3(2.8, 2.5, 0.3), Color(0.06, 0.05, 0.05), yaw, false)
			for k in 4:   # ray
				b.box(_at(x, n, yaw, 0, 2.0 + k * 0.9, 0.05), Vector3(1.6, 0.08, 0.16), wood.darkened(0.3), yaw, false)
			b.box(_at(x, n, yaw, 2.6, 3.4, 0.5), Vector3(1.2, 0.8, 1.6), Color(0.35, 0.33, 0.32), yaw)   # vagon
