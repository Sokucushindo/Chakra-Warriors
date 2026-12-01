extends RefCounted
## Kusanagi Tarzı Chokutō (Sasuke'nin savaş sonrası kılıcı): tek el, uzun düz ninjatō, kın belin arkasında yatay.
## Kaynak: refs/chokuto (Sasuke vs Urashiki: havada uzanan saplama; Sasukes_Secret_Weapon: pelerin altından çekiş; mor
## Chidori akışı). Kaynaksız aralar "kendine anlat" yöntemiyle: her hamle kurulma (geri çekiş, ağırlık arkada) -> adım ->
## ağız ÖNDE kesik -> devam -> toparlanma. Kusanagi kombosundan ayrı: ters yatay çekiş, omuzdan çapraz, uçarak saplama,
## alçak çift süpürme, mor şimşekli yarma. Etkiler KeyedCombos (oyuncu + düşman aynı).

const K = preload("res://scripts/combat/kusanagi_anim.gd")
const S = preload("res://scripts/combat/samehada_anim.gd")

# sağ kol (iskelet uzayı: +Z ön, +X karakterin solu, +Y yukarı)
const R_READY := {"RightUpperArm": Vector3(-0.2, -0.85, 0.45), "RightLowerArm": Vector3(0.2, -0.3, 0.93)}
const R_DRAW := {"RightUpperArm": Vector3(0.35, -0.85, 0.35), "RightLowerArm": Vector3(0.75, -0.55, -0.35)}     # sol kalçanın arkasına uzanmış (kından çekiş)
const R_MIDF := {"RightUpperArm": Vector3(-0.05, -0.3, 0.95), "RightLowerArm": Vector3(0.1, -0.15, 0.98)}       # önde, göbek hizası
const R_SIDE := {"RightUpperArm": Vector3(-0.97, -0.15, 0.15), "RightLowerArm": Vector3(-0.85, -0.1, 0.5)}      # sağa yatay açık
const R_HIGHR := {"RightUpperArm": Vector3(-0.55, 0.6, -0.4), "RightLowerArm": Vector3(-0.2, 0.95, 0.2)}        # sağ omzun üstü-arkası (kesa kurulumu)
const R_LOWEND := {"RightUpperArm": Vector3(0.25, -0.5, 0.82), "RightLowerArm": Vector3(0.85, -0.3, 0.4)}       # sol dize inmiş
const R_TRAIL := {"RightUpperArm": Vector3(-0.3, -0.8, -0.5), "RightLowerArm": Vector3(-0.15, -0.75, -0.65)}    # kalçanın arkasında, kılıç geri yatay
const R_STAB := {"RightUpperArm": Vector3(-0.04, -0.03, 1), "RightLowerArm": Vector3(0.0, -0.02, 1)}            # kol dümdüz ileri
const R_LOWR := {"RightUpperArm": Vector3(-0.6, -0.75, 0.25), "RightLowerArm": Vector3(-0.75, -0.55, 0.35)}     # sağ dizin dışı, alçak
const R_LOWL := {"RightUpperArm": Vector3(0.35, -0.75, 0.55), "RightLowerArm": Vector3(0.85, -0.5, 0.2)}        # sol dizin önü, alçak
const R_UP := {"RightUpperArm": Vector3(-0.15, 0.97, 0.15), "RightLowerArm": Vector3(0.05, 1.0, 0.1)}           # dümdüz yukarı (kılıç gökyüzüne)
const R_DOWNF := {"RightUpperArm": Vector3(-0.1, -0.55, 0.83), "RightLowerArm": Vector3(0.05, -0.75, 0.66)}     # önde aşağı (yarma sonu)
# sol kol (kılıca dokunmaz)
const L_GUARD := {"LeftUpperArm": Vector3(0.3, -0.75, 0.55), "LeftLowerArm": Vector3(-0.2, 0.3, 0.93)}
const L_CAPE := {"LeftUpperArm": Vector3(0.45, -0.85, 0.25), "LeftLowerArm": Vector3(0.2, -0.6, 0.78)}         # pelerini önde tutar gibi
const L_OUT := {"LeftUpperArm": Vector3(0.95, -0.2, 0.2), "LeftLowerArm": Vector3(0.9, -0.15, 0.35)}
const L_BACK := {"LeftUpperArm": Vector3(0.55, -0.6, -0.6), "LeftLowerArm": Vector3(0.3, -0.5, -0.8)}
const L_POINT := {"LeftUpperArm": Vector3(0.15, 0.05, 1), "LeftLowerArm": Vector3(0.05, 0.0, 1)}
const L_SEAL := {"LeftUpperArm": Vector3(0.3, -0.6, 0.75), "LeftLowerArm": Vector3(-0.6, 0.55, 0.55)}          # göğüs önünde tek el mühür (akış)

const DOWN := Vector3(0, -1, 0)


static func steps() -> Array:
	var W = S.LEG_WIDE
	var L = S.LEG_LUNGE
	var LL = S.mirror(S.LEG_LUNGE)
	var BK = S.LEG_BACK
	var ST = S.LEG_STEP
	var CR = S.LEG_CROSS
	var RDY = Vector3(0.1, -0.35, 0.93)
	var out = [
		# 1 Kakushi Nuki: el pelerinin altından sol kalçanın arkasına uzanır, ağız geride-aşağı (kından çekiliyor), gövde sola burulu ->
		#   adımla TERS yatay kesik: soldan önden sağa, ağız gidiş yönünde (sağa); sol el pelerini önde tutar
		{"len": 0.55, "hit": 0.22, "keys": [
			K._t(0.0, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
			K._t(0.1, 0.48, 26, 14, Vector3(0.55, -0.35, -0.75), Vector3(-1, 0, 0), R_DRAW, L_CAPE, CR),
			K._t(0.16, 0.5, 28, 16, Vector3(0.55, -0.35, -0.75), Vector3(-1, 0, 0), R_DRAW, L_CAPE, CR),
			K._t(0.22, 0.42, 4, 18, Vector3(0.1, -0.05, 1.0), Vector3(-1, 0, 0), R_MIDF, L_CAPE, ST),
			K._t(0.3, 0.42, -24, 16, Vector3(-0.95, -0.05, 0.25), Vector3(-0.2, 0, -1), R_SIDE, L_OUT, L),
			K._t(0.38, 0.4, -26, 14, Vector3(-0.95, -0.08, 0.2), Vector3(-0.2, 0, -1), R_SIDE, L_OUT, L),
			K._t(0.55, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
		]},
		# 2 Kesa Giri: kılıç sağ omzun üstünde geriye yatık (kurulur) -> tek adımda sağ omuzdan sol dize çapraz iniş
		{"len": 0.5, "hit": 0.2, "keys": [
			K._t(0.0, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
			K._t(0.1, 0.32, -20, -8, Vector3(-0.4, 0.6, -0.7), Vector3(0, 1, 0.3), R_HIGHR, L_POINT, BK),
			K._t(0.15, 0.32, -22, -10, Vector3(-0.42, 0.62, -0.68), Vector3(0, 1, 0.3), R_HIGHR, L_POINT, BK),
			K._t(0.2, 0.46, 14, 22, Vector3(0.55, -0.6, 0.55), Vector3(0.4, -1, 0.3), R_LOWEND, L_BACK, L),
			K._t(0.3, 0.5, 18, 24, Vector3(0.6, -0.65, 0.45), Vector3(0.4, -1, 0.3), R_LOWEND, L_BACK, L),
			K._t(0.5, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
		]},
		# 3 Tobi Tsuki (Sasuke vs Urashiki): derin çömel, kılıç kalçanın arkasında yatay, sol el hedefi gösterir ->
		#   gövde neredeyse yatay uçar, kol dümdüz ileri, ağız YANA (yassı saplama), sol kol arkaya savrulur
		{"len": 0.75, "hit": 0.36, "keys": [
			K._t(0.0, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
			K._t(0.16, 0.62, -14, 22, Vector3(-0.3, -0.35, -0.88), Vector3(-1, 0, 0), R_TRAIL, L_POINT, BK),
			K._t(0.3, 0.64, -16, 24, Vector3(-0.3, -0.36, -0.88), Vector3(-1, 0, 0), R_TRAIL, L_POINT, BK),
			K._t(0.36, 0.5, 10, 38, Vector3(0, 0.02, 1), Vector3(-1, 0, 0), R_STAB, L_BACK, BK),
			K._t(0.52, 0.5, 8, 34, Vector3(0, 0.0, 1), Vector3(-1, 0, 0), R_STAB, L_BACK, L),
			K._t(0.75, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
		]},
		# 4 Kasumi Gari: alçak çömelme, kılıç sağ dizin dışında yere paralel -> soldan sağa ve geri, diz hizasında iki süpürme
		{"len": 0.9, "hit": 0.26, "extra_hits": [0.52], "extra_radius": 1.9, "keys": [
			K._t(0.0, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
			K._t(0.14, 0.7, -40, 24, Vector3(-0.9, -0.3, 0.3), Vector3(0, 0, 1), R_LOWR, L_OUT, W),
			K._t(0.26, 0.72, 30, 26, Vector3(0.85, -0.35, 0.4), Vector3(1, 0, 0.2), R_LOWL, L_BACK, CR),
			K._t(0.36, 0.72, 40, 26, Vector3(0.85, -0.35, 0.35), Vector3(1, 0, 0.2), R_LOWL, L_BACK, CR),
			K._t(0.52, 0.7, -38, 24, Vector3(-0.9, -0.3, 0.3), Vector3(-1, 0, 0.2), R_LOWR, L_OUT, W),
			K._t(0.64, 0.68, -42, 22, Vector3(-0.9, -0.32, 0.25), Vector3(-1, 0, 0.2), R_LOWR, L_OUT, W),
			K._t(0.9, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
		]},
		# 5 Shiden Wari (bitiriş): kılıç dümdüz göğe kalkar, sol el göğüste tek el mühür, ağız boyunca mor şimşek akar (kurulur, bekler) ->
		#   adımla tepeden dikey yarma, ağız aşağı; akım yere boşalıp önde ileri yarılır (KeyedCombos: _chok_shiden)
		{"len": 1.1, "hit": 0.6, "keys": [
			K._t(0.0, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
			K._t(0.2, 0.26, 0, -10, Vector3(-0.05, 1.0, 0.08), Vector3(0, 0, 1), R_UP, L_SEAL, W),
			K._t(0.5, 0.24, 0, -12, Vector3(-0.05, 1.0, 0.08), Vector3(0, 0, 1), R_UP, L_SEAL, W),
			K._t(0.56, 0.36, 0, 6, Vector3(0, 0.55, 0.84), Vector3(0, -0.3, 1), R_MIDF, L_SEAL, ST),
			K._t(0.6, 0.58, 2, 30, Vector3(0.05, -0.7, 0.71), Vector3(0, -1, 0.2), R_DOWNF, L_BACK, L),
			K._t(0.82, 0.6, 2, 32, Vector3(0.05, -0.72, 0.7), Vector3(0, -1, 0.2), R_DOWNF, L_BACK, L),
			K._t(1.1, 0.34, 0, 4, RDY, DOWN, R_READY, L_GUARD, W),
		]},
	]
	for st in out:
		K._unwrap(st["keys"])
	return out
