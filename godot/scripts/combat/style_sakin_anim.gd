extends RefCounted
## Dövüş tarzı — Altın Kum (Rasa, Dördüncü Kazekage). UZAK, AĞIR. Kaynak: refs/styles/text/kazekage_Rasa.txt.
## Rasa dik durur, kollarını yavaş ve ağır açar; altın tozu yerden kalkar, eli bastırınca çöker. Gaara gibi kol kavuşturmaz:
## sol el belde, sağ el komut verir; büyük tekniklerde iki kol birden kalkar / iner (ağırlık hissi: geri çekiş uzun, iniş hızlı).
## 1 Tsubute: sağ el savrulur, 2 Ryūsa: iki parmak yere doğru uzanır, 3 Omori: avuç yukarı kalkar -> sertçe aşağı bastırır,
## 4 Heki: iki kol aşağıdan yukarı kaldırır, sonra öne iter (duvar devrilir), 5 Tsunami: kollar yana geniş açılıp öne süpürür,
## 6 Ōgon Sōsō: iki avuç açık öne uzanır, beklenir, birden yumruğa kapanır.

const S = preload("res://scripts/combat/samehada_anim.gd")
const F = preload("res://scripts/combat/style_legs.gd")

const R_IDLE := {"RightUpperArm": Vector3(-0.25, -0.9, 0.35), "RightLowerArm": Vector3(0.05, -0.55, 0.83)}   # sağ el önde aşağıda, hazır
const L_HIP := {"LeftUpperArm": Vector3(0.35, -0.9, -0.2), "LeftLowerArm": Vector3(-0.55, -0.35, 0.55)}      # sol el belde
const R_FLICK0 := {"RightUpperArm": Vector3(-0.6, -0.35, -0.2), "RightLowerArm": Vector3(-0.3, 0.6, 0.3)}
const R_FLICK1 := {"RightUpperArm": Vector3(-0.15, -0.1, 0.98), "RightLowerArm": Vector3(0.05, -0.05, 1.0)}
const R_POINT_LOW := {"RightUpperArm": Vector3(-0.2, -0.55, 0.8), "RightLowerArm": Vector3(0.0, -0.65, 0.76)}
const R_RAISE := {"RightUpperArm": Vector3(-0.3, 0.6, 0.72), "RightLowerArm": Vector3(0.0, 0.9, 0.4)}
const R_PRESS := {"RightUpperArm": Vector3(-0.25, -0.35, 0.9), "RightLowerArm": Vector3(0.0, -0.75, 0.66)}
const R_LOW := {"RightUpperArm": Vector3(-0.3, -0.95, 0.05), "RightLowerArm": Vector3(-0.1, -0.85, 0.5)}
const L_LOW := {"LeftUpperArm": Vector3(0.3, -0.95, 0.05), "LeftLowerArm": Vector3(0.1, -0.85, 0.5)}
const R_LIFT := {"RightUpperArm": Vector3(-0.25, 0.55, 0.8), "RightLowerArm": Vector3(-0.05, 0.75, 0.66)}
const L_LIFT := {"LeftUpperArm": Vector3(0.25, 0.55, 0.8), "LeftLowerArm": Vector3(0.05, 0.75, 0.66)}
const R_PUSH := {"RightUpperArm": Vector3(-0.2, 0.0, 1.0), "RightLowerArm": Vector3(0.0, 0.15, 1.0)}
const L_PUSH := {"LeftUpperArm": Vector3(0.2, 0.0, 1.0), "LeftLowerArm": Vector3(0.0, 0.15, 1.0)}
const R_WIDE := {"RightUpperArm": Vector3(-0.97, -0.1, 0.2), "RightLowerArm": Vector3(-0.9, 0.1, 0.4)}
const L_WIDE := {"LeftUpperArm": Vector3(0.97, -0.1, 0.2), "LeftLowerArm": Vector3(0.9, 0.1, 0.4)}
const R_SWEEP := {"RightUpperArm": Vector3(-0.1, -0.2, 0.97), "RightLowerArm": Vector3(0.35, -0.1, 0.93)}
const L_SWEEP := {"LeftUpperArm": Vector3(0.1, -0.2, 0.97), "LeftLowerArm": Vector3(-0.35, -0.1, 0.93)}


static func _t(t: float, crouch: float, yaw: float, lean: float, r: Dictionary, l: Dictionary, legs: Dictionary) -> Dictionary:
	return S._k(t, crouch, yaw, lean, Vector3(0, 0, 1), S._a(r, l), legs)


static func steps() -> Array:
	var W = F.FIGHT
	var BK = F.SHIFT
	var IN = F.STEPIN
	return [
		{"len": 0.6, "hit": 0.3, "keys": [   # 1 Tsubute
			_t(0.0, 0.12, 0, 0, R_IDLE, L_HIP, W),
			_t(0.18, 0.16, 16, -2, R_FLICK0, L_HIP, W),
			_t(0.3, 0.18, -10, 4, R_FLICK1, L_HIP, IN),
			_t(0.42, 0.16, -8, 3, R_FLICK1, L_HIP, IN),
			_t(0.6, 0.12, 0, 0, R_IDLE, L_HIP, W),
		]},
		{"len": 0.65, "hit": 0.3, "keys": [   # 2 Ryūsa
			_t(0.0, 0.12, 0, 0, R_IDLE, L_HIP, W),
			_t(0.16, 0.2, 6, 6, R_POINT_LOW, L_HIP, W),
			_t(0.3, 0.24, 0, 10, R_POINT_LOW, L_HIP, IN),
			_t(0.46, 0.22, 0, 8, R_POINT_LOW, L_HIP, IN),
			_t(0.65, 0.12, 0, 0, R_IDLE, L_HIP, W),
		]},
		{"len": 0.75, "hit": 0.44, "keys": [  # 3 Omori: kaldır -> bastır
			_t(0.0, 0.12, 0, 0, R_IDLE, L_HIP, W),
			_t(0.26, 0.08, 4, -6, R_RAISE, L_HIP, W),
			_t(0.38, 0.08, 4, -6, R_RAISE, L_HIP, W),
			_t(0.44, 0.3, 0, 12, R_PRESS, L_HIP, BK),
			_t(0.58, 0.3, 0, 12, R_PRESS, L_HIP, BK),
			_t(0.75, 0.12, 0, 0, R_IDLE, L_HIP, W),
		]},
		{"len": 0.85, "hit": 0.5, "keys": [   # 4 Heki: iki kol aşağıdan kaldırır, öne iter
			_t(0.0, 0.12, 0, 0, R_IDLE, L_HIP, W),
			_t(0.2, 0.34, 0, 14, R_LOW, L_LOW, BK),
			_t(0.38, 0.1, 0, -8, R_LIFT, L_LIFT, W),
			_t(0.5, 0.18, 0, 8, R_PUSH, L_PUSH, IN),
			_t(0.66, 0.18, 0, 8, R_PUSH, L_PUSH, IN),
			_t(0.85, 0.12, 0, 0, R_IDLE, L_HIP, W),
		]},
		{"len": 0.85, "hit": 0.42, "keys": [   # 5 Tsunami: yana geniş aç, öne süpür
			_t(0.0, 0.12, 0, 0, R_IDLE, L_HIP, W),
			_t(0.24, 0.16, 0, -6, R_WIDE, L_WIDE, W),
			_t(0.42, 0.22, 0, 10, R_SWEEP, L_SWEEP, IN),
			_t(0.6, 0.2, 0, 8, R_SWEEP, L_SWEEP, IN),
			_t(0.85, 0.12, 0, 0, R_IDLE, L_HIP, W),
		]},
		{"len": 1.0, "hit": 0.36, "keys": [   # 6 Ōgon Sōsō: açık avuçlar öne, bekle, birden kapanır (KeyedCombos: fist)
			_t(0.0, 0.12, 0, 0, R_IDLE, L_HIP, W),
			_t(0.22, 0.16, 0, 4, R_PUSH, L_PUSH, W),
			_t(0.6, 0.16, 0, 4, R_PUSH, L_PUSH, W),
			_t(0.7, 0.26, 0, 12, R_PRESS, {"LeftUpperArm": Vector3(0.25, -0.35, 0.9), "LeftLowerArm": Vector3(0.0, -0.75, 0.66)}, BK),
			_t(0.85, 0.24, 0, 10, R_PRESS, {"LeftUpperArm": Vector3(0.25, -0.35, 0.9), "LeftLowerArm": Vector3(0.0, -0.75, 0.66)}, BK),
			_t(1.0, 0.12, 0, 0, R_IDLE, L_HIP, W),
		]},
	]
