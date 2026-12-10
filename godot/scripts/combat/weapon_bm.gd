extends RefCounted
## SİLAHLI GÖVDE MEKANİĞİ (2026-12-06, kullanıcı: "tüm silahları yeni animasyon tarzına geçir, her duruşa ayrı kombo, duruşta eller
## düzgün, her silaha düz vuruştaki gibi savaş pozu"). Gōken yöntemiyle aynı sistem (BodyMech): uzuv açısı değil gövde zinciri —
## kalça önden döner, göğüs yaylı izler, ön ayak vuruş anında basar, arka topuk kalkıp döner (ölçülmüş sağ direktin sayıları:
## kalça 56°, göğüs 72° sürüş, kalça 8-20 cm öne), basan ayak kaymaz ("fl" ayak kilidi), bilek ağız yönüne uyar ("bl").
## Kombo içinde efekt / jutsu yok, kombo yerde akar.
## · aile(wid): oyunun silah tarzından (Gear.weapon.style) + kılıç / kısa bıçak listeleri (WeaponStance)
## · combo(aile, duruş): Hafif / Orta / Ağır — her biri kendi 6 tekniği (kenjutsu / bōjutsu adlarıyla)
## · convert(eski adımlar): silahın kendi kanon kombosu (Orta) aynı koreografiyle gövde mekaniğine çevrilir
## · stance(aile, duruş): savaş duruşu = ölçülmüş sekme ritmi + ailenin silah tutuşu (bekleme / savaş hâli)
## Model uzayı: +Z ön (rakip), +X karakterin solu, +Y yukarı. El "r": sağ / sol omuzdan yön, "e": uzanma (0..1).

const TemelBM = preload("res://scripts/combat/temel_bm.gd")

const FAMS := ["ken", "tan", "cift", "kol", "zincir", "yelpaze", "agir", "dev", "asa", "sopa"]
const NAMES := {"ken": "Kenjutsu", "tan": "Tantōjutsu", "cift": "Sōtōjutsu", "kol": "Kote", "zincir": "Kusarijutsu", "yelpaze": "Tessenjutsu",
	"agir": "Ōbuki", "dev": "Daitō", "asa": "Bōjutsu", "sopa": "Tanbō"}
## silah ağırlığı (kol / ağız yayı) aile + duruş
const MASS := {"ken": 0.3, "tan": 0.12, "cift": 0.12, "kol": 0.2, "zincir": 0.35, "yelpaze": 0.45, "agir": 0.85, "dev": 0.75, "asa": 0.45, "sopa": 0.3}
## iki elle tutan aileler (sol el sapta; WeaponRig iki el IK): "ken" yalnız Ağır duruşta (ryōte)
const TWO := {"agir": true, "asa": true}
const TWO_OFF := {"agir": 0.4, "asa": 0.34, "ken": -0.12}
const ONE_HAND_STAFF := ["amagasa", "chakra_oltasi", "nuibari", "yagura_sopa"]

static var _c := {}

## SİLAHA ÖZEL SAVAŞ DURUŞU (kaynaktan; ailenin ortak duruşunun yerine): rh / lh / bl ailedeki gibi, one = tek elle (sol el sapı bırakır).
## uc_tirpan: Hidan (refs/uc_tirpan: Hidan.png, NSUNRHidan.png, Hidan_-_Akatsuki.png) tırpanı TEK ELLE sapın alt ucundan tutar, sap sağ
## omzuna yaslı, üç bıçak başının arkasında yukarıda; sol el boşta aşağıda (2026-12-06 kullanıcı maxo.png: "öyle mi tutulur o?")
const OWN := {
	# dev shuriken (Fūma / Kyodai): göğüs önünde tutunca yüzü ve gövdeyi örtüyordu (kontrol sayfası) -> kol aşağıda, shuriken sağ kalçanın
	# yanında, ağırlığı aşağı-geride sarkar; sol el önde boşta
	"kyodai_shuriken": {"rh": {"c": Vector3(-0.2, 0.0, 0.08)}, "lh": {"c": Vector3(0.14, 0.0, 0.36)}, "bl": Vector3(-0.3, 0.25, -0.92)},   # gövdeden büyük: sağ omuzdan sırta yaslı taşınır
	"fuma_shuriken": {"rh": {"c": Vector3(-0.29, -0.36, 0.06)}, "lh": {"c": Vector3(0.14, 0.0, 0.36)}, "bl": Vector3(-0.35, -0.4, -0.85)},
	"uc_tirpan": {"rh": {"r": Vector3(-0.42, -0.78, 0.46), "e": 0.62}, "lh": {"r": Vector3(0.32, -0.94, 0.1), "e": 0.92}, "bl": Vector3(-0.42, 0.45, -0.79), "one": true},
}


static func own_of(wid: String) -> String:
	var b: String = LazyFx.g("Gear").base_id(wid)
	return b if OWN.has(b) else ""


## "wb:aile_duruş|silah" kimliğinden tek elle mi
static func one_hand(sid: String) -> bool:
	var p := sid.split("|")
	return p.size() > 1 and bool(OWN.get(p[1], {}).get("one", false))


static func family(wid: String) -> String:
	if _c.has("f_" + wid):
		return _c["f_" + wid]
	var fm := _family(wid)
	_c["f_" + wid] = fm
	return fm


static func _family(wid: String) -> String:
	var WeaponStance = load("res://scripts/combat/weapon_stance.gd")
	var Gear = LazyFx.g("Gear")
	var base: String = Gear.base_id(wid)
	var K = load("res://scripts/combat/keyed_combos.gd")
	if base in K.RANGED or wid in K.RANGED:
		return ""
	if base in WeaponStance.KEN or wid in WeaponStance.KEN:
		return "ken"
	if base in WeaponStance.TAN or wid in WeaponStance.TAN:
		return "tan"
	var w: Dictionary = Gear.ITEMS.get(base, Gear.ITEMS.get(wid, {})).get("weapon", {})
	match String(w.get("style", "")):
		"sword":
			return "ken"
		"blade":
			return "tan"
		"dual":
			return "cift"
		"claw", "sickle":
			return "kol" if String(w.get("style", "")) == "claw" else "cift"
		"chain":
			return "zincir"
		"fan":
			return "yelpaze"
		"heavy":
			return "agir" if K.TWO_OFF.has(base) else "dev"
		"staff":
			return "sopa" if base in ONE_HAND_STAFF else "asa"
	return ""


## Yalnız SAVAŞ DURUŞU için aile: menzilli silahların kombosu yok (KeyedCombos çevirir) ama beklerken dik dikilmesinler
## (2026-12-06 kontrol sayfası: senbon / kolluk atar / flüt / sapan savaş hâlinde düz ayakta duruyordu) -> "menzil" duruşu.
## Yay / arbalet / tüfek kendi nişan pozunda kalır (STANCE_ID).
const RANGED_STANCE := ["senbon", "bilek_senbon", "enmaku_kote", "shinobigote", "fuma_shuriken", "kyodai_shuriken", "fuma_makimono", "mateki", "fukiya", "sapan", "katoringu"]
static func stance_family(wid: String) -> String:
	var fm := family(wid)
	if fm == "" and LazyFx.g("Gear").base_id(wid) in RANGED_STANCE:
		return "menzil"
	return fm


## Kombo kimliği: "wb_<aile>_<duruş>" (KeyedCombos bu öneki bu dosyaya yönlendirir)
static func cid(fam: String, st: String) -> String:
	return "wb_%s_%s" % [fam, st]


static func parse(id: String) -> Array:
	var w := ""
	var core := id
	var ti := id.find("~")
	if ti >= 0:   # "wb_<aile>_<duruş>~<silah>": silaha özel Hafif / Ağır dizisi (2026-12-10)
		w = id.substr(ti + 1)
		core = id.substr(0, ti)
	var p := core.substr(3).split("_")
	return [p[0], p[1] if p.size() > 1 else "orta", w]


# ===================================================================== duruşlar (temel = savaş duruşu anahtarı)
## Ailenin duruş tabanı: ayaklar (sol önde), kalça / göğüs dönüşü, sağ elin yeri + ağız yönü, sol el. Ağır duruş daha derin / geniş,
## Hafif daha dik / topuk kalkık. Bütün hareketler bu duruştan başlar ve buna döner (savaş duruşu da bu).
static func base(fam: String, st: String, wid := "") -> Dictionary:
	var k := "b_%s_%s_%s" % [fam, st, wid]
	if _c.has(k):
		return _c[k]
	var d: Dictionary = TemelBM.STANCE.duplicate(true)
	d.erase("lh")
	d.erase("rh")
	var deep: float = {"hafif": 0.0, "orta": 0.03, "agir": 0.08}.get(st, 0.03)
	d["hip"] = Vector3(0.0, -0.05 - deep, -0.03)
	d["lf"] = Vector3(0.12, 0.0, 0.3 + deep * 0.8)
	d["rf"] = Vector3(-0.13 - deep * 0.4, 0.0, -0.46 - deep)
	d["rfh"] = 26.0 if st == "hafif" else (18.0 if st == "orta" else 8.0)
	d["hy"] = -32.0
	d["cy"] = -36.0
	d["hdy"] = -4.0
	d["ln"] = 6.0 + deep * 40.0
	# 2026-12-06 baştan (kullanıcı: "duruşlar yarak gibi", eller el sallar gibi yüzde): eller GÖĞÜS çerçevesinde ("c", UpperChest'ten
	# yetişkin m; omuz eklemi (±0.15, +0.105, 0), kol 0.53). Kural: silahlı el omuzdan 0.38-0.48 m (dirsek hafif bükük, aşağıda),
	# serbest el göğüs-karın önünde 0.3-0.4 m (yüz hizasına kalkmaz), iki elli silahta sap gövde ORTASINDA (sol kol göğsü
	# çaprazlamaz), gövde iki elde daha kare (kalça -16 / göğüs -18), tek elde yan (-30 / -34). bl: ağız / uç yönü (model uzayı).
	var rh := {}
	var lh := {}
	var bl := Vector3(0.0, 0.42, 0.91)
	var lay := "ken" if fam == "sopa" else fam   # tek elli sopa / şemsiye: tek el kılıç tutuşu (ters tutuş yok)
	if fam == "sopa":
		st = "orta" if st == "hafif" else st
	var sq := lay in ["agir", "asa"] or (lay == "ken" and st == "agir")
	if sq:   # yalnız duruşta kare; kombo vuruş açıları eski yan duruştan ölçülü (hy_c / cy_c), yoksa iki elli vuruş sola aşıp ıskalıyordu
		d["hy_c"] = d["hy"]
		d["cy_c"] = d["cy"]
		d["hy"] = -16.0
		d["cy"] = -18.0
	var cb := Basis(Vector3.UP, deg_to_rad(float(d["cy"])))   # göğüs çerçevesi -> model (göğüse göre verilen ağız yönleri için)
	match lay:
		"ken":
			if st == "hafif":   # ters tutuş (gyakute): yumruk göğüs kemiği önünde, ağız ön kolun dış yanı boyunca geriye; sol el önde açık
				rh = {"c": Vector3(-0.1, -0.1, 0.22)}
				bl = Vector3(-0.55, 0.25, -0.8)
				lh = {"c": Vector3(0.16, -0.03, 0.38)}
			elif st == "agir":   # iki elle chūdan: sağ yumruk göbek önünde ORTADA, sol el altında sapın ucunda; uç rakibin boğazına
				rh = {"c": Vector3(-0.03, -0.17, 0.34)}
				bl = cb * Vector3(0.12, 0.5, 0.86)
				lh = {"c": Vector3(0.02, -0.3, 0.24)}
			else:   # tek el: yumruk karın önünde, dirsek hafif bükük; uç rakibin göğsüne; sol el göğüs altında açık
				rh = {"c": Vector3(-0.08, -0.19, 0.34)}
				bl = Vector3(0.0, 0.42, 0.91)
				lh = {"c": Vector3(0.16, -0.08, 0.28)}
		"tan":
			if st == "hafif":   # ters tutuş kunai: yumruk göğüs önünde, ağız ön kolun dışından geriye
				rh = {"c": Vector3(-0.08, -0.06, 0.28)}
				bl = Vector3(-0.5, 0.3, -0.81)
				lh = {"c": Vector3(0.15, -0.06, 0.38)}
			elif st == "agir":   # alçak, çökük: kunai bel önünde ucu yukarı-öne, sol el önde göğüs altında
				rh = {"c": Vector3(-0.14, -0.3, 0.26)}
				bl = Vector3(0.05, 0.55, 0.83)
				lh = {"c": Vector3(0.16, -0.14, 0.34)}
			else:   # kunai önde, ucu rakibe; sol el önde açık kalkan
				rh = {"c": Vector3(-0.1, -0.16, 0.3)}
				bl = Vector3(0.05, 0.5, 0.86)
				lh = {"c": Vector3(0.13, 0.02, 0.32)}
		"cift":   # iki elde silah (sai, tonfa, senbon): sol el önde göğüs hizasında, sağ el geride çene altında; uçlar rakibe
			lh = {"c": Vector3(0.12, -0.04, 0.36)}
			rh = {"c": Vector3(-0.12, -0.1, 0.24)}
			bl = Vector3(0.0, 0.5, 0.86)
		"kol":   # kolluk / pençe: yumruk duruşu ama yüz önüne değil göğüs-çene arasına
			lh = {"c": Vector3(0.1, 0.03, 0.34)}
			rh = {"c": Vector3(-0.12, 0.0, 0.22)}
			bl = Vector3(0.0, 0.6, 0.8)
		"zincir":   # orak / sap sağ elde kalça önünde ağzı yukarı, sol el önde zinciri tutar (zincir iki el arasında sarkar)
			rh = {"c": Vector3(-0.2, -0.36, 0.16)}
			lh = {"c": Vector3(0.14, -0.22, 0.32)}
			bl = Vector3(0.0, 0.65, 0.76)
		"yelpaze":   # büyük yelpaze sağ yanda dik (asa gibi), sap kalça hizasında; sol el göğüs altında
			rh = {"c": Vector3(-0.3, -0.3, 0.02)}
			lh = {"c": Vector3(0.16, -0.1, 0.26)}
			bl = Vector3(-0.2, 0.95, -0.2)
		"agir":   # iki elle ağır (balta / çekiç): sap sağ omza yaslı, baş omzun arkasında; sağ el göğüs önünde, sol el sapın altında
			rh = {"c": Vector3(-0.1, -0.12, 0.22)}
			lh = {"c": Vector3(0.0, -0.3, 0.2)}
			bl = cb * Vector3(-0.3, 0.55, -0.78)
			d["ln"] = float(d["ln"]) + 3.0
		"dev":   # dev kılıç tek elle (Zabuza / Kisame): ağız sağ omza yaslı, uç arkada yukarı; yumruk sağ göğüs önünde; sol el boşta
			rh = {"c": Vector3(-0.17, -0.02, 0.2)}
			lh = {"c": Vector3(0.17, -0.16, 0.24)}
			bl = cb * Vector3(-0.3, 0.6, -0.74)
		"menzil":   # atış hazır: sağ el (silah / atılacak) göğsün sağında kurulu, sol el önde nişan / kalkan; gövde yan, ağırlık geride
			rh = {"c": Vector3(-0.17, -0.06, 0.18)}
			lh = {"c": Vector3(0.14, 0.0, 0.36)}
			bl = Vector3(-0.1, 0.75, 0.65)
		"asa":   # sopa iki elle: sağ el kalça önünde, sol el önde; sopa gövdenin önünden rakibe alçak çapraz
			rh = {"c": Vector3(-0.12, -0.2, 0.2)}
			lh = {"c": Vector3(0.1, -0.12, 0.4)}
			bl = cb * Vector3(0.75, 0.3, 0.59)
	if lay in ["ken", "tan", "asa", "zincir", "menzil"]:   # ölçüldü: çöküş + öne eğilmeyle göğüs çerçevesi iner, eller kemer hizasında kalıyordu
		for hh in [rh, lh]:
			if hh.has("c"):
				hh["c"] = (hh["c"] as Vector3) + Vector3(0, 0.07, 0.02)
	if OWN.has(wid):
		var ow: Dictionary = OWN[wid]
		rh = ow["rh"]
		lh = ow["lh"]
		bl = ow["bl"]
	d["rh"] = rh
	d["lh"] = lh
	d["bl"] = bl.normalized()
	d["fl"] = true
	_c[k] = d
	return d


## SAVAŞ DURUŞU (bekleme döngüsü): ölçülmüş sekme ritmi (dizler, kalça, topuklar — TemelBM.idle_keys) + ailenin tutuşu.
## Ağız nefesle birkaç derece iner-kalkar; Ağır duruşta sekme küçük (ağırlık yerde), Hafif'te büyük.
static func stance(fam: String, st: String, wid := "") -> Array:
	var k := "s_%s_%s_%s" % [fam, st, wid]
	if _c.has(k):
		return _c[k]
	var b := base(fam, st, wid)
	var src := TemelBM.idle_keys()
	var L := float(src[src.size() - 1]["t"])
	var amp: float = {"hafif": 1.15, "orta": 0.85, "agir": 0.5}[st]
	var s0: Dictionary = src[0]
	var out := []
	for q in src:
		var o: Dictionary = b.duplicate(true)
		o["t"] = float(q["t"]) * (1.0 + (0.25 if st == "agir" else 0.0))
		var ph := TAU * float(q["t"]) / maxf(0.01, L)
		# sekme farkı (kaynak duruştan sapma) aileye taşınır
		var dh: Vector3 = (q.get("hip", Vector3.ZERO) as Vector3) - (s0.get("hip", Vector3.ZERO) as Vector3)
		o["hip"] = (b["hip"] as Vector3) + dh * amp
		o["lfh"] = float(b.get("lfh", 0.0)) + (float(q.get("lfh", 0.0)) - float(s0.get("lfh", 0.0))) * amp
		o["rfh"] = float(b["rfh"]) + (float(q.get("rfh", 0.0)) - float(s0.get("rfh", 0.0))) * amp
		o["ln"] = float(b["ln"]) + (float(q.get("ln", 0.0)) - float(s0.get("ln", 0.0))) * amp
		o["hy"] = float(b["hy"]) + (float(q.get("hy", -30.0)) - float(s0.get("hy", -30.0))) * amp
		o["cy"] = float(b["cy"]) + (float(q.get("cy", -38.0)) - float(s0.get("cy", -38.0))) * amp
		var bl: Vector3 = b["bl"]
		o["bl"] = (Basis(Vector3.RIGHT, -0.04 * sin(ph) * amp) * bl).normalized()
		out.append(o)
	out[out.size() - 1] = out[0].duplicate(true)
	out[out.size() - 1]["t"] = float(src[src.size() - 1]["t"]) * (1.0 + (0.25 if st == "agir" else 0.0))
	_c[k] = out
	return out


# ===================================================================== hareket üretici
## Bir silah tekniği: kurulma (ters yöne burulur, ağırlık geri) -> vuruş (kalça önden döner, göğüs izler, ön ayak basar, arka topuk
## kalkar) -> devam (aşar) -> duruşa dönüş. spec: f/h/e = [el yönü, uzanma, ağız] kurulma / vuruş / devam; rot +1 sağdan sola
## (kalça sola döner), -1 ters el, 0 düz saplama; step ön ayak adımı (m), drop çöküş (m), lean öne eğilme, spin tam tur (+1/-1).
static func _mv(b: Dictionary, sp: Dictionary) -> Dictionary:
	var L := float(sp["len"])
	var H := float(sp["hit"])
	var rot := float(sp.get("rot", 1.0))
	var step := float(sp.get("step", 0.12))
	var drop := float(sp.get("drop", 0.03))
	var lean := float(sp.get("lean", 10.0))
	var spin := float(sp.get("spin", 0.0))
	var two: bool = sp.get("two", false)
	var wind := float(sp.get("wind", 1.0))   # kurulma genliği (ağır silahta büyük)
	# tam tur YOK (2026-12-06 kullanıcı: "gövde 360 dönüyor anlamsızca", bo 6. vuruş, hepsinde): bitiriş dönmeden, büyük kurulma +
	# derin adım + çöküşle gövdenin tamamını vuruşa sokan ağır savuruş; dönüş yönü vuruş yönü olarak kalır
	if spin != 0.0:
		rot = spin
		wind = maxf(wind, 2.0)
		step = maxf(step, 0.26)
		drop += 0.04
		lean += 6.0
		spin = 0.0
	var tc := H * float(sp.get("tc", 0.6))
	var tf := H + (L - H) * 0.42
	var hy0 := float(b.get("hy_c", b["hy"]))
	var cy0 := float(b.get("cy_c", b["cy"]))
	var lf0: Vector3 = b["lf"]
	var rf0: Vector3 = b["rf"]
	var hip0: Vector3 = b["hip"]
	var f: Array = sp["f"]
	var h: Array = sp["h"]
	var e: Array = sp["e"]
	var lm := String(sp.get("lm", "g"))   # sol el: g gard, b denge (geri açılır), s destek (sağ elin yanında), p ileri uzanır
	var ks := []
	ks.append(_key(b, 0.0, {}))
	# kurulma: kalça / göğüs vuruşun tersine burulur, ağırlık arka ayağa, arka topuk iner
	var ch := {"hy": hy0 - 22.0 * rot * wind, "cy": cy0 - 34.0 * rot * wind, "ln": float(b["ln"]) - 3.0 * wind, "hip": hip0 + Vector3(0.0, -0.02, -0.05 * wind),
		"rfh": 4.0, "rh": _h(f), "bl": _bl(f), "lh": _lh(lm, "c", b, f, two)}
	if spin != 0.0:
		ch["hy"] = hy0 + 18.0 * spin
		ch["cy"] = cy0 + 22.0 * spin
	ks.append(_key(b, tc, ch))
	# ön ayak havada (adım) — yalnız adım varsa
	if step > 0.04 and spin == 0.0:
		var mid := (tc + H) * 0.5
		var k2 := TemelBM.lerp_key(ks[1], _key(b, H, {}), 0.5)
		k2["t"] = mid
		k2["lf"] = lf0 + Vector3(0.0, 0.07, step * 0.55)
		k2["lfh"] = 0.0
		k2["rh"] = _h(f, h, 0.35)
		k2["bl"] = _bl(f, h, 0.35)
		ks.append(k2)
	# vuruş
	var hit := {"hy": hy0 + 30.0 * rot, "cy": cy0 + 46.0 * rot, "ln": float(b["ln"]) + lean, "hip": hip0 + Vector3(0.0, -drop, 0.06 + step * 0.55),
		"lf": lf0 + Vector3(0.0, 0.0, step), "rfh": 34.0, "rfy": float(b.get("rfy", -45.0)) + 22.0 * absf(rot) + (10.0 if rot == 0.0 else 0.0),
		"rh": _h(h), "bl": _bl(h), "lh": _lh(lm, "h", b, h, two), "hdy": -2.0}
	if sp.has("lh_hit"):   # sol yumruk / sol silah vuruşu
		hit["lh"] = sp["lh_hit"]
	if rot == 0.0:   # düz saplama: arka omuz öne gelir (kalça + göğüs sola döner), gövde öne uzar
		hit["hy"] = hy0 + 18.0
		hit["cy"] = cy0 + 30.0
	if spin != 0.0:
		# tam tur: önce sırt rakibe döner (ağız dışa açık), dönüş basan ön ayağın üstünde biter; baş omuzdan rakibi yakalar
		var mid2 := tc + (H - tc) * 0.55
		var sm := {"hy": hy0 + 170.0 * spin, "cy": cy0 + 190.0 * spin, "hdy": cy0 + 190.0 * spin - 80.0 * spin, "ln": float(b["ln"]) + 4.0,
			"hip": hip0 + Vector3(0.0, -drop * 0.6, 0.03), "rh": _h(f, h, 0.5), "bl": _bl(f, h, 0.5), "lh": _lh(lm, "c", b, f, two),
			"rf": rf0 + Vector3(0.0, 0.0, 0.05), "rfh": 30.0, "rfy": float(b.get("rfy", -45.0)) + 120.0 * spin}
		ks.append(_key(b, mid2, sm))
		hit["hy"] = hy0 + 360.0 * spin
		hit["cy"] = cy0 + 360.0 * spin + 30.0 * spin
		hit["hdy"] = cy0 + 360.0 * spin - 2.0
		hit["rfy"] = float(b.get("rfy", -45.0)) + 360.0 * spin
		hit["lf"] = lf0
	ks.append(_key(b, H, hit))
	# devam: ağız hedefin içinden geçip aşar, gövde biraz daha döner, sonra toparlanır
	var fo := {"hy": float(hit["hy"]) + 8.0 * rot, "cy": float(hit["cy"]) + 14.0 * rot, "ln": float(b["ln"]) + lean * 0.7, "hip": hit["hip"], "lf": hit["lf"],
		"rfh": 26.0, "rfy": hit["rfy"], "rh": _h(e), "bl": _bl(e), "lh": _lh(lm, "e", b, e, two), "hdy": hit["hdy"]}
	ks.append(_key(b, tf, fo))
	# dönüş: adım attıysa ön ayak geri gelmez (kök ileri kayar; ayak kilidi duruşu yeniden kurar), duruşa
	var en := {}
	if spin != 0.0:
		en = {"hy": hy0 + 360.0 * spin, "cy": cy0 + 360.0 * spin, "hdy": float(b.get("hdy", -4.0)) + 360.0 * spin, "rfy": float(b.get("rfy", -45.0)) + 360.0 * spin}
	ks.append(_key(b, L, en))
	var o := {"len": L, "hit": H, "keys": ks, "bm": true, "two": two, "name": String(sp.get("n", ""))}
	if sp.has("x"):
		o["extra_hits"] = sp["x"]
		o["extra_radius"] = float(sp.get("xr", 2.3))
	if sp.has("m"):
		o["mods"] = sp["m"]
	return o


static func _key(b: Dictionary, t: float, o: Dictionary) -> Dictionary:
	var d: Dictionary = b.duplicate(true)
	d.merge(o, true)
	d["t"] = t
	return d


static func _h(a: Array, b2: Array = [], u := 0.0) -> Dictionary:
	if b2.is_empty():
		return {"r": (a[0] as Vector3).normalized(), "e": float(a[1])}
	return {"r": (a[0] as Vector3).normalized().slerp((b2[0] as Vector3).normalized(), u), "e": lerpf(float(a[1]), float(b2[1]), u)}


static func _bl(a: Array, b2: Array = [], u := 0.0) -> Vector3:
	if b2.is_empty():
		return (a[2] as Vector3).normalized()
	return (a[2] as Vector3).normalized().slerp((b2[2] as Vector3).normalized(), u)


## Sol el: iki elle tutuşta sağ elin yanında (WeaponRig sapı kavrar); tek elde gard / denge / destek
static func _lh(m: String, ph: String, b: Dictionary, a: Array, two: bool) -> Dictionary:
	if two:
		var r: Vector3 = (a[0] as Vector3).normalized()
		return {"r": Vector3(r.x + 0.25, r.y - 0.05, r.z).normalized(), "e": float(a[1]) * 0.9}
	match m:
		"b":
			return {"c": Vector3(0.12, 0.22, 0.26)} if ph == "c" else {"r": Vector3(0.75, -0.45, -0.48), "e": 0.8}
		"p":
			return {"r": Vector3(0.1, -0.05, 1.0), "e": 0.85} if ph == "c" else {"c": Vector3(0.1, 0.2, 0.15)}
		"s":
			return {"c": Vector3(0.04, 0.12, 0.3)}
	return b["lh"]


# ===================================================================== el yolları (sağ omuzdan; ağız yönüyle)
const HI_R := [Vector3(-0.45, 0.8, -0.25), 0.7, Vector3(-0.25, 0.75, -0.6)]       # sağ omzun üstünde, ağız geriye-yukarı
const OVER := [Vector3(-0.1, 0.95, 0.12), 0.82, Vector3(0.0, 0.55, -0.83)]        # başın üstü, ağız arkada
const KESA := [Vector3(0.12, -0.18, 1.0), 0.96, Vector3(0.45, -0.35, 0.82)]      # vuruş: göğüs önü, ağız sola-aşağı keser
const LO_L := [Vector3(0.55, -0.75, 0.38), 0.86, Vector3(0.6, -0.72, 0.3)]       # sol diz önü
const L_SH := [Vector3(0.78, 0.15, 0.55), 0.52, Vector3(0.85, 0.3, -0.42)]       # ters el kurulma: yumruk sol omuzda
const MID_R := [Vector3(-0.05, -0.12, 1.0), 0.97, Vector3(-0.45, -0.05, 0.89)]   # ters el vuruş: ağız sağa doğru keser
const R_OUT := [Vector3(-0.85, -0.12, 0.45), 0.9, Vector3(-0.92, -0.05, 0.38)]   # sağa açılmış
const LO_R := [Vector3(-0.42, -0.82, 0.3), 0.85, Vector3(-0.35, -0.72, 0.6)]     # sağ diz önü, ağız aşağı-öne
const UP_F := [Vector3(0.1, 0.25, 1.0), 0.95, Vector3(0.25, 0.7, 0.66)]          # yükselen vuruş anı
const HI_L := [Vector3(0.45, 0.78, 0.42), 0.88, Vector3(0.3, 0.88, 0.35)]        # sol omzun üstü
const PULL := [Vector3(-0.35, -0.78, -0.2), 0.45, Vector3(0.0, 0.12, 1.0)]       # saplama kurulma: yumruk kalçada, uç önde
const THR := [Vector3(0.0, -0.08, 1.0), 0.99, Vector3(0.0, -0.06, 1.0)]          # saplama
const THR_LO := [Vector3(0.05, -0.45, 0.9), 0.98, Vector3(0.0, -0.3, 0.95)]      # alçak saplama
const DOWN_F := [Vector3(0.05, -0.55, 0.85), 0.95, Vector3(0.05, -0.62, 0.78)]   # aşağı inmiş, ağız öne-aşağı
const SPIN_H := [Vector3(-0.1, -0.1, 1.0), 0.97, Vector3(0.6, -0.08, 0.8)]      # dönerken yatay (ağız dışa)
const HIGH_F := [Vector3(0.0, 0.35, 0.94), 0.97, Vector3(0.0, 0.1, 1.0)]         # baş hizasında öne (karatake vuruş anı)
const MID_L := [Vector3(0.35, -0.45, 0.82), 0.9, Vector3(0.5, -0.5, 0.7)]      # sol önde bel hizası (ters tutuş devamı: gövdeyi çaprazlamaz)
const CHEST := [Vector3(0.6, -0.4, 0.7), 0.42, Vector3(0.95, 0.1, 0.25)]          # kol göğüste çapraz (dönüş kurulması)


## Ters tutuş (gyakute): ağız ön kolun dışından dirseğe doğru uzanır — yumruk nereye giderse ağız onun arkasından sürünür.
## Yolu düz tutuşla tarif edip ağzı kola göre çevirir (serçe parmak tarafı kesişin yönünde).
static func _rv(a: Array, cut: Vector3) -> Array:
	var r: Vector3 = (a[0] as Vector3).normalized()
	var c := -cut + r * cut.dot(r)   # ters tutuşta ağız hareketin ARKASINDAN sürünür (yönün tersine)
	# ...ama her zaman gövdeden DIŞA: el göğsün neresindeyse ağız o yandan dışarı bakar (gövdeye girmez)
	var hp := Vector3(-0.18, 0.0, 0.0) + r * 0.5 * float(a[1])
	var away := Vector3(hp.x, 0.0, hp.z)
	if away.length() > 0.05 and c.dot(away.normalized()) < 0.0:
		c = -c
	if c.length() < 0.05:
		c = Vector3(0, -1, 0) - r * (-r.y)
	return [a[0], float(a[1]) * 0.9, (-r * 0.3 + c.normalized() * 0.95 + _out(r) * 0.25).normalized()]


## Ters tutuşta ağız gövdeden dışa: kol göğüs önünden geçerken ağız gövdeye değil dışarı (sağ kolun dış yanı) bakar
static func _out(r: Vector3) -> Vector3:
	var o := Vector3(-1, 0, 0) - r * (-r.x)
	return o.normalized() if o.length() > 0.05 else Vector3(0, 1, 0)


## Çift / kolluk: silah ön kol yönünde (sai, tonfa, katar ucu yumruktan öne) — ağız el yönü
static func _fw(a: Array) -> Array:
	return [a[0], a[1], (a[0] as Vector3).normalized()]


# ===================================================================== aile komboları (6 teknik)
static func combo(fam: String, st: String, wid := "") -> Array:
	var k := "c_%s_%s_%s" % [fam, st, wid]
	if _c.has(k):
		return _c[k]
	var b := base(fam, st)
	var sp: Array = _wspec(fam, st, wid) if wid != "" and st != "orta" else _spec(fam, st)
	var out := []
	for s in sp:
		out.append(_mv(b, s))
	_c[k] = out
	return out


# ===================================================================== SİLAHA ÖZEL HAFİF / AĞIR KOMBOLAR (2026-12-10)
## Kullanıcı: "silahlara hafif ağır kombolar yap, hepsi birbirinden farklı olsun, aynı mantıkta yapmışsın". Eskiden 10 ailenin
## Hafif / Ağır kombosu aynı altı yayı (üstten, çapraz, ters, saplama, yukarı, dönüş) farklı adla oynuyordu. Şimdi:
## · her ailenin KENDİ hareket dağarcığı (kenjutsu: nukitsuke / tsubame-gaeshi..., kusari: makitsuke / hebi-uchi..., bō: ashi-barai /
##   bō-kaiten...): yaylar, adımlar, çöküş, çok vuruş ve bitiriş etkisi aileden aileye başka
## · Hafif = kısa yaylı hızlı 5 vuruş (son vuruş hafif bitiriş), Ağır = büyük kurulmalı 4 vuruş (her biri savurur / yere serer)
## · her silah bu dağarcıktan KENDİ dizisini seçer (silah kimliğinden sabit tohum) ve kütlesine göre kendi temposunu alır:
##   aynı ailedeki iki silah aynı kombo zincirini oynamaz. Oyuncu ve NPC aynı kimlikten (WeaponStance.combo_id) aynı komboyu alır.
const NUKI := [Vector3(0.55, -0.55, 0.3), 0.45, Vector3(0.25, -0.15, 0.96)]      # sol kalçada kın çekişi (nukitsuke kurulması)
const HOR_R := [Vector3(-0.82, 0.2, 0.52), 0.96, Vector3(-0.88, 0.15, 0.45)]     # yatay çekiş sonu sağda, göğüs hizası
const HEAD_T := [Vector3(0.0, 0.48, 0.88), 0.95, Vector3(0.05, 0.12, 1.0)]       # kasumi: baş hizasında yatay ağızla saplama
const NECK_L := [Vector3(0.5, 0.32, 0.8), 0.9, Vector3(0.92, 0.2, 0.3)]          # boğaz hizası sola kesik
const NECK_R := [Vector3(-0.5, 0.32, 0.8), 0.9, Vector3(-0.92, 0.2, 0.3)]        # boğaz hizası sağa kesik
const GROUND := [Vector3(0.0, -0.92, 0.4), 0.96, Vector3(0.0, -0.96, 0.25)]      # yere çakış (ağız yere)
const BACK_LO := [Vector3(-0.62, -0.6, -0.48), 0.8, Vector3(-0.5, -0.7, -0.5)]   # sağ arkada alçak kurulma (yükselen savuruş)
const WIDE_L := [Vector3(0.9, 0.05, 0.4), 0.98, Vector3(0.95, 0.0, 0.3)]         # sola sonuna kadar açılmış yatay
const LOW_SW := [Vector3(0.05, -0.7, 0.7), 0.98, Vector3(0.7, -0.6, 0.38)]       # diz altı süpürme


## Ailenin hareket dağarcığı: [ad, uzunluk, vuruş anı, kurulma, vuruş, devam, seçenekler, tür]  tür: "h" hafif, "a" ağır, "*" ikisi, "fh"/"fa" bitiriş
static func _lib(fam: String) -> Array:
	match fam:
		"ken", "sopa":
			return [
				["Nukitsuke", 0.4, 0.15, NUKI, HOR_R, HOR_R, {"rot": -1.0, "step": 0.2, "lean": 6.0}, "*"],
				["Tsubame-gaeshi", 0.5, 0.18, OVER, DOWN_F, UP_F, {"rot": 0.0, "step": 0.08, "x": [0.36], "lean": 12.0}, "h"],
				["Hidari-dō", 0.42, 0.17, HI_R, LOW_SW, WIDE_L, {"rot": 1.0, "drop": 0.1, "step": 0.1}, "h"],
				["Kasumi-zuki", 0.38, 0.15, PULL, HEAD_T, HEAD_T, {"rot": 0.6, "step": 0.22, "lean": 8.0}, "h"],
				["Kote-uchi", 0.34, 0.12, HI_R, MID_R, R_OUT, {"rot": -0.6, "step": 0.04}, "h"],
				["Kiri-kaeshi", 0.46, 0.17, L_SH, KESA, LO_L, {"rot": 1.0, "x": [0.3], "step": 0.08}, "h"],
				["Shinkū-giri", 0.5, 0.2, CHEST, HOR_R, HOR_R, {"rot": -1.0, "step": 0.3, "lean": 10.0, "m": {"knock": 9.0}}, "fh"],
				["Kirioroshi", 0.72, 0.36, OVER, HIGH_F, GROUND, {"rot": 0.0, "step": 0.22, "drop": 0.16, "lean": 24.0}, "a"],
				["Kesa-giri", 0.66, 0.32, HI_R, KESA, LO_L, {"rot": 1.0, "step": 0.16, "drop": 0.08}, "a"],
				["Gyaku-kesa", 0.64, 0.3, LO_L, [Vector3(-0.3, 0.6, 0.75), 0.95, Vector3(-0.6, 0.6, 0.5)], HI_R, {"rot": -1.0, "drop": 0.1, "lean": -4.0}, "a"],
				["Morote-zuki", 0.6, 0.28, PULL, THR, THR, {"rot": 0.4, "step": 0.34, "lean": 16.0, "m": {"knock": 14.0}}, "a"],
				["Ryūbi-giri", 0.86, 0.44, BACK_LO, UP_F, OVER, {"spin": 1.0, "drop": 0.14, "m": {"launch": 9.0, "knock": 8.0, "heavy": true}}, "fa"],
				["Ichi-no-tachi", 0.9, 0.46, OVER, HIGH_F, GROUND, {"rot": 0.0, "step": 0.3, "drop": 0.2, "lean": 28.0, "m": {"down": true, "knock": 6.0, "heavy": true}}, "fa"],
			]
		"tan":
			return [
				["Kubi-kiri", 0.3, 0.11, NECK_R, NECK_L, NECK_L, {"rot": 1.0, "step": 0.08}, "h"],
				["Ura-kubi", 0.3, 0.11, NECK_L, NECK_R, NECK_R, {"rot": -1.0, "step": 0.04}, "h"],
				["Hara-zuki", 0.32, 0.12, PULL, THR_LO, THR_LO, {"rot": 0.8, "step": 0.16, "drop": 0.08, "lean": 12.0}, "h"],
				["Sashi-age", 0.34, 0.13, LO_R, UP_F, UP_F, {"rot": 0.6, "drop": 0.06, "lean": -6.0}, "h"],
				["Renzoku-zuki", 0.44, 0.14, PULL, THR, THR, {"rot": 0.5, "x": [0.24, 0.34], "step": 0.12}, "*"],
				["Kage-nui", 0.46, 0.2, OVER, DOWN_F, DOWN_F, {"rot": 0.0, "step": 0.24, "drop": 0.14, "lean": 22.0, "m": {"knock": 6.0}}, "fh"],
				["Tobikomi-zuki", 0.56, 0.26, PULL, THR, THR, {"rot": 1.0, "step": 0.42, "lean": 20.0}, "a"],
				["Gyaku-giri", 0.56, 0.26, L_SH, MID_R, R_OUT, {"rot": -1.0, "step": 0.1, "drop": 0.08}, "a"],
				["Ashi-kiri", 0.56, 0.28, HI_R, LOW_SW, LOW_SW, {"rot": 1.0, "drop": 0.26, "lean": 24.0, "m": {"down": true}}, "a"],
				["Senpū-giri", 0.7, 0.36, CHEST, SPIN_H, SPIN_H, {"spin": -1.0, "drop": 0.08, "x": [0.5]}, "a"],
				["Kage-gakure", 0.74, 0.4, BACK_LO, THR, THR, {"rot": 1.0, "step": 0.5, "drop": 0.1, "lean": 24.0, "m": {"knock": 16.0, "launch": 3.0, "heavy": true}}, "fa"],
				["Shinobi-otoshi", 0.8, 0.42, OVER, HIGH_F, GROUND, {"rot": 0.0, "step": 0.2, "drop": 0.24, "lean": 30.0, "m": {"down": true, "heavy": true}}, "fa"],
			]
		"cift":
			return [
				["Jūji-giri", 0.36, 0.13, _fw(OVER), _fw(KESA), _fw(LO_L), {"rot": 0.0, "lh_hit": {"r": Vector3(-0.4, -0.3, 0.86), "e": 0.95}}, "*"],
				["Hasami", 0.34, 0.12, _fw(R_OUT), _fw(MID_R), _fw(MID_R), {"rot": 1.0, "lh_hit": {"r": Vector3(-0.2, 0.0, 1.0), "e": 0.9}}, "h"],
				["Kōgo-zuki", 0.3, 0.1, _fw(PULL), _fw(THR), _fw(THR), {"rot": 1.0, "x": [0.2], "lh_hit": {"r": Vector3(0.1, -0.05, 1.0), "e": 0.98}}, "h"],
				["Nagi-barai", 0.38, 0.15, _fw(HI_R), _fw(LOW_SW), _fw(WIDE_L), {"rot": 1.0, "drop": 0.12}, "h"],
				["Kaeshi-tsume", 0.34, 0.12, _fw(LO_R), _fw(UP_F), _fw(HI_L), {"rot": -1.0, "lean": -4.0}, "h"],
				["Ryōtō Senpū", 0.52, 0.26, _fw(CHEST), _fw(SPIN_H), _fw(SPIN_H), {"spin": -1.0, "x": [0.36], "m": {"knock": 9.0}}, "fh"],
				["Morote-otoshi", 0.6, 0.3, _fw(OVER), _fw(HIGH_F), _fw(GROUND), {"rot": 0.0, "step": 0.2, "drop": 0.18, "lean": 24.0, "lh_hit": {"r": Vector3(0.0, -0.6, 0.8), "e": 0.95}}, "a"],
				["Jūji-kiriage", 0.58, 0.28, _fw(LO_R), _fw(UP_F), _fw(OVER), {"rot": 0.0, "drop": 0.12, "lean": -8.0, "lh_hit": {"r": Vector3(0.0, 0.6, 0.8), "e": 0.95}, "m": {"launch": 6.0}}, "a"],
				["Sō-zuki", 0.54, 0.26, _fw(PULL), _fw(THR), _fw(THR), {"rot": 0.0, "step": 0.36, "lean": 16.0, "lh_hit": {"r": Vector3(-0.15, -0.1, 1.0), "e": 0.95}}, "a"],
				["Kamaitachi", 0.82, 0.42, _fw(CHEST), _fw(SPIN_H), _fw(SPIN_H), {"spin": 1.0, "drop": 0.1, "x": [0.56, 0.66], "m": {"knock": 16.0, "launch": 4.0, "heavy": true}}, "fa"],
			]
		"kol":
			return [
				["Tsume-sarai", 0.34, 0.13, _fw(OVER), _fw(DOWN_F), _fw(DOWN_F), {"rot": 0.0, "lean": 14.0, "step": 0.08}, "h"],
				["Shōtei", 0.3, 0.11, _fw(PULL), _fw([Vector3(0.0, 0.1, 1.0), 0.85, Vector3.ZERO]), _fw(THR), {"rot": 1.0, "step": 0.12}, "h"],
				["Hiji-ate", 0.34, 0.12, _fw(CHEST), _fw([Vector3(0.55, 0.2, 0.8), 0.35, Vector3.ZERO]), _fw([Vector3(0.7, 0.1, 0.6), 0.35, Vector3.ZERO]), {"rot": -1.0, "step": 0.06}, "h"],
				["Ura-ken", 0.32, 0.12, _fw(L_SH), _fw(R_OUT), _fw(R_OUT), {"rot": -1.0, "lh_hit": {"r": Vector3(-0.3, 0.1, 0.95), "e": 0.9}}, "*"],
				["Kaki-age", 0.36, 0.14, _fw(LO_R), _fw(UP_F), _fw(HI_L), {"rot": 1.0, "drop": 0.08, "lean": -6.0}, "h"],
				["Tora-tsume", 0.48, 0.22, _fw(HI_R), _fw(KESA), _fw(LO_L), {"rot": 1.0, "x": [0.3], "lh_hit": {"r": Vector3(-0.4, -0.2, 0.9), "e": 0.95}, "m": {"knock": 8.0}}, "fh"],
				["Tettsui", 0.6, 0.3, _fw(OVER), _fw(HIGH_F), _fw(GROUND), {"rot": 0.0, "drop": 0.16, "lean": 22.0}, "a"],
				["Kata-ate", 0.56, 0.26, _fw(CHEST), _fw([Vector3(0.5, 0.0, 0.85), 0.4, Vector3.ZERO]), _fw([Vector3(0.5, 0.0, 0.85), 0.4, Vector3.ZERO]), {"rot": -1.0, "step": 0.4, "lean": 16.0, "m": {"knock": 14.0}}, "a"],
				["Mōko-age", 0.6, 0.3, _fw(LO_R), _fw(UP_F), _fw(OVER), {"rot": 1.0, "drop": 0.14, "lean": -8.0, "m": {"launch": 8.0}}, "a"],
				["Hiza-kudaki", 0.6, 0.3, _fw(HI_R), _fw(LOW_SW), _fw(LOW_SW), {"rot": 1.0, "drop": 0.24, "lean": 20.0, "m": {"down": true}}, "a"],
				["Gōtsume", 0.84, 0.44, _fw(BACK_LO), _fw(THR), _fw(THR), {"rot": 1.0, "step": 0.46, "drop": 0.08, "lean": 22.0, "lh_hit": {"r": Vector3(-0.15, -0.1, 1.0), "e": 0.95}, "m": {"knock": 22.0, "launch": 4.0, "heavy": true}}, "fa"],
			]
		"zincir":
			return [
				["Hebi-uchi", 0.4, 0.17, LO_R, LOW_SW, LOW_SW, {"rot": 1.0, "drop": 0.14, "lean": 14.0, "xr": 2.6}, "h"],
				["Furi-uchi", 0.42, 0.18, OVER, HIGH_F, DOWN_F, {"rot": 0.0, "step": 0.08, "lean": 12.0, "xr": 2.8}, "h"],
				["Nage-fundo", 0.4, 0.16, PULL, THR, THR, {"rot": 1.0, "step": 0.16, "lm": "p", "xr": 3.2}, "*"],
				["Hachi-no-ji", 0.5, 0.18, HI_R, KESA, HI_L, {"rot": 1.0, "x": [0.32], "xr": 2.8}, "h"],
				["Yoko-muchi", 0.42, 0.18, L_SH, MID_R, R_OUT, {"rot": -1.0, "xr": 2.8}, "h"],
				["Makitsuke", 0.56, 0.26, LO_R, LOW_SW, PULL, {"rot": 1.0, "drop": 0.12, "xr": 3.0, "m": {"down": true, "launch": 1.5}}, "fh"],
				["Furi-mawashi", 0.74, 0.38, OVER, SPIN_H, SPIN_H, {"spin": 1.0, "x": [0.5], "xr": 3.2}, "a"],
				["Ue-nage", 0.66, 0.32, LO_R, UP_F, OVER, {"rot": 0.0, "drop": 0.14, "lean": -10.0, "xr": 3.0, "m": {"launch": 9.0}}, "a"],
				["Tsuchi-muchi", 0.7, 0.36, OVER, HIGH_F, GROUND, {"rot": 0.0, "step": 0.2, "drop": 0.18, "lean": 24.0, "xr": 3.0}, "a"],
				["Kaze-muchi", 0.66, 0.32, WIDE_L, R_OUT, R_OUT, {"rot": -1.0, "step": 0.1, "xr": 3.4, "m": {"knock": 14.0}}, "a"],
				["Ryū-maki", 0.96, 0.5, BACK_LO, SPIN_H, OVER, {"spin": -1.0, "drop": 0.14, "x": [0.68, 0.8], "xr": 3.6, "m": {"knock": 20.0, "launch": 6.0, "heavy": true}}, "fa"],
			]
		"yelpaze":
			return [
				["Kaze-kiri", 0.42, 0.18, WIDE_L, R_OUT, R_OUT, {"rot": -1.0, "lm": "b", "xr": 2.6}, "h"],
				["Ōgi-bari", 0.36, 0.14, CHEST, THR, THR, {"rot": 0.4, "step": 0.2, "lean": 10.0}, "h"],
				["Hane-age", 0.4, 0.17, LO_R, UP_F, HI_L, {"rot": 1.0, "drop": 0.1, "lean": -8.0}, "h"],
				["Kaeshi-ōgi", 0.42, 0.18, R_OUT, KESA, WIDE_L, {"rot": 1.0, "lm": "b"}, "*"],
				["Mai-ōgi", 0.5, 0.2, HI_R, SPIN_H, SPIN_H, {"spin": 1.0, "x": [0.32], "xr": 2.6}, "h"],
				["Ten-ōgi", 0.56, 0.26, LO_R, UP_F, OVER, {"rot": 0.0, "drop": 0.12, "lean": -10.0, "m": {"launch": 7.0}}, "fh"],
				["Ōkaze-harai", 0.7, 0.36, BACK_LO, HOR_R, WIDE_L, {"rot": -1.0, "step": 0.12, "drop": 0.1, "xr": 3.2, "m": {"knock": 18.0}}, "a"],
				["Tsuchi-ōgi", 0.72, 0.36, OVER, HIGH_F, GROUND, {"rot": 0.0, "drop": 0.18, "lean": 24.0, "xr": 3.0, "m": {"down": true}}, "a"],
				["Tate-ōgi", 0.6, 0.3, CHEST, HEAD_T, HEAD_T, {"rot": 0.2, "step": 0.3, "lean": 12.0, "m": {"knock": 12.0}}, "a"],
				["Tatsumaki-ōgi", 0.96, 0.5, CHEST, SPIN_H, OVER, {"spin": 1.0, "drop": 0.12, "x": [0.66, 0.78], "xr": 3.6, "m": {"knock": 20.0, "launch": 8.0, "heavy": true}}, "fa"],
			]
		"agir", "dev":
			return [
				["Kata-uchi", 0.56, 0.26, HI_R, KESA, LO_L, {"rot": 1.0, "step": 0.1, "tc": 0.7}, "h"],
				["Tsuka-ate", 0.48, 0.2, CHEST, [Vector3(0.3, 0.05, 0.9), 0.45, Vector3(0.6, 0.3, 0.7)], R_OUT, {"rot": -1.0, "step": 0.2, "tc": 0.7}, "h"],
				["Hiza-barai", 0.6, 0.28, HI_R, LOW_SW, WIDE_L, {"rot": 1.0, "drop": 0.18, "lean": 16.0, "tc": 0.7}, "h"],
				["Kaeshi-age", 0.6, 0.28, LO_L, UP_F, HI_R, {"rot": -1.0, "drop": 0.1, "lean": -6.0, "tc": 0.7}, "*"],
				["Oshi-dashi", 0.56, 0.26, PULL, THR, THR, {"rot": 0.3, "step": 0.3, "lean": 14.0, "tc": 0.7, "m": {"knock": 16.0}}, "fh"],
				["Ishi-kudaki", 0.92, 0.48, OVER, HIGH_F, GROUND, {"rot": 0.0, "step": 0.24, "drop": 0.22, "lean": 30.0, "tc": 0.75, "m": {"down": true}}, "a"],
				["Yoko-nagi", 0.9, 0.46, BACK_LO, HOR_R, WIDE_L, {"rot": -1.0, "step": 0.14, "drop": 0.12, "tc": 0.75, "xr": 3.0, "m": {"knock": 20.0}}, "a"],
				["Furi-age", 0.86, 0.44, BACK_LO, UP_F, OVER, {"rot": 1.0, "drop": 0.16, "lean": -10.0, "tc": 0.75, "m": {"launch": 10.0}}, "a"],
				["Kabuto-wari", 0.9, 0.46, OVER, HIGH_F, DOWN_F, {"rot": 0.0, "step": 0.2, "drop": 0.14, "lean": 24.0, "tc": 0.75}, "a"],
				["Daichi-kudaki", 1.1, 0.6, BACK_LO, OVER, GROUND, {"rot": 0.0, "step": 0.34, "drop": 0.3, "lean": 34.0, "tc": 0.8, "xr": 3.4, "m": {"down": true, "knock": 10.0, "launch": 4.0, "heavy": true}}, "fa"],
				["Daisenpū", 1.1, 0.58, CHEST, SPIN_H, SPIN_H, {"spin": 1.0, "drop": 0.14, "x": [0.8], "xr": 3.2, "tc": 0.8, "m": {"knock": 24.0, "launch": 4.0, "heavy": true}}, "fa"],
			]
		"asa":
			var BUTT := [Vector3(-0.5, -0.3, 0.8), 0.8, Vector3(0.7, -0.3, 0.65)]
			return [
				["Tsuki", 0.38, 0.15, PULL, THR, THR, {"rot": 0.5, "step": 0.2, "lean": 10.0}, "h"],
				["Ura-uchi", 0.4, 0.17, L_SH, BUTT, R_OUT, {"rot": -1.0, "step": 0.06}, "h"],
				["Kote-uchi", 0.36, 0.14, HI_R, MID_R, MID_R, {"rot": -0.5}, "h"],
				["Ashi-barai", 0.46, 0.2, HI_R, LOW_SW, LO_L, {"rot": 1.0, "drop": 0.2, "lean": 18.0, "m": {"down": true, "launch": 2.5}}, "*"],
				["Bō-kaiten", 0.56, 0.2, CHEST, SPIN_H, SPIN_H, {"spin": 1.0, "x": [0.3, 0.4], "xr": 2.8}, "h"],
				["Ten-tsuki", 0.5, 0.22, LO_R, HEAD_T, UP_F, {"rot": 0.4, "step": 0.18, "lean": -4.0, "m": {"launch": 6.0}}, "fh"],
				["Nidan-tsuki", 0.66, 0.24, PULL, THR, THR, {"rot": 0.5, "step": 0.3, "x": [0.4], "lean": 14.0}, "a"],
				["Bō-otoshi", 0.72, 0.36, OVER, HIGH_F, GROUND, {"rot": 0.0, "step": 0.2, "drop": 0.18, "lean": 24.0}, "a"],
				["Gyaku-harai", 0.7, 0.34, BACK_LO, HOR_R, WIDE_L, {"rot": -1.0, "drop": 0.1, "xr": 3.0, "m": {"knock": 16.0}}, "a"],
				["Ryōtan-uchi", 0.74, 0.36, L_SH, BUTT, KESA, {"rot": 1.0, "x": [0.52], "step": 0.12}, "a"],
				["Senpū-bō", 0.94, 0.48, CHEST, SPIN_H, OVER, {"spin": -1.0, "drop": 0.14, "x": [0.64, 0.76], "xr": 3.2, "m": {"knock": 20.0, "launch": 7.0, "heavy": true}}, "fa"],
			]
	return []


## Silahın kendi dizisi: aile dağarcığından silah kimliğiyle tohumlanmış seçim + silahın kütlesine göre tempo
static func _wspec(fam: String, st: String, wid: String) -> Array:
	var lib := _lib(fam)
	if lib.is_empty():
		return _spec(fam, st)
	var Gear = LazyFx.g("Gear")
	var w: Dictionary = Gear.ITEMS.get(wid, {}).get("weapon", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(wid + "|" + st)
	var heavy := st == "agir"
	var pool := []
	var fins := []
	for m in lib:
		var kind := String(m[7])
		if kind == ("fa" if heavy else "fh"):
			fins.append(m)
		elif kind == "*" or kind == ("a" if heavy else "h"):
			pool.append(m)
	# silah kimliğiyle karıştır (Fisher–Yates, sabit tohum): aynı ailede her silah başka sıra / başka hareketler
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var n := mini(4 if heavy else 5, pool.size())
	var seq := pool.slice(0, n)
	if not fins.is_empty():
		seq.append(fins[rng.randi_range(0, fins.size() - 1)])
	# tempo: duruş + silahın gerçek ağırlığı (hasar çarpanı / menzil büyük = ağır) + küçük kişisel sapma
	var mass := clampf(float(w.get("dmg", 1.2)) * 0.35 + float(w.get("reach", 0.3)) * 0.25, 0.3, 1.2)
	var T: float = (0.86 if not heavy else 1.12) * lerpf(0.92, 1.12, mass) * rng.randf_range(0.95, 1.05)
	var W: float = (0.75 if not heavy else 1.5) * lerpf(0.9, 1.15, mass)
	var two: bool = TWO.get(fam, false) or (fam == "ken" and heavy)
	var lm := "s" if two else ("g" if not heavy else "b")
	var out := []
	for i in seq.size():
		var m: Array = seq[i]
		var o: Dictionary = (m[6] as Dictionary).duplicate(true)
		if o.has("x"):
			var xs := []
			for xv in o["x"]:
				xs.append(float(xv) * T)
			o["x"] = xs
		var d := {"n": String(m[0]), "len": float(m[1]) * T, "hit": float(m[2]) * T, "f": m[3], "h": m[4], "e": m[5], "two": two, "lm": lm, "wind": W}
		d.merge(o, true)
		if i == seq.size() - 1 and not d.has("m"):
			d["m"] = {"knock": 12.0 if heavy else 7.0, "heavy": heavy, "launch": 3.0 if heavy else 0.0}
		elif heavy and not d.has("m"):
			d["m"] = {"knock": 10.0, "heavy": true}   # ağır duruşta her vuruş savurur
		out.append(d)
	return out


## Duruş temposu: Hafif kısa kurulma / hızlı; Ağır büyük kurulma, ağır devam (vuruş anı geç). Sayılar Temel ölçümüne göre
## (yumruk adımı ~0.3 sn, ağır vuruş ~0.6-0.9 sn).
## Saplamalar (tek el) kalça → göğüs dönüşüyle (rot): ölçülmüş sağ direkt gibi gövde 50-70° döner; dönmeyince kol tek başına uzanıp cansız görünüyordu (2026-12-06 kare kontrolü).
static func _spec(fam: String, st: String) -> Array:
	var T: float = {"hafif": 0.82, "orta": 1.0, "agir": 1.3}[st]
	var W: float = {"hafif": 0.7, "orta": 1.0, "agir": 1.45}[st]
	var two: bool = TWO.get(fam, false) or (fam == "ken" and st == "agir")
	if fam == "sopa":   # tek elli sopa: tek el kılıç teknikleri (Hafif / Ağır yalnız tempo ve kurulma)
		fam = "ken"
		st = "orta"
	var lm := "s" if two else ("b" if st != "hafif" else "g")
	var fin := {"knock": 12.0 if st != "hafif" else 7.0, "heavy": st == "agir", "launch": 3.0 if st == "agir" else 0.0}
	var t := func(l: float, h: float) -> Array: return [l * T, h * T]
	var mk := func(n: String, tm: Array, f: Array, h: Array, e: Array, o := {}) -> Dictionary:
		var d := {"n": n, "len": tm[0], "hit": tm[1], "f": f, "h": h, "e": e, "two": two, "lm": lm, "wind": W}
		d.merge(o, true)
		return d
	match fam:
		"ken":
			if st == "hafif":   # GYAKUTE (ters tutuş): yumruk önde gider, ağız arkadan sürünür — kısa menzil, bilek vuruşu
				return [
					mk.call("Gyaku Ichimonji", t.call(0.42, 0.17), _rv(L_SH, Vector3(-1, 0, 0)), _rv(MID_R, Vector3(-1, 0, 0.3)), _rv(R_OUT, Vector3(-1, 0, -0.3)), {"rot": -1.0, "step": 0.1}),
					mk.call("Gyaku Kaeshi", t.call(0.4, 0.15), _rv(R_OUT, Vector3(1, 0, 0)), _rv(KESA, Vector3(1, -0.2, 0.2)), _rv(MID_L, Vector3(1, -0.3, -0.2)), {"rot": 1.0, "step": 0.06}),
					mk.call("Gyaku Kiriage", t.call(0.46, 0.19), _rv(LO_R, Vector3(0, 1, 0)), _rv(UP_F, Vector3(0.3, 1, 0)), _rv(HI_L, Vector3(0.3, 1, -0.2)), {"rot": 1.0, "drop": 0.08, "lean": -4.0, "step": 0.05}),
					mk.call("Gyaku Otoshi", t.call(0.48, 0.22), _rv(OVER, Vector3(0, 1, -0.3)), _rv(HIGH_F, Vector3(0, -1, 0.3)), _rv(DOWN_F, Vector3(0, -1, 0)), {"rot": 0.0, "drop": 0.12, "lean": 20.0, "step": 0.14}),
					mk.call("Gyaku Senpū", t.call(0.6, 0.32), _rv(R_OUT, Vector3(1, 0, 0)), _rv(SPIN_H, Vector3(1, 0, 0)), _rv(SPIN_H, Vector3(1, 0, 0)), {"spin": 1.0, "drop": 0.06, "x": [0.44 * T]}),
					mk.call("Gyaku Ushiro-zuki", t.call(0.64, 0.3), _rv(L_SH, Vector3(-1, 0, 0)), _rv(THR, Vector3(-1, 0, 0)), _rv(R_OUT, Vector3(-1, 0, 0)), {"rot": -1.0, "step": 0.2, "lean": 16.0, "m": fin}),
				]
			if st == "agir":   # RYŌTE (iki elle): büyük kurulma, kalça sürüşü, ağırlık ağızla birlikte devam eder
				return [
					mk.call("Shōmen-uchi", t.call(0.6, 0.3), OVER, HIGH_F, DOWN_F, {"rot": 0.0, "step": 0.16, "drop": 0.08, "lean": 16.0}),
					mk.call("Kesa-giri", t.call(0.56, 0.27), HI_R, KESA, LO_L, {"rot": 1.0, "step": 0.12, "drop": 0.06}),
					mk.call("Gyaku-dō", t.call(0.56, 0.27), L_SH, MID_R, R_OUT, {"rot": -1.0, "step": 0.08, "drop": 0.05}),
					mk.call("Morote-zuki", t.call(0.52, 0.24), PULL, THR, THR, {"rot": 0.4, "step": 0.26, "lean": 14.0}),
					mk.call("Kiriage", t.call(0.56, 0.27), LO_R, UP_F, HI_L, {"rot": 1.0, "drop": 0.1, "lean": -4.0}),
					mk.call("Kaiten-giri", t.call(0.86, 0.44), CHEST, SPIN_H, SPIN_H, {"spin": 1.0, "drop": 0.1, "x": [0.58 * T], "m": fin}),
				]
			return [   # tek el (katate): direkt kesikler, saplama, dönerek bitiriş
				mk.call("Kesa-giri", t.call(0.46, 0.2), HI_R, KESA, LO_L, {"rot": 1.0, "step": 0.12}),
				mk.call("Gyaku-kesa", t.call(0.44, 0.19), L_SH, MID_R, R_OUT, {"rot": -1.0, "step": 0.06}),
				mk.call("Katate-zuki", t.call(0.42, 0.18), PULL, THR, THR, {"rot": 1.0, "step": 0.24, "lean": 14.0, "lm": "b"}),
				mk.call("Kiriage", t.call(0.46, 0.2), LO_R, UP_F, HI_L, {"rot": 1.0, "drop": 0.08, "lean": -3.0}),
				mk.call("Yoko-giri", t.call(0.62, 0.32), CHEST, SPIN_H, SPIN_H, {"spin": 1.0, "drop": 0.05, "x": [0.44 * T]}),
				mk.call("Karatake-wari", t.call(0.64, 0.32), OVER, HIGH_F, DOWN_F, {"rot": 0.0, "step": 0.18, "drop": 0.12, "lean": 20.0, "m": fin}),
			]
		"tan":
			if st == "hafif":
				return [
					mk.call("Gyaku Tsuki", t.call(0.34, 0.13), _rv(PULL, Vector3(0, 0, 1)), _rv(THR, Vector3(0, -0.3, 1)), _rv(THR, Vector3(0, -0.3, 1)), {"rot": 1.0, "step": 0.12, "lean": 10.0}),
					mk.call("Gyaku Hiki", t.call(0.36, 0.14), _rv(L_SH, Vector3(-1, 0, 0)), _rv(MID_R, Vector3(-1, 0, 0.3)), _rv(R_OUT, Vector3(-1, 0, 0)), {"rot": -1.0, "step": 0.05}),
					mk.call("Gyaku Kaeshi", t.call(0.36, 0.14), _rv(R_OUT, Vector3(1, 0, 0)), _rv(KESA, Vector3(1, -0.2, 0)), _rv(MID_L, Vector3(1, -0.3, 0)), {"rot": 1.0}),
					mk.call("Gyaku Otoshi", t.call(0.42, 0.19), _rv(OVER, Vector3(0, 1, 0)), _rv(HIGH_F, Vector3(0, -1, 0.3)), _rv(DOWN_F, Vector3(0, -1, 0)), {"rot": 0.0, "drop": 0.12, "lean": 18.0, "step": 0.12}),
					mk.call("Gyaku Kiriage", t.call(0.4, 0.16), _rv(LO_R, Vector3(0, 1, 0)), _rv(UP_F, Vector3(0, 1, 0)), _rv(HI_L, Vector3(0, 1, 0)), {"rot": 1.0, "drop": 0.07}),
					mk.call("Gyaku Senpū", t.call(0.56, 0.3), _rv(R_OUT, Vector3(1, 0, 0)), _rv(SPIN_H, Vector3(1, 0, 0)), _rv(SPIN_H, Vector3(1, 0, 0)), {"spin": 1.0, "drop": 0.06, "x": [0.4 * T], "m": fin}),
				]
			return [   # düz tutuş: kunai saplamaları + kısa kesikler
				mk.call("Kunai Tsuki", t.call(0.34, 0.13), PULL, THR, THR, {"rot": 1.0, "step": 0.16, "lean": 12.0, "lm": "p"}),
				mk.call("Kesa", t.call(0.36, 0.15), HI_R, KESA, LO_L, {"rot": 1.0, "step": 0.06}),
				mk.call("Gyaku-kesa", t.call(0.36, 0.15), L_SH, MID_R, R_OUT, {"rot": -1.0}),
				mk.call("Ge-dan Tsuki", t.call(0.38, 0.16), PULL, THR_LO, THR_LO, {"rot": 0.8, "step": 0.2, "drop": 0.14, "lean": 18.0}),
				mk.call("Kiriage", t.call(0.4, 0.17), LO_R, UP_F, HI_L, {"rot": 1.0, "drop": 0.07}),
				mk.call("Tobikomi-zuki", t.call(0.5, 0.24), PULL, THR, THR, {"rot": 1.0, "step": 0.34, "lean": 18.0, "drop": 0.06, "m": fin}),
			]
		"cift", "kol":   # iki el silahlı yumruk mekaniği: sol direkt, sağ direkt, sol kroşe, sağ aparkat, çift itme, dönerek ters yumruk
			var LJ := {"r": Vector3(0.12, 0.08, 1.0), "e": 0.98}
			var lo := {"lm": "g", "two": false}
			var sv := [
				mk.call("Hidari Tsuki" if fam == "cift" else "Kote Uchi", t.call(0.3, 0.11), _fw(PULL), _fw([Vector3(-0.1, 0.0, 1.0), 0.6, Vector3.ZERO]), _fw([Vector3(-0.1, 0.0, 1.0), 0.6, Vector3.ZERO]), {"rot": -1.0, "step": 0.1, "lh_hit": LJ}),
				mk.call("Migi Tsuki", t.call(0.34, 0.13), _fw(PULL), _fw(THR), _fw(THR), {"rot": 1.0, "step": 0.06, "lean": 10.0}),
				mk.call("Kagi Uchi", t.call(0.38, 0.15), _fw([Vector3(-0.1, -0.3, 0.9), 0.5, Vector3.ZERO]), _fw([Vector3(-0.15, 0.05, 1.0), 0.7, Vector3.ZERO]), _fw([Vector3(-0.15, 0.05, 1.0), 0.65, Vector3.ZERO]), {"rot": -1.0, "lh_hit": {"r": Vector3(-0.55, 0.12, 0.83), "e": 0.8}}),
				mk.call("Age Uchi", t.call(0.4, 0.16), _fw(LO_R), _fw([Vector3(0.05, 0.55, 0.84), 0.85, Vector3.ZERO]), _fw([Vector3(0.05, 0.75, 0.66), 0.8, Vector3.ZERO]), {"rot": 1.0, "drop": 0.08, "lean": -4.0}),
				mk.call("Morote Tsuki", t.call(0.42, 0.18), _fw(PULL), _fw(THR), _fw(THR), {"rot": 0.0, "step": 0.22, "lean": 14.0, "lh_hit": {"r": Vector3(-0.15, -0.1, 1.0), "e": 0.95}}),
				mk.call("Ura Senpū", t.call(0.56, 0.3), _fw(CHEST), _fw(SPIN_H), _fw(SPIN_H), {"spin": -1.0, "drop": 0.05, "x": [0.4 * T], "m": fin}),
			]
			for s in sv:
				s.merge(lo, false)
			if fam == "kol":   # kolluk: çekiç yumruk + dirsek (ağır ön kol) — ritim daha ağır
				sv[2]["n"] = "Tettsui"
				sv[2]["f"] = _fw(OVER)
				sv[2]["h"] = _fw(HIGH_F)
				sv[2]["e"] = _fw(DOWN_F)
				sv[2]["rot"] = 0.0
				sv[2]["drop"] = 0.1
				sv[2]["lean"] = 18.0
				sv[3]["n"] = "Hiji Ate"
				sv[3]["h"] = _fw([Vector3(0.55, 0.2, 0.8), 0.35, Vector3.ZERO])
				sv[3]["e"] = _fw([Vector3(0.7, 0.1, 0.6), 0.35, Vector3.ZERO])
			return sv
		"zincir":   # zincirli: sapla üstten kırbaç, yana savurma, yukarı fırlatma, dönerek savurma — kol büyük yay çizer
			return [
				mk.call("Uchi Muchi", t.call(0.5, 0.24), OVER, HIGH_F, DOWN_F, {"rot": 0.0, "step": 0.1, "lean": 14.0}),
				mk.call("Yoko Muchi", t.call(0.5, 0.24), HI_R, KESA, LO_L, {"rot": 1.0, "step": 0.06}),
				mk.call("Kaeshi Muchi", t.call(0.48, 0.22), L_SH, MID_R, R_OUT, {"rot": -1.0}),
				mk.call("Nage-uchi", t.call(0.5, 0.22), PULL, THR, THR, {"rot": 1.0, "step": 0.2, "lean": 12.0, "lm": "p"}),
				mk.call("Kiriage Muchi", t.call(0.5, 0.24), LO_R, UP_F, HI_L, {"rot": 1.0, "drop": 0.08}),
				mk.call("Kaiten Fundo", t.call(0.7, 0.36), CHEST, SPIN_H, SPIN_H, {"spin": 1.0, "drop": 0.06, "x": [0.5 * T], "xr": 2.8, "m": fin}),
			]
		"yelpaze":   # yelpaze: geniş yatay süpürüşler (iki yöne), yükselten savuruş, kenarla saplama, dönerek açılış
			return [
				mk.call("Yoko Harai", t.call(0.5, 0.24), HI_R, KESA, LO_L, {"rot": 1.0, "step": 0.08, "lm": "b"}),
				mk.call("Kaeshi Harai", t.call(0.5, 0.24), L_SH, MID_R, R_OUT, {"rot": -1.0, "lm": "b"}),
				mk.call("Ōgi Tsuki", t.call(0.44, 0.2), PULL, THR, THR, {"rot": 0.8, "step": 0.18, "lean": 12.0}),
				mk.call("Makiage", t.call(0.52, 0.24), LO_R, UP_F, HI_L, {"rot": 1.0, "drop": 0.1, "lean": -6.0}),
				mk.call("Otoshi", t.call(0.56, 0.28), OVER, HIGH_F, DOWN_F, {"rot": 0.0, "step": 0.12, "drop": 0.1, "lean": 18.0}),
				mk.call("Senpū Ōgi", t.call(0.72, 0.38), CHEST, SPIN_H, SPIN_H, {"spin": 1.0, "drop": 0.06, "x": [0.52 * T], "xr": 3.0, "m": fin}),
			]
		"agir", "dev":   # ağır: geri çek -> dur -> hızlı vur -> ağırlıkla devam -> yavaş topla
			var hv := {"tc": 0.7}
			var sv2 := [
				mk.call("Kabuto-wari", t.call(0.78, 0.4), OVER, HIGH_F, DOWN_F, {"rot": 0.0, "step": 0.18, "drop": 0.12, "lean": 22.0}),
				mk.call("Kesa-giri", t.call(0.72, 0.36), HI_R, KESA, LO_L, {"rot": 1.0, "step": 0.12, "drop": 0.08}),
				mk.call("Gyaku-dō", t.call(0.72, 0.36), L_SH, MID_R, R_OUT, {"rot": -1.0, "step": 0.06, "drop": 0.06}),
				mk.call("Tsuki-dashi", t.call(0.6, 0.3), PULL, THR, THR, {"rot": 0.5, "step": 0.26, "lean": 14.0}),
				mk.call("Kiri-age", t.call(0.72, 0.36), LO_R, UP_F, HI_L, {"rot": 1.0, "drop": 0.12, "lean": -6.0}),
				mk.call("Daisenpū", t.call(1.0, 0.52), CHEST, SPIN_H, SPIN_H, {"spin": 1.0, "drop": 0.12, "x": [0.7 * T], "xr": 2.8, "m": fin}),
			]
			for s in sv2:
				s.merge(hv, false)
			return sv2
		"asa":   # bōjutsu: iki uçla vurur — saplama, üst vuruş, alt süpürme (yere serer), arka uçla ters vuruş, dönerek savurma
			var BUTT := [Vector3(-0.5, -0.3, 0.8), 0.8, Vector3(0.7, -0.3, 0.65)]   # sap sol öne çapraz: arka uç rakibe savrulur, sap göğsün önünden geçer
			return [
				mk.call("Tsuki", t.call(0.44, 0.19), PULL, THR, THR, {"rot": 0.5, "step": 0.22, "lean": 12.0}),
				mk.call("Shōmen-uchi", t.call(0.5, 0.24), OVER, HIGH_F, DOWN_F, {"rot": 0.0, "step": 0.1, "drop": 0.06, "lean": 16.0}),
				mk.call("Ashi-barai", t.call(0.54, 0.26), HI_R, [Vector3(0.1, -0.6, 0.8), 0.95, Vector3(0.55, -0.55, 0.63)], LO_L, {"rot": 1.0, "drop": 0.2, "lean": 18.0, "m": {"down": true, "launch": 2.5}}),
				mk.call("Kaeshi-uchi", t.call(0.48, 0.22), L_SH, BUTT, R_OUT, {"rot": -1.0, "step": 0.06}),
				mk.call("Kiriage", t.call(0.5, 0.24), LO_R, UP_F, HI_L, {"rot": 1.0, "drop": 0.08}),
				mk.call("Senpū-bō", t.call(0.76, 0.4), CHEST, SPIN_H, SPIN_H, {"spin": 1.0, "drop": 0.08, "x": [0.56 * T], "xr": 2.8, "m": fin}),
			]
	return []


## Adımın sayı değiştiricileri (KeyedCombos.mods): bitirişte savurma / yere serme; "lh_hit" sol yumruk vuruşu
static func mods(id: String, i: int) -> Dictionary:
	var p := parse(id)
	var cs := combo(p[0], p[1], p[2])
	if cs.is_empty():
		return {}
	return cs[i % cs.size()].get("mods", {})


# ===================================================================== eski kombonun çevrilmesi (Orta duruş = silahın kendi kombosu)
## Eski anahtar: {crouch, hips_yaw, spine, blade, b: {kemik: model yönü}} (SamehadaAnim._k). Aynı koreografi gövde mekaniğine çevrilir:
## el konumu üst kol + ön kol yönlerinden (omuzdan yön + uzanma), dirsek ipucu üst kolun sapmasından, ayaklar bacak yönlerinden
## (kalça ekleminden ileri kinematik; alçak ayak yere basar, öteki yerden yüksekliğini korur), kalça çöküşü bacak boyundan, göğüs /
## kalça dönüşü gövde dönüşünden (göğüs önde, kalça %60), ağız yönü aynen. Basan ayak kilitli (kaymaz), göğüs / eğilme yaylı izler.
const UL := 0.43
const LL := 0.42
const HIPW := 0.085
const ARM_A := 0.27
const ARM_B := 0.26


static func convert(id: String, src: Array) -> Array:
	var k := "v_" + id
	if _c.has(k):
		return _c[k]
	var out := []
	for st in src:
		if st.get("bm", false) or not (st.get("keys", []) as Array).size() > 0 or not (st["keys"][0] as Dictionary).has("b"):
			out.append(st)   # zaten gövde mekaniği / tanınmayan biçim
			continue
		var o: Dictionary = st.duplicate()
		var ks := []
		for q in st["keys"]:
			ks.append(_conv_key(q))
		_drive(ks, float(st["hit"]))
		o["keys"] = ks
		o["bm"] = true
		out.append(o)
	_c[k] = out
	return out


static func _conv_key(q: Dictionary) -> Dictionary:
	# gövde en çok 90° burulur: eski kombolardaki yarım / tam tur dönüşler (sırt rakibe) yok (2026-12-06 kullanıcı "gövde 360 dönüyor anlamsızca");
	# kollar da aynı (kırpılmış) açıyla döner, savuruş yönü korunur
	var yaw := clampf(float(q.get("hips_yaw", 0.0)), -90.0, 90.0)
	var spin := Basis(Vector3.UP, deg_to_rad(yaw)) if absf(yaw) > 60.0 else Basis.IDENTITY
	var bb: Dictionary = q.get("b", {})
	var o := {"t": float(q["t"]), "fl": true}
	# gövde: göğüs dönüşü = eski gövde dönüşü (savuruş göğüsten), kalça önden %60; duruştaki sağ dönüklük (-30) eklenir
	o["cy"] = yaw - 30.0
	o["hy"] = yaw * 0.6 - 26.0
	o["ln"] = float(q.get("spine", 8.0))
	var bl: Vector3 = q.get("blade", Vector3(0, 0.3, 1))
	o["bl"] = (spin * bl).normalized()
	o["rl"] = clampf(-o["bl"].x * 8.0, -10.0, 10.0)
	o["hdy"] = clampf(-2.0, o["cy"] - 80.0, o["cy"] + 80.0)
	if q.has("roll"):
		o["roll"] = q["roll"]
	# kollar: omuzdan el yönü + uzanma
	for side in ["Right", "Left"]:
		var p := "r" if side == "Right" else "l"
		if not (bb.has(side + "UpperArm") and bb.has(side + "LowerArm")):
			continue
		var u: Vector3 = spin * (bb[side + "UpperArm"] as Vector3).normalized()
		var l: Vector3 = spin * (bb[side + "LowerArm"] as Vector3).normalized()
		var v := u * ARM_A + l * ARM_B
		var hd := {"r": v.normalized(), "e": clampf(v.length() / (ARM_A + ARM_B), 0.25, 0.99)}
		var el := u - v.normalized() * u.dot(v.normalized())
		if el.length() > 0.08:
			hd["em"] = el.normalized()
		o[p + "h"] = hd
	# bacaklar: kalça ekleminden ayak bileği (ileri kinematik)
	var fk := {}
	for side in ["Left", "Right"]:
		var sx := HIPW if side == "Left" else -HIPW
		var uu: Vector3 = bb.get(side + "UpperLeg", Vector3(0, -1, 0))
		var lw: Vector3 = bb.get(side + "LowerLeg", Vector3(0, -1, 0))
		uu = (spin * uu).normalized()
		lw = (spin * lw).normalized()
		fk[side] = Vector3(sx, 0, 0) + uu * UL + lw * LL
	# havadaki ayak yalnız diz öne-yukarı kalkmışsa (adım / tekme); geriye / yana uzanan bacak yere basar (eskiden arka bacak havada kalıyordu)
	var up := {}
	var ext := 9.0
	for side in ["Left", "Right"]:
		var ud: Vector3 = (spin * (bb.get(side + "UpperLeg", Vector3(0, -1, 0)) as Vector3)).normalized()
		up[side] = ud.y > -0.6 and ud.z > 0.55
		if not up[side]:
			ext = minf(ext, -(fk[side] as Vector3).y)
	if ext > 8.0:
		ext = -minf(fk["Left"].y, fk["Right"].y)
	var low: float = -ext
	o["hip"] = Vector3(0.0, clampf(ext - (UL + LL), -0.45, 0.02), 0.0)   # kalça, basan bacakların en kısa dikey uzanımına iner
	for side in ["Left", "Right"]:
		var p := "l" if side == "Left" else "r"
		var a: Vector3 = fk[side]
		o[p + "f"] = Vector3(a.x, clampf(a.y - low, 0.0, 0.6) if up[side] else 0.0, a.z)
		var fd: Vector3 = bb.get(side + "Foot", Vector3(0, -0.45, 0.9))
		fd = (spin * fd).normalized()
		o[p + "fy"] = clampf(rad_to_deg(atan2(fd.x, fd.z)), -60.0, 60.0) + (yaw if absf(yaw) > 60.0 else 0.0)
		o[p + "fh"] = clampf(-rad_to_deg(asin(clampf(fd.y, -1.0, 1.0))) - 27.0, 0.0, 40.0) if a.y - low < 0.02 else 0.0
	return o


## Kinetik zincir: vuruştan önceki anahtarda ağırlık geride (kalça 4 cm geri), vuruş anında kalça öne (8 cm) ve arka topuk kalkar —
## eski kombo yalnız kolla vuruyordu ("yalnız uzuvlar oynuyor"); şimdi vuruş gövdeden gelir
static func _drive(ks: Array, hit: float) -> void:
	var hi := 0
	var best := 1e9
	for i in ks.size():
		var d := absf(float(ks[i]["t"]) - hit)
		if d < best:
			best = d
			hi = i
	if hi > 0:
		var pre: Dictionary = ks[hi - 1]
		pre["hip"] = (pre["hip"] as Vector3) + Vector3(0, 0, -0.04)
	var hk: Dictionary = ks[hi]
	hk["hip"] = (hk["hip"] as Vector3) + Vector3(0, 0, 0.08)
	var back := "r" if (hk.get("rf", Vector3.ZERO) as Vector3).z < (hk.get("lf", Vector3.ZERO) as Vector3).z else "l"
	if float((hk.get(back + "f", Vector3.ZERO) as Vector3).y) < 0.02:
		hk[back + "fh"] = maxf(float(hk.get(back + "fh", 0.0)), 28.0)
