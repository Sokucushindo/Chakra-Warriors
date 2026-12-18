extends RefCounted
## Temel silahsız kombo — gövde mekaniği anahtarları (BodyMech; tarif _tmp/ed/temel_desc.md, kaynak MMA kombo videosu 30 fps).
## Sıra: sol direkt, sağ direkt, sol kroşe, sağ döner tekme, sol ön tekme, adım atıp sert sağ direkt (geri savurur).
## Alanlar actors/body_mech.gd başında. Ayak y = yerden kalkış (0 basıyor).

## Dövüş duruşu: sol ayak önde, arka topuk kalkık, gövde sağa dönük, sol yumruk göz hizasında önde, sağ yumruk çenede
const STANCE := {
	"hip": Vector3(0.0, -0.04, -0.03), "hy": -30.0, "cy": -38.0, "ln": 7.0, "rl": 0.0, "hdy": -8.0, "hdp": 5.0,
	"lf": Vector3(0.11, 0.0, 0.29), "lfy": -15.0, "lfh": 0.0,
	"rf": Vector3(-0.11, 0.0, -0.48), "rfy": -45.0, "rfh": 22.0,
	"lh": {"c": Vector3(0.06, 0.25, 0.30)},
	"rh": {"c": Vector3(-0.08, 0.21, 0.17)},
}

static var _cache := {}

## Dövüş bekleme duruşu (döngü, 0.62 sn): kaynak videodaki sürekli sekme — dizler ritimle esner, kalça 2-3 cm iner-kalkar,
## iki topuk birlikte hafifçe kalkıp iner (ayak ucunda sekme), ağırlık öne-arkaya kayar, eller nefesle küçük daire çizer
static func idle_keys() -> Array:
	if not use_hand:
		var mi := measured("idle_bounce")
		if not mi.is_empty():
			return mi["keys"]   # ölçülmüş sekme döngüsü (aynı kişi, aynı duruş)
	if _cache.has("idle"):
		return _cache["idle"]
	var a := [
		k(0.0),
		k(0.155, {"hip": Vector3(0.005, -0.068, -0.035), "lfh": 2.0, "rfh": 20.0, "ln": 8.0, "lh": {"c": Vector3(0.06, 0.24, 0.3)}, "rh": {"c": Vector3(-0.08, 0.2, 0.17)}}),
		k(0.31, {"hip": Vector3(0.0, -0.03, -0.02), "lfh": 9.0, "rfh": 30.0, "ln": 6.0, "hy": -28.0, "cy": -35.0, "lh": {"c": Vector3(0.06, 0.26, 0.31)}, "rh": {"c": Vector3(-0.08, 0.22, 0.18)}}),
		k(0.465, {"hip": Vector3(-0.005, -0.066, -0.04), "lfh": 2.0, "rfh": 20.0, "ln": 8.0, "hy": -31.0, "cy": -40.0, "lh": {"c": Vector3(0.07, 0.245, 0.29)}, "rh": {"c": Vector3(-0.08, 0.205, 0.165)}}),
		k(0.62),
	]
	_cache["idle"] = a
	return a


## TARZ SAVAŞ DURUŞU (gövde mekaniği, canlı): tarzın bekleme duruşu = ölçülmüş sekme ritmi (dizler, kalça, topuklar) +
## tarzın kendi gövde / kol / ayak yerleşimi. Kombo bu duruştan başlar, bitince buna döner. Yeni tarz: buraya bir dal ekle.
## Boş dizi: bu tarzın gövde mekaniği duruşu yok (eski poz duruşu kullanılır).
static func stance_keys(id: String) -> Array:
	match id:
		"temel":
			return idle_keys()
		"kapi":
			return _goken_stance()
		"uchiha":
			return _uchiha_stance()
		"yilan":
			return _yilan_stance()
	return load("res://scripts/combat/tai_styles.gd").stance(id)   # taijutsu tarzları (veri dosyasından)


## Gōken duruşu (Rock Lee / Might Guy, Narutopedia ref refs/goken): sağ kol öne uzanmış açık el (rakibi çağırır), sol el belin
## arkasında yumruk, bacaklar geniş ve derin bükük, gövde rakibe daha dönük (sağ omuz öne gelir). Sekme ritmi korunur.
static func _goken_stance() -> Array:
	if _cache.has("st_kapi"):
		return _cache["st_kapi"]
	var base := idle_keys()
	var out := []
	for kk in base:
		var q: Dictionary = kk.duplicate(true)
		var ph := TAU * float(q["t"]) / maxf(0.01, float(base[base.size() - 1]["t"]))
		q["hy"] = float(q.get("hy", -30.0)) + 12.0
		q["cy"] = float(q.get("cy", -38.0)) + 40.0
		q["hdy"] = float(q.get("hdy", 0.0)) - 30.0   # gövde döndükçe baş rakipte kalır
		var hp: Vector3 = q.get("hip", Vector3.ZERO)
		q["hip"] = hp + Vector3(0.0, -0.06, 0.0)
		var lf: Vector3 = q.get("lf", Vector3(0.11, 0, 0.29))
		var rf: Vector3 = q.get("rf", Vector3(-0.11, 0, -0.48))
		q["lf"] = Vector3(lf.x + 0.05, lf.y, lf.z + 0.07)
		q["rf"] = Vector3(rf.x - 0.05, rf.y, rf.z - 0.05)
		q["lh"] = {"r": Vector3(-0.08, -0.78, -0.62), "e": 0.68, "em": Vector3(1.0, -0.15, -0.45)}   # el sırtın DIŞINDA belin arkasında (gövdeye girmez), dirsek yana-geriye çıkık
		q["rh"] = {"r": Vector3(0.18, -0.08 + 0.025 * sin(ph), 1.0), "e": 0.84, "em": Vector3(-0.55, -0.8, 0.1)}
		q.erase("lsp"); q.erase("lse"); q.erase("rsp"); q.erase("rse")
		out.append(q)
	_cache["st_kapi"] = out
	return out


## Uchiha duruşu (Sasuke / Itachi, refs/uchiha_tai): yan duruş (gövde temelden daha yana dönük, sol omuz rakipte), öndeki
## sol el göğüs önünde AÇIK (okuyan / savuşturan el), sağ yumruk kaburga hizasında gerili, baş rakipte; biraz daha alçak.
## Sekme ritmi korunur (ölçülmüş idle_bounce).
static func _uchiha_stance() -> Array:
	if _cache.has("st_uchiha"):
		return _cache["st_uchiha"]
	var base := idle_keys()
	var out := []
	for kk in base:
		var q: Dictionary = kk.duplicate(true)
		var ph := TAU * float(q["t"]) / maxf(0.01, float(base[base.size() - 1]["t"]))
		q["hy"] = float(q.get("hy", -30.0)) - 10.0
		q["cy"] = float(q.get("cy", -38.0)) - 12.0
		q["hdy"] = float(q.get("hdy", 0.0)) + 18.0   # gövde yana döndükçe baş rakipte kalır
		var hp: Vector3 = q.get("hip", Vector3.ZERO)
		q["hip"] = hp + Vector3(0.0, -0.03, 0.0)
		q["lh"] = {"c": Vector3(0.09, 0.14 + 0.01 * sin(ph), 0.38)}   # açık el göğüs önünde, öne uzanmış
		q["rh"] = {"c": Vector3(-0.12, -0.04, 0.12)}   # sağ yumruk kaburgada
		out.append(q)
	_cache["st_uchiha"] = out
	return out


## Yılan duruşu (Orochimaru, refs/yilan_tai): alçak, öne sarkık gövde; sağ el açık ve ileri uzanmış (yılan başı gibi), sol el karın
## önünde; gövde ve baş yavaş S dalgasıyla salınır (kalça -> göğüs -> baş gecikmeli), baş rakipte. Ölçülmüş sekme ritmi korunur.
static func _yilan_stance() -> Array:
	if _cache.has("st_yilan"):
		return _cache["st_yilan"]
	var base := idle_keys()
	var out := []
	for kk in base:
		var q: Dictionary = kk.duplicate(true)
		var ph := TAU * float(q["t"]) / maxf(0.01, float(base[base.size() - 1]["t"]))
		q["hy"] = float(q.get("hy", -30.0)) + 6.0
		q["cy"] = float(q.get("cy", -38.0)) + 14.0 + 7.0 * sin(ph)
		q["rl"] = float(q.get("rl", 0.0)) + 5.0 * sin(ph - 1.0)
		q["ln"] = float(q.get("ln", 7.0)) + 12.0
		q["hdy"] = float(q.get("hdy", 0.0)) - 16.0 - 5.0 * sin(ph)
		q["hdp"] = float(q.get("hdp", 0.0)) - 10.0
		var hp: Vector3 = q.get("hip", Vector3.ZERO)
		q["hip"] = hp + Vector3(0.0, -0.07, 0.0)
		q["rh"] = {"r": Vector3(0.12, -0.18 + 0.04 * sin(ph - 2.0), 1.0), "e": 0.86, "em": Vector3(-0.6, -0.75, 0.1)}
		q["lh"] = {"c": Vector3(0.06, -0.12, 0.2)}
		q.erase("rsp"); q.erase("rse")
		out.append(q)
	_cache["st_yilan"] = out
	return out


## ÖLÇÜLMÜŞ adım (data/anim/<ad>.json): gerçek insan hareketinin kare kare ölçümünden (işaretleyici kaydı / video) çevrilmiş
## gövde mekaniği anahtarları — hareketi yine BodyMech kurar (eklem sınırları, ayak, diz kuralları geçerli). "m": takip yayları
## kapalı (ölçüm zaten gerçek gecikmeyi taşır), "rt": kök kayması (karakterin dünya konumuna eklenir). Üretici: _tmp/vp/tokeys.py
static func measured(nm: String) -> Dictionary:
	if _cache.has("m_" + nm):
		return _cache["m_" + nm]
	var f := FileAccess.open("res://data/anim/%s.json" % nm, FileAccess.READ)
	if f == null:
		return {}
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var v3 := func(a) -> Vector3: return Vector3(float(a[0]), float(a[1]), float(a[2]))
	for kk in d["keys"]:
		for n in ["hip", "lf", "rf", "rt", "bl"]:
			if kk.has(n):
				kk[n] = v3.call(kk[n])
		for n in ["lh", "rh"]:
			if kk.has(n):
				for q in ["r", "el", "c", "em"]:
					if kk[n].has(q):
						kk[n][q] = v3.call(kk[n][q])
	_cache["m_" + nm] = d
	return d


const ANG := ["hy", "cy", "hdy", "lfy", "rfy"]


## DARBE TEPKİSİ (gerçek itilip sendeleme kayıtlarından, LaFAN1): ang = gövdenin savrulduğu yön (model uzayı derece, 0 = rakibe doğru,
## 180 = geriye). Yöne 40 derece içindeki kayıtlar sırayla döner (çeşitlilik); amp < 0.8 hafif darbe: tepki yarı şiddette.
static func hit_react(ang: float, amp: float, n: int) -> Dictionary:
	if not _cache.has("hr_idx"):
		var f := FileAccess.open("res://data/anim/hit_react.json", FileAccess.READ)
		_cache["hr_idx"] = JSON.parse_string(f.get_as_text()) if f != null else []
	var idx: Array = _cache["hr_idx"]
	if idx.is_empty():
		return {}
	var c: Array = []
	var best: Dictionary = idx[0]
	for e in idx:
		var da := absf(wrapf(ang - float(e["ang"]), -180.0, 180.0))
		if da <= 40.0:
			c.append(e)
		if da < absf(wrapf(ang - float(best["ang"]), -180.0, 180.0)):
			best = e
	if c.is_empty():
		c = [best]
	var e: Dictionary = c[n % c.size()]
	var lvl := 0.55 if amp < 0.8 else 1.0
	var ck := "hr_%s_%.2f" % [e["n"], lvl]
	if _cache.has(ck):
		return _cache[ck]
	var d := measured(String(e["n"]))
	if d.is_empty():
		return {}
	var o := d.duplicate()
	o["react"] = true
	if lvl < 1.0:
		var idl := measured("idle_bounce")
		if not idl.is_empty():
			var i0: Dictionary = idl["keys"][0]
			var ks: Array = []
			for kk in d["keys"]:
				var q := lerp_key(i0, kk, lvl)
				q["t"] = kk["t"]
				q["m"] = true
				q["rt"] = (kk["rt"] as Vector3) * lvl
				ks.append(q)
			o["keys"] = ks
	_cache[ck] = o
	return o


## İki anahtar arası doğrusal geçiş (ölçülmüş anahtarlar): sayı, Vector3, el sözlüğü (yön alanları birim kalır).
## Açılar b'ye en yakın tura çekilir (tam turdan sonra geri sarma yok).
static func lerp_key(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var o := b.duplicate(true)
	for n in b:
		if n == "t" or n == "m" or n == "rt" or not a.has(n):
			continue
		var va = a[n]
		var vb = b[n]
		if vb is float or vb is int:
			var x := float(va)
			if n in ANG:
				x += 360.0 * roundf((float(vb) - x) / 360.0)
			o[n] = lerpf(x, float(vb), u)
		elif vb is Vector3:
			o[n] = (va as Vector3).lerp(vb, u)
		elif vb is Dictionary and va is Dictionary:
			for q in vb:
				if not va.has(q):
					continue
				if vb[q] is Vector3:
					var w: Vector3 = (va[q] as Vector3).lerp(vb[q], u)
					o[n][q] = w.normalized() if q == "r" or q == "em" else w
				elif vb[q] is float:
					o[n][q] = lerpf(float(va[q]), float(vb[q]), u)
	return o


## Adımın t anındaki anahtar değeri (doğrusal; geçiş anlık görüntüsü için)
static func key_at(st: Dictionary, t: float) -> Dictionary:
	var ks: Array = st["keys"]
	var i := 0
	while i < ks.size() - 2 and float(ks[i + 1]["t"]) <= t:
		i += 1
	var a: Dictionary = ks[i]
	var b: Dictionary = ks[mini(i + 1, ks.size() - 1)]
	var u := clampf((t - float(a["t"])) / maxf(0.0001, float(b["t"]) - float(a["t"])), 0.0, 1.0)
	return lerp_key(a, b, u)


## Zincirleme: yeni adımın ilk "tb" saniyesi önceki adımın o anki pozundan karışır (sıçrama yok; vuruş zamanı değişmez)
static func chained(prev_pose: Dictionary, st: Dictionary, tb := 0.06) -> Dictionary:
	var o := st.duplicate()
	var ks: Array = []
	for kk in st["keys"]:
		var t := float(kk["t"])
		if t < tb:
			var u := t / tb
			u = u * u * (3.0 - 2.0 * u)
			var q := lerp_key(prev_pose, kk, u)
			q["t"] = t
			ks.append(q)
		else:
			ks.append(kk)
	o["keys"] = ks
	return o


static func k(t: float, o := {}) -> Dictionary:
	var d := STANCE.duplicate()
	d.merge(o, true)
	d["t"] = t
	return d


## KOMBO (2026-12-05 ölçülmüş): tek kişinin (ACCAD dövüş sanatları kaydı, aynalanmış: sol önde) aynı oturumdaki gerçek
## hareketleri — aynı duruştan başlayıp aynı duruşa döner, geçişler kendiliğinden tutar. Sol direkt, sağ direkt, sol kroşe,
## yüksek sağ döner tekme, sol itme tekmesi, dönerek arka tekme. Dosya yoksa elle yazılmış sürüm (steps_hand).
const MEASURED := ["jab", "cross", "hook", "rh8", "push", "sbk"]
static var use_hand := false   # ölçüm: elle yazılmış sürümle karşılaştırma


static func steps() -> Array:
	if not use_hand:
		if _cache.has("ms"):
			return _cache["ms"]
		var ms := []
		for nm in MEASURED:
			var d := measured(nm)
			if d.is_empty():
				ms = []
				break
			ms.append(d)
		if ms.size() == MEASURED.size():
			_cache["ms"] = ms
			return ms
	return steps_hand()


static func steps_hand() -> Array:
	if _cache.has("s"):
		return _cache["s"]
	var jab_dir := Vector3(-0.19, 0.2, 1.0)
	var cross_dir := Vector3(0.15, 0.22, 1.0)
	var st := [
		# 0 sol direkt: omuz biraz daha döner, ön ayak küçük adım (arka ayak sonra sürüklenir), yumruk dümdüz göze, aynı yoldan döner
		{"len": 0.36, "hit": 0.12, "bm": true, "keys": [
			k(0.0),
			k(0.04, {"hip": Vector3(0.0, -0.07, 0.0), "hy": -32.0, "cy": -42.0, "lh": {"c": Vector3(0.05, 0.24, 0.33)}, "lf": Vector3(0.11, 0.025, 0.33)}),
			k(0.08, {"hip": Vector3(0.0, -0.065, 0.04), "hy": -36.0, "cy": -50.0, "ln": 9.0, "lh": {"r": jab_dir, "e": 0.75}, "lf": Vector3(0.11, 0.03, 0.38)}),
			k(0.12, {"hip": Vector3(0.0, -0.07, 0.06), "hy": -38.0, "cy": -55.0, "ln": 11.0, "hdy": -10.0, "lh": {"r": jab_dir, "e": 0.99}, "lf": Vector3(0.11, 0.0, 0.40), "rfh": 28.0}),
			k(0.16, {"hip": Vector3(0.0, -0.07, 0.06), "hy": -38.0, "cy": -54.0, "ln": 11.0, "hdy": -10.0, "lh": {"r": jab_dir, "e": 0.96}, "lf": Vector3(0.11, 0.0, 0.40), "rfh": 28.0}),
			k(0.24, {"hip": Vector3(0.0, -0.065, 0.04), "hy": -34.0, "cy": -45.0, "ln": 9.0, "lh": {"c": Vector3(0.06, 0.25, 0.36)}, "lf": Vector3(0.11, 0.0, 0.35), "rf": Vector3(-0.11, 0.02, -0.46)}),
			k(0.36),
		]},
		# 1 sağ direkt: kalça önce döner, göğüs bir kare sonra, yumruk en son; arka topuk kalkıp dışa döner, ağırlık ön bacağa,
		# sağ omuz çeneyi örter; aynı yoldan döner (video 2.35-2.78)
		{"len": 0.46, "hit": 0.17, "bm": true, "keys": [
			k(0.0),
			k(0.035, {"hy": -18.0, "cy": -34.0, "hip": Vector3(0.0, -0.065, 0.0), "rfh": 35.0, "rfy": -30.0}),
			k(0.07, {"hy": 5.0, "cy": -12.0, "ln": 9.0, "hip": Vector3(0.0, -0.07, 0.03), "rh": {"c": Vector3(-0.06, 0.20, 0.30)}, "rfh": 45.0, "rfy": -15.0}),
			k(0.105, {"hy": 25.0, "cy": 22.0, "ln": 13.0, "hip": Vector3(0.0, -0.07, 0.06), "rh": {"r": cross_dir, "e": 0.7}, "lh": {"c": Vector3(0.07, 0.22, 0.22)}, "rfh": 55.0, "rfy": 0.0}),
			k(0.14, {"hy": 38.0, "cy": 52.0, "ln": 22.0, "hip": Vector3(0.0, -0.055, 0.09), "rh": {"r": cross_dir, "e": 0.92}, "lh": {"c": Vector3(0.07, 0.22, 0.2)}, "rfh": 58.0, "rfy": 5.0, "hdy": 6.0}),
			k(0.17, {"hy": 42.0, "cy": 62.0, "ln": 27.0, "hip": Vector3(0.01, -0.055, 0.1), "rh": {"r": cross_dir, "e": 0.99}, "lh": {"c": Vector3(0.07, 0.22, 0.2)}, "rfh": 60.0, "rfy": 5.0, "hdy": 10.0}),
			k(0.21, {"hy": 40.0, "cy": 60.0, "ln": 26.0, "hip": Vector3(0.01, -0.055, 0.1), "rh": {"r": cross_dir, "e": 0.96}, "lh": {"c": Vector3(0.07, 0.22, 0.2)}, "rfh": 60.0, "rfy": 5.0, "hdy": 10.0}),
			k(0.27, {"hy": 28.0, "cy": 38.0, "ln": 17.0, "hip": Vector3(0.0, -0.07, 0.07), "rh": {"r": cross_dir, "e": 0.7}, "lh": {"c": Vector3(0.07, 0.22, 0.22)}, "rfh": 52.0, "rfy": 0.0}),
			k(0.34, {"hy": 0.0, "cy": -5.0, "ln": 10.0, "hip": Vector3(0.0, -0.065, 0.03), "rh": {"c": Vector3(-0.07, 0.21, 0.22)}, "rfh": 35.0, "rfy": -30.0}),
			k(0.46),
		]},
		# 2 sol kroşe: ağırlık ön bacağa yüklenir, dirsek omuz hizasına kalkar (kol L, önkol yere paralel), yumruğu gövde
		# döndürür (kol gövdeye kilitli), ön ayak topuğu dışa pivot yapar; sağ yumruk çenede
		{"len": 0.4, "hit": 0.14, "bm": true, "keys": [
			k(0.0),
			k(0.05, {"hy": -22.0, "cy": -26.0, "ln": 8.0, "hip": Vector3(0.03, -0.065, 0.02), "lh": {"c": Vector3(0.14, 0.2, 0.27), "el": Vector3(1.0, -0.3, -0.3)}, "rh": {"c": Vector3(-0.06, 0.21, 0.16)}}),
			k(0.1, {"hy": -45.0, "cy": -60.0, "ln": 9.0, "rl": 4.0, "hip": Vector3(0.04, -0.07, 0.03), "lh": {"c": Vector3(0.2, 0.14, 0.34), "el": Vector3(1.0, 0.35, -0.2)}, "rh": {"c": Vector3(-0.06, 0.21, 0.16)}, "lfy": -45.0, "lfh": 18.0}),
			k(0.14, {"hy": -60.0, "cy": -88.0, "ln": 10.0, "rl": 7.0, "hip": Vector3(0.03, -0.07, 0.03), "hdy": -30.0, "lh": {"c": Vector3(0.02, 0.13, 0.4), "el": Vector3(1.0, 0.4, -0.1)}, "rh": {"c": Vector3(-0.06, 0.21, 0.16)}, "lfy": -62.0, "lfh": 28.0, "rfy": -60.0}),
			k(0.19, {"hy": -62.0, "cy": -90.0, "ln": 10.0, "rl": 7.0, "hip": Vector3(0.03, -0.07, 0.03), "hdy": -30.0, "lh": {"c": Vector3(-0.01, 0.13, 0.39), "el": Vector3(1.0, 0.4, -0.1)}, "rh": {"c": Vector3(-0.06, 0.21, 0.16)}, "lfy": -62.0, "lfh": 28.0, "rfy": -60.0}),
			k(0.27, {"hy": -42.0, "cy": -55.0, "ln": 8.0, "rl": 3.0, "hip": Vector3(0.02, -0.06, 0.0), "lh": {"c": Vector3(0.09, 0.22, 0.31)}, "lfy": -35.0, "lfh": 10.0}),
			k(0.4),
		]},
		# 3 sağ döner tekme (mawashi geri) — GERÇEK İNSAN ÖLÇÜMÜNDEN (karate kaydı, eklem açıları _tmp/mocap/m_mawashi_R.txt):
		# leğen tekmeye ~80° döner, kendi yanına ~50° yatar (tekme kalçası kalkar) ve 20° geri yatar; göğüs leğenden ~20° geride;
		# diz 0.37 sn'de 125°'ye toplanır, bacak 0.1 sn'de açılır (diz 16°), vuruşta BASAN BACAK DÜMDÜZ; diz tekrar toplanıp iner
		{"len": 0.85, "hit": 0.35, "bm": true, "keys": [
			k(0.0, {"pp": 1.0, "pr": 0.0}),
			k(0.08, {"hy": -26.0, "cy": -34.0, "pp": 0.0, "pr": -3.0, "hip": Vector3(0.03, -0.04, 0.0), "rf": Vector3(-0.12, 0.05, -0.38), "rfh": 45.0}),
			k(0.17, {"hy": -8.0, "cy": -20.0, "pp": -3.0, "pr": -8.0, "hip": Vector3(0.05, -0.02, 0.03), "rf": Vector3(-0.1, 0.4, 0.12), "rkr": 0.0, "lfy": -6.0, "rh": {"c": Vector3(-0.16, 0.08, 0.16)}}),
			k(0.25, {"hy": 12.0, "cy": -4.0, "pp": -7.0, "pr": -18.0, "ln": -3.0, "rl": -6.0, "hip": Vector3(0.06, 0.02, 0.05), "rf": Vector3(-0.14, 0.66, 0.3), "rkr": -15.0, "lfy": 4.0, "rh": {"r": Vector3(-0.3, -0.75, -0.6), "e": 0.95}, "lh": {"c": Vector3(0.05, 0.24, 0.24)}}),
			k(0.3, {"hy": 18.0, "cy": 2.0, "pp": -10.0, "pr": -34.0, "ln": -6.0, "rl": -12.0, "hip": Vector3(0.06, 0.04, 0.06), "rf": Vector3(-0.12, 0.92, 0.6), "rkr": -25.0, "lfy": 14.0, "rh": {"r": Vector3(-0.3, -0.75, -0.6), "e": 0.95}, "lh": {"c": Vector3(0.05, 0.24, 0.24)}}),
			k(0.35, {"hy": 26.0, "cy": 8.0, "pp": -12.0, "pr": -45.0, "ln": -8.0, "rl": -18.0, "hip": Vector3(0.06, 0.05, 0.06), "rf": Vector3(-0.12, 1.1, 0.98), "rkr": -20.0, "lfy": 20.0, "rh": {"r": Vector3(-0.3, -0.75, -0.6), "e": 0.95}, "lh": {"c": Vector3(0.05, 0.24, 0.24)}, "hdy": 0.0}),
			k(0.4, {"hy": 28.0, "cy": 10.0, "pp": -13.0, "pr": -46.0, "ln": -8.0, "rl": -18.0, "hip": Vector3(0.06, 0.05, 0.06), "rf": Vector3(-0.13, 1.06, 0.92), "rkr": -20.0, "lfy": 20.0, "rh": {"r": Vector3(-0.3, -0.75, -0.6), "e": 0.95}, "lh": {"c": Vector3(0.05, 0.24, 0.24)}, "hdy": 0.0}),
			k(0.47, {"hy": 26.0, "cy": 10.0, "pp": -12.0, "pr": -36.0, "ln": -7.0, "rl": -14.0, "hip": Vector3(0.06, 0.03, 0.05), "rf": Vector3(-0.12, 0.84, 0.46), "rkr": -20.0, "lfy": 18.0, "rh": {"r": Vector3(-0.3, -0.75, -0.6), "e": 0.95}, "lh": {"c": Vector3(0.05, 0.24, 0.24)}}),
			k(0.55, {"hy": 26.0, "cy": 10.0, "pp": -9.0, "pr": -24.0, "ln": -5.0, "rl": -9.0, "hip": Vector3(0.06, 0.0, 0.04), "rf": Vector3(-0.12, 0.6, 0.24), "rkr": -10.0, "lfy": 12.0, "rh": {"c": Vector3(-0.14, 0.08, 0.15)}}),
			k(0.66, {"hy": 4.0, "cy": -12.0, "pp": -4.0, "pr": -10.0, "hip": Vector3(0.04, -0.03, 0.02), "rf": Vector3(-0.12, 0.3, -0.1), "rkr": 0.0, "lfy": 0.0, "rh": {"c": Vector3(-0.1, 0.15, 0.17)}}),
			k(0.76, {"hy": -22.0, "cy": -32.0, "pp": 0.0, "pr": -2.0, "hip": Vector3(0.02, -0.04, -0.01), "rf": Vector3(-0.12, 0.05, -0.4), "rfh": 30.0, "lfy": -12.0}),
			k(0.85, {"pp": 1.0, "pr": 0.0}),
		]},
		# 4 sol ön itme tekmesi (teep): ağırlık önce arkaya, ön diz göğse toplanır, kalça öne iterek taban dümdüz karna uzanır,
		# gövde geriye yaslanır; diz geri toplanıp ayak yerine basar
		{"len": 0.56, "hit": 0.22, "bm": true, "keys": [
			k(0.0),
			k(0.07, {"hy": -26.0, "cy": -32.0, "ln": 2.0, "hip": Vector3(-0.02, -0.06, -0.05), "rf": Vector3(-0.1, 0.04, -0.36), "rfh": 12.0}),
			k(0.15, {"hy": -18.0, "cy": -26.0, "ln": -6.0, "hip": Vector3(-0.03, -0.04, -0.06), "lf": Vector3(0.09, 0.5, 0.3), "lfh": -10.0, "rf": Vector3(-0.08, 0.0, -0.24), "rfh": 8.0, "rfy": -40.0}),
			k(0.22, {"hy": -12.0, "cy": -22.0, "ln": -24.0, "hip": Vector3(-0.03, -0.03, 0.08), "lf": Vector3(0.06, 0.82, 0.86), "lfh": -40.0, "rf": Vector3(-0.08, 0.0, -0.24), "rfh": 15.0, "rfy": -40.0, "lh": {"c": Vector3(0.1, 0.22, 0.22)}, "rh": {"c": Vector3(-0.08, 0.2, 0.18)}}),
			k(0.28, {"hy": -12.0, "cy": -22.0, "ln": -22.0, "hip": Vector3(-0.03, -0.03, 0.08), "lf": Vector3(0.06, 0.8, 0.84), "lfh": -40.0, "rf": Vector3(-0.08, 0.0, -0.24), "rfh": 15.0, "rfy": -40.0, "lh": {"c": Vector3(0.1, 0.22, 0.22)}, "rh": {"c": Vector3(-0.08, 0.2, 0.18)}}),
			k(0.37, {"hy": -20.0, "cy": -28.0, "ln": -6.0, "hip": Vector3(-0.02, -0.04, 0.0), "lf": Vector3(0.09, 0.45, 0.34), "lfh": -10.0, "rf": Vector3(-0.08, 0.0, -0.24), "rfh": 10.0}),
			k(0.46, {"hy": -28.0, "cy": -35.0, "ln": 5.0, "hip": Vector3(0.0, -0.065, 0.0), "lf": Vector3(0.11, 0.0, 0.33), "rf": Vector3(-0.1, 0.04, -0.38), "rfh": 20.0}),
			k(0.56),
		]},
		# 5 BİTİRİŞ: dönerek arka tekme — KAYNAK: taekwondo tahta kırma (mnC0Tt4G90Y 6.9-9.5 sn) + torba (_eNe1xjvNpA 6.5-11.5), _tmp/anim_src/sbk/
		# Ortak tasarım: BAŞ ÖNDEN döner ve omuz üstünden rakibi yakalar; sırt tamamen döner (omuz kalçadan önde), gövde rakipten uzağa eğilir;
		# diz basan dizin yanında sıkı toplanır, topuk dümdüz rakibe; dönüş AYNI YÖNDE tamamlanır (geri sarma yok), ayak yerine basar.
		# Dönüş SOL AYAĞIN ÜSTÜNDE: kalça ve tekme yolu sol ayak merkezli geometriyle hesaplandı (kalça = sol ayak + dönmüş duruş ofseti), bacaklar çaprazlanmaz.
		{"len": 0.9, "hit": 0.31, "bm": true, "keys": [
			k(0.0),
			k(0.07, {"hy": -18.0, "cy": -22.0, "hdy": -6.0, "hip": Vector3(-0.064, -0.085, -0.000), "rf": Vector3(-0.265, 0.000, -0.417), "lfy": -14.0, "ln": 9.0, "lfh": 14.0, "rfh": 30.0, "rfy": -45.0, "pp": 2.0, "pr": 0.0}),
			k(0.15, {"hy": -95.0, "cy": -120.0, "hdy": -62.0, "hip": Vector3(0.256, -0.075, 0.149), "rf": Vector3(0.382, 0.200, 0.054), "lfy": -80.0, "ln": 4.0, "lfh": 22.0, "pp": 6.0, "pr": -4.0, "rkr": 0.0, "lh": {"c": Vector3(0.1, 0.2, 0.2)}, "rh": {"c": Vector3(-0.1, 0.18, 0.13)}}),
			k(0.22, {"hy": -170.0, "cy": -205.0, "hdy": -285.0, "hip": Vector3(0.197, -0.100, 0.342), "rf": Vector3(0.275, 0.440, 0.190), "lfy": -155.0, "ln": -14.0, "hdp": -4.0, "lfh": 12.0, "pp": 18.0, "pr": -8.0, "rkr": 0.0, "lh": {"c": Vector3(0.1, 0.2, 0.2)}, "rh": {"c": Vector3(-0.1, 0.18, 0.13)}}),
			k(0.29, {"hy": -190.0, "cy": -218.0, "hdy": -303.0, "hip": Vector3(0.163, 0.000, 0.356), "rf": Vector3(0.252, 0.960, 1.191), "lfy": -175.0, "ln": -46.0, "hdp": -22.0, "lfh": 0.0, "pp": 46.0, "pr": -12.0, "rkr": 0.0, "lh": {"c": Vector3(0.1, 0.2, 0.2)}, "rh": {"c": Vector3(-0.1, 0.18, 0.13)}}),
			k(0.33, {"hy": -193.0, "cy": -220.0, "hdy": -305.0, "hip": Vector3(0.160, 0.010, 0.358), "rf": Vector3(0.247, 1.000, 1.259), "lfy": -178.0, "ln": -52.0, "hdp": -26.0, "lfh": 0.0, "pp": 52.0, "pr": -13.0, "rkr": 0.0, "lh": {"c": Vector3(0.1, 0.2, 0.2)}, "rh": {"c": Vector3(-0.1, 0.18, 0.13)}}),
			k(0.40, {"hy": -195.0, "cy": -222.0, "hdy": -307.0, "hip": Vector3(0.157, 0.000, 0.360), "rf": Vector3(0.244, 0.980, 1.233), "lfy": -180.0, "ln": -50.0, "hdp": -24.0, "lfh": 0.0, "pp": 50.0, "pr": -12.0, "rkr": 0.0, "lh": {"c": Vector3(0.1, 0.2, 0.2)}, "rh": {"c": Vector3(-0.1, 0.18, 0.13)}}),
			k(0.48, {"hy": -210.0, "cy": -228.0, "hdy": -300.0, "hip": Vector3(0.143, -0.050, 0.386), "rf": Vector3(0.345, 0.360, 0.215), "lfy": -195.0, "ln": -14.0, "hdp": -4.0, "lfh": 10.0, "pp": 18.0, "pr": -8.0, "rkr": 0.0, "lh": {"c": Vector3(0.1, 0.2, 0.2)}, "rh": {"c": Vector3(-0.1, 0.18, 0.13)}}),
			k(0.58, {"hy": -280.0, "cy": -300.0, "hdy": -350.0, "hip": Vector3(-0.008, -0.070, 0.386), "rf": Vector3(-0.279, 0.220, 0.572), "lfy": -265.0, "ln": 2.0, "lfh": 20.0, "pp": 6.0, "pr": -4.0, "rkr": 0.0, "lh": {"c": Vector3(0.1, 0.2, 0.2)}, "rh": {"c": Vector3(-0.1, 0.18, 0.13)}}),
			k(0.68, {"hy": -345.0, "cy": -362.0, "hdy": -368.0, "hip": Vector3(-0.133, -0.080, 0.171), "rf": Vector3(-0.534, 0.060, -0.068), "lfy": -330.0, "ln": 7.0, "lfh": 14.0, "pp": 2.0, "pr": 0.0, "rkr": 0.0}),
			k(0.78, {"hy": -385.0, "cy": -394.0, "hdy": -368.0, "hip": Vector3(-0.027, -0.075, -0.019), "rf": Vector3(-0.176, 0.000, -0.458), "lfy": -374.0, "ln": 8.0, "lfh": 4.0, "rfh": 26.0, "rfy": -405.0, "pp": 1.0, "pr": 0.0}),
			k(0.90, {"hy": -390.0, "cy": -398.0, "hdy": -368.0, "lfy": -375.0, "rfy": -405.0, "pp": 0.0, "pr": 0.0}),
		]},
	]
	_cache["s"] = st
	return st
