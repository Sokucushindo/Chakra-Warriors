extends RefCounted
## Sokak yemekleri (2026-12-05 kullanıcı: "her köye kendi özgü yemeği olsun", "satılan şeylere yeme animasyonu"):
## köy -> tezgâh türleri, yemek verisi (ad romaji, açıklama, fiyat), elde / tezgâhta görünen 3B model parçaları.
## Model yerel çerçevesi: tutuş noktası (0,0,0) yumruğun ortası; +y çubuk / yemek boyunca (ağza giden yön), +z karaktere değil dışa.
## mode: stick = çubukta (üstteki parça önce yenir), hand = elde tek parça (her lokmada küçülür), cup = sol elde kap, sağ el parçayı ağza götürür.
## Tezgâhtaki görünüm (disp) world/street_stalls.gd'de.

const BAMBOO := Color(0.86, 0.74, 0.5)
const CHAR := Color(0.2, 0.13, 0.08)

## köy -> tezgâh dizisi (yemek id ya da el sanatı "craft"); tezgâh sırası idx % size
const VILLAGE := {
	"konoha": ["ringo_ame", "yakizakana", "hanami_dango"],
	"suna": ["gyutan_kushi", "yaki_guri", "sunagimo_kushi", "craft"],
	"kiri": ["ika_yaki", "ayu_shioyaki", "takoyaki", "craft"],
	"kumo": ["nikuman", "yaki_imo", "bo_ame", "craft"],
	"iwa": ["gohei_mochi", "yaki_tomorokoshi", "senbei", "craft"],
	"kusa": ["kusa_mochi"], "taki": ["warabi_mochi"], "yu": ["onsen_manju"], "shimo": ["oden"],
	"tani": ["onigiri"], "ame": ["taiyaki"], "oto": ["kushikatsu"],
}

## id -> ad (romaji), açıklama, fiyat, mode, lokma, tezgâh görünümü
const FOODS := {
	"hanami_dango": ["Hanami Dango", "Pembe, beyaz, yeşil üç pirinç topu tek çubukta.", 15, "stick", 3, "upright"],
	"ringo_ame": ["Ringo-ame", "Kırmızı şeker kaplı elma, çubukta. Festivallerin vazgeçilmezi.", 15, "stick", 3, "upright"],
	"yakizakana": ["Yaki-zakana", "Közde tuzla pişmiş bütün balık, çubukta.", 20, "stick", 4, "robata"],
	"gyutan_kushi": ["Gyūtan Kushi", "Tuzla közlenmiş dana dili şiş. Kazekage Gaara'nın en sevdiği yemek.", 25, "stick", 3, "grill"],
	"yaki_guri": ["Yaki-guri", "Sıcak taş tavada kavrulmuş kestane, kâğıt külahta. Temari'nin sevdiği.", 15, "cup", 4, "pan"],
	"sunagimo_kushi": ["Sunagimo Kushi", "Çöl baharatlı közlenmiş taşlık şiş.", 20, "stick", 4, "grill"],
	"ika_yaki": ["Ika-yaki", "Soya sosuyla ızgarada pişmiş bütün kalamar, çubukta.", 20, "stick", 3, "grill"],
	"ayu_shioyaki": ["Ayu Shioyaki", "Ateşin çevresine dikilip tuzla pişen tatlı su balığı.", 20, "stick", 4, "robata"],
	"takoyaki": ["Takoyaki", "Ahtapotlu hamur topları, sos ve pul balıkla, kayıkta.", 20, "cup", 4, "plate"],
	"nikuman": ["Nikuman", "Bambu buharlıkta pişmiş etli beyaz çörek. Soğuk dağda içi ısıtır.", 15, "hand", 3, "steamer"],
	"yaki_imo": ["Yaki-imo", "Sıcak taşlar arasında közlenmiş tatlı patates, kâğıda sarılı.", 15, "hand", 4, "roaster"],
	"bo_ame": ["Bō-ame", "Çubuklu yuvarlak şeker. Omoi'nin ağzından düşürmediği cinsten.", 5, "stick", 4, "upright"],
	"gohei_mochi": ["Gohei-mochi", "Yassı çubuğa sıvanmış pirinç, ceviz-miso sosuyla közde.", 20, "stick", 3, "grill"],
	"yaki_tomorokoshi": ["Yaki-tōmorokoshi", "Soya sosuyla közlenmiş mısır koçanı.", 15, "stick", 4, "grill"],
	"senbei": ["Senbei", "Soya sırlı, nori sarılı çıtır pirinç krakeri.", 10, "hand", 3, "jar"],
	"kusa_mochi": ["Kusa-mochi", "Yabani pelin otuyla yoğrulmuş yeşil mochi, içi kırmızı fasulye. Çimen Ülkesinin tadı.", 15, "hand", 3, "tray"],
	"warabi_mochi": ["Warabi-mochi", "Şelale suyunda soğutulmuş titrek mochi küpleri, kinako tozuyla.", 15, "cup", 4, "tray"],
	"onsen_manju": ["Onsen Manjū", "Kaplıca buharında pişen kahverengi tatlı çörek.", 10, "hand", 3, "steamer"],
	"oden": ["Oden", "Kaynar et suyunda pişmiş turp, yumurta ve konnyaku, çubukta.", 20, "stick", 3, "pot"],
	"onigiri": ["Onigiri", "Nori sarılı üçgen pirinç topu, içi tuzlu erik.", 10, "hand", 3, "tray"],
	"taiyaki": ["Taiyaki", "Balık kalıbında pişmiş, içi tatlı fasulyeli gözleme.", 15, "hand", 3, "mold"],
	"kushikatsu": ["Kushikatsu", "Kızgın yağda kızartılmış pane et ve sebze şişi.", 20, "stick", 3, "pot"],
}


static func food_at(vid: String, idx: int) -> String:
	var l: Array = VILLAGE.get(vid, VILLAGE["tani"])
	return String(l[idx % l.size()])


static func info(id: String) -> Array:
	return FOODS.get(id, FOODS["onigiri"])


## Parçalar: {"base": [prim...], "pieces": [[prim...], ...] (yenme sırası), "pick": [prim...] (cup: sağ eldeki çöp)}
## prim = [tür, konum, boyut, renk, dönüş (derece)]
static func parts(id: String) -> Dictionary:
	var B := []
	var P := []
	var pick := []
	var caps := {}   # parça -> ısırık yüzü (yalnız o parça en üstte kalınca görünür)
	match id:
		"hanami_dango":
			B.append(["cyl", Vector3(0, 0.1, 0), Vector3(0.012, 0.36, 0.012), BAMBOO, Vector3.ZERO])
			for k in 3:   # üstte pembe, ortada beyaz, altta yeşil
				var c: Color = [Color(1.0, 0.68, 0.74), Color(0.97, 0.95, 0.9), Color(0.55, 0.78, 0.42)][k]
				P.append([["sphere", Vector3(0, 0.25 - k * 0.058, 0), Vector3(0.06, 0.056, 0.06), c, Vector3.ZERO]])
		"ringo_ame":
			B.append(["cyl", Vector3(0, 0.08, 0), Vector3(0.012, 0.3, 0.012), BAMBOO, Vector3.ZERO])
			var r := Color(0.82, 0.08, 0.1)
			P.append([["sphere", Vector3(0, 0.27, 0), Vector3(0.085, 0.05, 0.085), r, Vector3.ZERO], ["cyl", Vector3(0.006, 0.3, 0), Vector3(0.006, 0.025, 0.006), Color(0.35, 0.22, 0.1), Vector3(0, 0, 15)]])
			P.append([["sphere", Vector3(0, 0.235, 0), Vector3(0.09, 0.05, 0.09), r.lightened(0.08), Vector3.ZERO]])
			P.append([["sphere", Vector3(0, 0.205, 0), Vector3(0.08, 0.045, 0.08), r.darkened(0.08), Vector3.ZERO], ["cyl", Vector3(0, 0.19, 0), Vector3(0.1, 0.008, 0.1), Color(0.9, 0.2, 0.15, 1), Vector3.ZERO]])
		"yakizakana", "ayu_shioyaki":
			var fc := Color(0.62, 0.58, 0.5) if id == "yakizakana" else Color(0.55, 0.6, 0.52)
			B.append(["cyl", Vector3(0, 0.12, 0), Vector3(0.01, 0.46, 0.01), BAMBOO, Vector3.ZERO])
			var wv := 0.0 if id == "yakizakana" else 0.012   # ayu: ateşte kıvrılmış (yüzüyormuş gibi) gövde
			P.append([["sphere", Vector3(0, 0.33, 0), Vector3(0.035, 0.07, 0.028), fc.darkened(0.25), Vector3.ZERO], ["sphere", Vector3(0.012, 0.345, 0.013), Vector3(0.008, 0.008, 0.008), Color(0.95, 0.95, 0.9), Vector3.ZERO]])
			P.append([["sphere", Vector3(wv, 0.27, 0), Vector3(0.042, 0.08, 0.03), fc, Vector3(0, 0, -wv * 600.0)], ["box", Vector3(wv, 0.27, -0.014), Vector3(0.004, 0.06, 0.012), CHAR, Vector3.ZERO]])
			P.append([["sphere", Vector3(-wv, 0.2, 0), Vector3(0.038, 0.075, 0.028), fc.lightened(0.05), Vector3(0, 0, wv * 600.0)]])
			P.append([["sphere", Vector3(0, 0.145, 0), Vector3(0.028, 0.05, 0.022), fc, Vector3.ZERO], ["sphere", Vector3(0, 0.11, 0), Vector3(0.05, 0.03, 0.008), Color(0.92, 0.9, 0.86), Vector3.ZERO]])   # kuyruk tuzlu (beyaz)
		"gyutan_kushi", "sunagimo_kushi", "kushikatsu":
			B.append(["cyl", Vector3(0, 0.1, 0), Vector3(0.008, 0.34, 0.008), BAMBOO, Vector3.ZERO])
			var n := 3 if id != "sunagimo_kushi" else 4
			for k in n:
				var y := 0.245 - k * (0.05 if n == 4 else 0.058)
				match id:
					"gyutan_kushi":   # yassı pembe-kahve dil dilimleri, kenarı közlenmiş
						P.append([["sphere", Vector3(0, y, 0), Vector3(0.075, 0.05, 0.014), Color(0.72, 0.5, 0.42), Vector3(0, 20.0 * k, 0)], ["sphere", Vector3(0.02, y + 0.01, 0.006), Vector3(0.02, 0.015, 0.006), CHAR, Vector3.ZERO]])
					"sunagimo_kushi":
						P.append([["sphere", Vector3(0, y, 0), Vector3(0.042, 0.036, 0.036), Color(0.45, 0.26, 0.16), Vector3(0, 0, 30.0 * k)], ["sphere", Vector3(0.012, y, 0.012), Vector3(0.02, 0.02, 0.02), Color(0.78, 0.42, 0.15), Vector3.ZERO]])
					_:   # kushikatsu: altın pane kaplı parçalar
						P.append([["box", Vector3(0, y, 0), Vector3(0.05, 0.048, 0.032), Color(0.85, 0.6, 0.25), Vector3(0, 15.0 * k, 0)], ["sphere", Vector3(0, y + 0.02, 0.012), Vector3(0.03, 0.012, 0.012), Color(0.45, 0.22, 0.12), Vector3.ZERO]])
		"ika_yaki":
			B.append(["cyl", Vector3(0, 0.1, 0), Vector3(0.01, 0.4, 0.01), BAMBOO, Vector3.ZERO])
			var sq := Color(0.78, 0.45, 0.22)
			P.append([["sphere", Vector3(0, 0.34, 0), Vector3(0.07, 0.11, 0.024), sq, Vector3.ZERO], ["sphere", Vector3(0, 0.395, 0), Vector3(0.1, 0.03, 0.012), sq.darkened(0.15), Vector3.ZERO]])
			P.append([["sphere", Vector3(0, 0.255, 0), Vector3(0.065, 0.09, 0.026), sq.darkened(0.06), Vector3.ZERO], ["box", Vector3(0, 0.26, -0.014), Vector3(0.05, 0.004, 0.004), CHAR, Vector3.ZERO]])
			var tn := []
			for k in 6:   # dokunaçlar aşağı sarkar, uçları kıvrık
				tn.append(["box", Vector3(-0.028 + k * 0.011, 0.17, 0), Vector3(0.007, 0.09, 0.007), sq.lightened(0.05), Vector3(0, 0, -12.0 + k * 5.0)])
			P.append(tn)
		"gohei_mochi":
			B.append(["box", Vector3(0, 0.07, 0), Vector3(0.022, 0.26, 0.006), BAMBOO, Vector3.ZERO])
			var rc := Color(0.93, 0.9, 0.82)
			var ms := Color(0.48, 0.28, 0.14)
			for k in 3:
				var y := 0.28 - k * 0.055
				P.append([["sphere", Vector3(0, y, 0), Vector3(0.075, 0.07, 0.022), rc, Vector3.ZERO], ["sphere", Vector3(0, y, 0.008), Vector3(0.068, 0.062, 0.012), ms, Vector3.ZERO]])
		"yaki_tomorokoshi":
			B.append(["cyl", Vector3(0, 0.05, 0), Vector3(0.012, 0.14, 0.012), BAMBOO, Vector3.ZERO])
			for k in 4:
				var y := 0.31 - k * 0.048
				P.append([["cyl", Vector3(0, y, 0), Vector3(0.055 - (0.012 if k == 0 else 0.0), 0.047, 0.055 - (0.012 if k == 0 else 0.0)), Color(0.95, 0.78, 0.25), Vector3.ZERO, 10],
					["torus", Vector3(0, y + 0.01, 0), Vector3(0.056, 0.2, 0.056), Color(0.55, 0.32, 0.12), Vector3.ZERO]])
		"bo_ame":
			B.append(["cyl", Vector3(0, 0.07, 0), Vector3(0.007, 0.22, 0.007), Color(0.96, 0.95, 0.92), Vector3.ZERO])
			P.append([["sphere", Vector3(0, 0.205, 0), Vector3(0.05, 0.05, 0.05), Color(0.95, 0.35, 0.45), Vector3.ZERO], ["torus", Vector3(0, 0.205, 0), Vector3(0.052, 0.3, 0.052), Color(1.0, 0.95, 0.95), Vector3(30, 0, 20)]])
		"oden":
			B.append(["cyl", Vector3(0, 0.1, 0), Vector3(0.008, 0.36, 0.008), BAMBOO, Vector3.ZERO])
			P.append([["prism", Vector3(0, 0.27, 0), Vector3(0.07, 0.06, 0.02), Color(0.45, 0.42, 0.4), Vector3(0, 0, 180)]])   # konnyaku üçgeni
			P.append([["sphere", Vector3(0, 0.205, 0), Vector3(0.042, 0.055, 0.042), Color(0.85, 0.7, 0.45), Vector3.ZERO]])  # et suyunda yumurta
			P.append([["cyl", Vector3(0, 0.14, 0), Vector3(0.065, 0.045, 0.065), Color(0.9, 0.78, 0.55), Vector3.ZERO, 12]])  # turp dilimi
		"nikuman", "onsen_manju":
			var bc := Color(0.97, 0.96, 0.92) if id == "nikuman" else Color(0.62, 0.4, 0.22)
			for k in 3:
				P.append([["sphere", Vector3(0, 0.035 + (2 - k) * 0.03, 0), Vector3(0.1, 0.045, 0.1) if k != 1 else Vector3(0.11, 0.045, 0.11), bc.darkened(0.03 * k), Vector3.ZERO]])
			P[0].append(["torus", Vector3(0, 0.1, 0), Vector3(0.03, 0.5, 0.03), bc.darkened(0.12), Vector3.ZERO])   # üst kıvrım / damga
			if id == "onsen_manju":
				P[0].append(["cyl", Vector3(0, 0.1, 0), Vector3(0.026, 0.004, 0.026), Color(0.35, 0.2, 0.1), Vector3.ZERO])
		"yaki_imo":
			B.append(["cyl", Vector3(0, 0.03, 0), Vector3(0.07, 0.11, 0.07), Color(0.88, 0.84, 0.74), Vector3.ZERO, 10])   # kâğıt sargı
			for k in 4:   # üst üste binen parçalar (dikiş görünmesin), uçlar incelir; ısırılan uçta altın iç (caps)
				var y := 0.2 - k * 0.04
				var w: float = [0.05, 0.062, 0.064, 0.058][k]
				P.append([["sphere", Vector3(0, y, 0), Vector3(w, 0.075, w), Color(0.55, 0.2, 0.25).darkened(0.03 * (k % 2)), Vector3.ZERO]])
				caps[k] = [["cyl", Vector3(0, y + 0.03, 0), Vector3(w * 0.85, 0.008, w * 0.85), Color(0.98, 0.8, 0.3), Vector3.ZERO, 10]]
		"senbei", "taiyaki", "kusa_mochi", "onigiri":
			for k in 3:
				var y := 0.13 - k * 0.04
				match id:
					"senbei":
						P.append([["cyl", Vector3(0, y, 0), Vector3(0.11 - k * 0.0, 0.04, 0.012), Color(0.72, 0.48, 0.24), Vector3(90, 0, 0), 12], ["box", Vector3(0, y, 0.007), Vector3(0.03, 0.04, 0.003), Color(0.08, 0.14, 0.08), Vector3.ZERO]])
					"taiyaki":   # balık: baş yukarıda (ağız tarafı), pullu yüzey çizgileri
						var tc := Color(0.78, 0.5, 0.22)
						P.append([["sphere", Vector3(0, y, 0), Vector3(0.07, 0.05, 0.022), tc, Vector3.ZERO], ["box", Vector3(0, y, 0.011), Vector3(0.045, 0.004, 0.002), tc.darkened(0.3), Vector3.ZERO]])
						if k == 2:
							P[2].append(["prism", Vector3(0, y - 0.04, 0), Vector3(0.06, 0.04, 0.012), tc, Vector3(0, 0, 0)])
					"kusa_mochi":
						P.append([["sphere", Vector3(0, y, 0), Vector3(0.075, 0.045, 0.05), Color(0.42, 0.58, 0.3), Vector3.ZERO]])
						if k == 1:
							P[1].append(["sphere", Vector3(0, y, 0.012), Vector3(0.04, 0.025, 0.03), Color(0.36, 0.14, 0.12), Vector3.ZERO])   # kırmızı fasulye içi
					_:   # onigiri: üçgen, altta nori
						P.append([["prism", Vector3(0, y, 0), Vector3(0.09 - (2 - k) * 0.02, 0.042, 0.035), Color(0.97, 0.97, 0.94), Vector3.ZERO]])
						if k == 2:
							P[2].append(["box", Vector3(0, y - 0.005, 0), Vector3(0.05, 0.04, 0.037), Color(0.06, 0.1, 0.07), Vector3.ZERO])
		"yaki_guri", "takoyaki", "warabi_mochi":
			# kap sol elde (kap ağzı yukarı); parçalar kabın içinde
			match id:
				"yaki_guri":
					B.append(["cone", Vector3(0, 0.0, 0), Vector3(0.11, 0.16, 0.11), Color(0.9, 0.86, 0.74), Vector3(180, 0, 0), 10])
					for k in 4:
						P.append([["sphere", Vector3(-0.022 + (k % 2) * 0.044, 0.062 + (k / 2) * 0.022, -0.014 + (k / 2) * 0.026), Vector3(0.036, 0.03, 0.034), Color(0.36, 0.2, 0.12), Vector3.ZERO],
							["sphere", Vector3(-0.022 + (k % 2) * 0.044, 0.077 + (k / 2) * 0.022, -0.014 + (k / 2) * 0.026), Vector3(0.02, 0.008, 0.02), Color(0.92, 0.78, 0.45), Vector3.ZERO]])
				"takoyaki":
					B.append(["box", Vector3(0, 0.0, 0), Vector3(0.16, 0.012, 0.1), Color(0.8, 0.68, 0.48), Vector3.ZERO])
					for s in [-1.0, 1.0]:
						B.append(["box", Vector3(s * 0.08, 0.014, 0), Vector3(0.006, 0.03, 0.1), Color(0.8, 0.68, 0.48), Vector3(0, 0, -s * 30.0)])
					for k in 4:
						var px := -0.054 + k * 0.036
						P.append([["sphere", Vector3(px, 0.03, 0), Vector3(0.036, 0.034, 0.036), Color(0.72, 0.45, 0.2), Vector3.ZERO],
							["sphere", Vector3(px, 0.044, 0), Vector3(0.03, 0.01, 0.03), Color(0.25, 0.12, 0.06), Vector3.ZERO],
							["box", Vector3(px + 0.005, 0.05, 0.004), Vector3(0.008, 0.002, 0.008), Color(0.3, 0.55, 0.2), Vector3(0, 40, 0)]])
					pick.append(["cyl", Vector3(0, 0.05, 0), Vector3(0.004, 0.12, 0.004), BAMBOO, Vector3.ZERO])
				_:
					B.append(["box", Vector3(0, 0.0, 0), Vector3(0.14, 0.012, 0.1), Color(0.45, 0.62, 0.35), Vector3.ZERO])   # bambu yaprağı tabak
					for k in 4:
						var px := -0.045 + (k % 2) * 0.05
						var pz := -0.02 + (k / 2) * 0.04
						P.append([["box", Vector3(px, 0.026, pz), Vector3(0.036, 0.034, 0.036), Color(0.82, 0.72, 0.5), Vector3(0, k * 17.0, 0)]])
					pick.append(["cyl", Vector3(0, 0.05, 0), Vector3(0.004, 0.12, 0.004), BAMBOO, Vector3.ZERO])
	return {"base": B, "pieces": P, "pick": pick, "caps": caps}


## Bütün yemeği (taban + tüm parçalar) bir MB'ye ekle: xf = tutuş çerçevesi (dünya). Tezgâh vitrini ve elde aynı model.
static func add_item(mb: MB, xf: Transform3D, id: String, scale := 1.0) -> void:
	var d := parts(id)
	var all: Array = (d["base"] as Array).duplicate()
	for pc in d["pieces"]:
		all.append_array(pc)
	for pr in all:
		add_prim(mb, xf, pr, scale)


static func add_prim(mb: MB, xf: Transform3D, pr: Array, scale := 1.0) -> void:
	var r: Vector3 = pr[4]
	var bas := xf.basis * Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z))) * Basis.from_scale((pr[2] as Vector3) * scale)
	mb.add_xf(String(pr[0]), Transform3D(bas, xf * ((pr[1] as Vector3) * scale)), pr[3], int(pr[5]) if pr.size() > 5 else 8)


## Parça grubunun en üst noktası (y, yerel): ağza değecek uç
static func top_of(prims: Array) -> float:
	var t := -1.0
	for pr in prims:
		t = maxf(t, (pr[1] as Vector3).y + (pr[2] as Vector3).y * 0.5)
	return t
