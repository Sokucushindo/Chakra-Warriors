extends RefCounted
## Dövüş tarzı — Demir Kum (Üçüncü Kazekage). ORTA MESAFE, KESKİN. Kaynak: refs/styles/text/kazekage_Third_Kazekage.txt + sabaku.txt.
## Üçüncü Kazekage demir kumunu mıknatısla parmaklarından yönetir: hareketler kısa, kesik, kukla gibi kesin; parmaklar açık,
## iki avuç çoğu zaman birbirine bakar (mıknatıs alanı). Yakına gelince bile kendisi vurmaz, demir kumu vurur.
## 1 Shigure: sağ el parmaklar açık öne itilir, 2 Toge: iki el yere doğru, avuçlar yukarı çekilir (dikenler fışkırır),
## 3 Jiryoku: sağ el uzanır, sonra sertçe göğse çekilir (mıknatısla çekiş), 4 Tsuchi: iki kol tepeden çapraz aşağı iner (çekiç),
## 5 Kekkai: avuçlar karşılıklı açılır, sonra birbirine yaklaşır (kafes kapanır), 6 Kaihō: kollar göğüste toplanır, yana patlar.

const S = preload("res://scripts/combat/samehada_anim.gd")
const F = preload("res://scripts/combat/style_legs.gd")

const R_FIELD := {"RightUpperArm": Vector3(-0.35, -0.55, 0.76), "RightLowerArm": Vector3(0.45, 0.0, 0.9)}   # avuçlar göğüs önünde karşılıklı
const L_FIELD := {"LeftUpperArm": Vector3(0.35, -0.55, 0.76), "LeftLowerArm": Vector3(-0.45, 0.0, 0.9)}
const R_JAB := {"RightUpperArm": Vector3(-0.15, 0.05, 1.0), "RightLowerArm": Vector3(0.0, 0.05, 1.0)}
const R_COCK := {"RightUpperArm": Vector3(-0.5, -0.4, 0.3), "RightLowerArm": Vector3(0.2, 0.35, 0.9)}
const R_DOWN := {"RightUpperArm": Vector3(-0.25, -0.75, 0.6), "RightLowerArm": Vector3(0.0, -0.9, 0.42)}
const L_DOWN := {"LeftUpperArm": Vector3(0.25, -0.75, 0.6), "LeftLowerArm": Vector3(0.0, -0.9, 0.42)}
const R_UPP := {"RightUpperArm": Vector3(-0.25, -0.2, 0.95), "RightLowerArm": Vector3(0.0, 0.7, 0.7)}
const L_UPP := {"LeftUpperArm": Vector3(0.25, -0.2, 0.95), "LeftLowerArm": Vector3(0.0, 0.7, 0.7)}
const R_PULL := {"RightUpperArm": Vector3(-0.55, -0.6, -0.2), "RightLowerArm": Vector3(0.6, 0.45, 0.6)}
const R_HIGH := {"RightUpperArm": Vector3(-0.35, 0.92, 0.1), "RightLowerArm": Vector3(0.2, 0.95, -0.1)}
const L_HIGH := {"LeftUpperArm": Vector3(0.35, 0.92, 0.1), "LeftLowerArm": Vector3(-0.2, 0.95, -0.1)}
const R_CHOP := {"RightUpperArm": Vector3(-0.1, -0.35, 0.93), "RightLowerArm": Vector3(0.3, -0.55, 0.78)}
const L_CHOP := {"LeftUpperArm": Vector3(0.1, -0.35, 0.93), "LeftLowerArm": Vector3(-0.3, -0.55, 0.78)}
const R_OPEN := {"RightUpperArm": Vector3(-0.85, -0.15, 0.5), "RightLowerArm": Vector3(-0.6, 0.1, 0.8)}
const L_OPEN := {"LeftUpperArm": Vector3(0.85, -0.15, 0.5), "LeftLowerArm": Vector3(0.6, 0.1, 0.8)}
const R_IN := {"RightUpperArm": Vector3(-0.3, -0.75, 0.6), "RightLowerArm": Vector3(0.85, 0.2, 0.45)}
const L_IN := {"LeftUpperArm": Vector3(0.3, -0.75, 0.6), "LeftLowerArm": Vector3(-0.85, 0.2, 0.45)}
const R_BURST := {"RightUpperArm": Vector3(-0.95, 0.25, 0.15), "RightLowerArm": Vector3(-0.95, 0.3, 0.0)}
const L_BURST := {"LeftUpperArm": Vector3(0.95, 0.25, 0.15), "LeftLowerArm": Vector3(0.95, 0.3, 0.0)}


static func _t(t: float, crouch: float, yaw: float, lean: float, r: Dictionary, l: Dictionary, legs: Dictionary) -> Dictionary:
	return S._k(t, crouch, yaw, lean, Vector3(0, 0, 1), S._a(r, l), legs)


static func steps() -> Array:
	var W = F.FIGHT
	var BK = F.SHIFT
	var IN = F.STEPIN
	var PV = F.PIVOT
	return [
		{"len": 0.48, "hit": 0.2, "keys": [   # 1 Shigure: kısa, keskin itiş
			_t(0.0, 0.16, 0, 0, R_FIELD, L_FIELD, W),
			_t(0.1, 0.18, 10, -2, R_COCK, L_FIELD, W),
			_t(0.2, 0.2, -12, 6, R_JAB, L_FIELD, IN),
			_t(0.3, 0.2, -10, 5, R_JAB, L_FIELD, IN),
			_t(0.48, 0.16, 0, 0, R_FIELD, L_FIELD, W),
		]},
		{"len": 0.6, "hit": 0.28, "keys": [   # 2 Toge: eller yere, avuçlar yukarı çekilir
			_t(0.0, 0.16, 0, 0, R_FIELD, L_FIELD, W),
			_t(0.16, 0.36, 0, 16, R_DOWN, L_DOWN, BK),
			_t(0.28, 0.2, 0, -4, R_UPP, L_UPP, W),
			_t(0.42, 0.2, 0, -4, R_UPP, L_UPP, W),
			_t(0.6, 0.16, 0, 0, R_FIELD, L_FIELD, W),
		]},
		{"len": 0.62, "hit": 0.18, "keys": [   # 3 Jiryoku: uzan -> göğse sert çek
			_t(0.0, 0.16, 0, 0, R_FIELD, L_FIELD, W),
			_t(0.12, 0.18, -8, 6, R_JAB, L_FIELD, IN),
			_t(0.22, 0.22, 14, -6, R_PULL, L_FIELD, BK),
			_t(0.36, 0.22, -16, 8, R_JAB, L_FIELD, IN),
			_t(0.62, 0.16, 0, 0, R_FIELD, L_FIELD, W),
		]},
		{"len": 0.72, "hit": 0.3, "keys": [   # 4 Tsuchi: kollar tepeden çapraz iner
			_t(0.0, 0.16, 0, 0, R_FIELD, L_FIELD, W),
			_t(0.16, 0.08, 6, -10, R_HIGH, L_HIGH, W),
			_t(0.3, 0.34, -6, 18, R_CHOP, L_CHOP, PV),
			_t(0.46, 0.32, -6, 16, R_CHOP, L_CHOP, PV),
			_t(0.72, 0.16, 0, 0, R_FIELD, L_FIELD, W),
		]},
		{"len": 0.66, "hit": 0.3, "keys": [   # 5 Kekkai: avuçlar açılır -> içe kapanır
			_t(0.0, 0.16, 0, 0, R_FIELD, L_FIELD, W),
			_t(0.16, 0.18, 0, -2, R_OPEN, L_OPEN, W),
			_t(0.3, 0.2, 0, 4, R_IN, L_IN, IN),
			_t(0.46, 0.2, 0, 4, R_IN, L_IN, IN),
			_t(0.66, 0.16, 0, 0, R_FIELD, L_FIELD, W),
		]},
		{"len": 0.95, "hit": 0.32, "keys": [   # 6 Kaihō: göğüste topla, yana patlat
			_t(0.0, 0.16, 0, 0, R_FIELD, L_FIELD, W),
			_t(0.2, 0.26, 0, 8, R_IN, L_IN, BK),
			_t(0.3, 0.26, 0, 8, R_IN, L_IN, BK),
			_t(0.4, 0.12, 0, -10, R_BURST, L_BURST, W),
			_t(0.7, 0.12, 0, -8, R_BURST, L_BURST, W),
			_t(0.95, 0.16, 0, 0, R_FIELD, L_FIELD, W),
		]},
	]
