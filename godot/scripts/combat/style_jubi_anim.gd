extends RefCounted
## Dövüş tarzı — On Kuyruk jinchūrikisi (Jūbi no Jinchūriki). Madara / Obito: havada süzülür gibi dik ve sakin, kollar az
## hareket eder; küreler sırttan çıkar. 1 tek el ileri (küre fırlar), 2 sağ el yandan yay (şakujō), 3 avuç önde (kalkan itişi),
## 4 avuç yere (yerden asa), 5 iki el sırayla ileri (üç küre), 6 iki kol yana açılır, sonra yumruk (dokuz küre çöker).

const S = preload("res://scripts/combat/samehada_anim.gd")
const F = preload("res://scripts/combat/style_legs.gd")

const R_REST := {"RightUpperArm": Vector3(-0.2, -0.95, 0.15), "RightLowerArm": Vector3(-0.05, -0.85, 0.5)}
const L_REST := {"LeftUpperArm": Vector3(0.2, -0.95, 0.15), "LeftLowerArm": Vector3(0.05, -0.85, 0.5)}
const R_POINT := {"RightUpperArm": Vector3(-0.15, 0.0, 1.0), "RightLowerArm": Vector3(0.0, 0.05, 1.0)}
const L_POINT := {"LeftUpperArm": Vector3(0.15, 0.0, 1.0), "LeftLowerArm": Vector3(0.0, 0.05, 1.0)}
const R_WIND := {"RightUpperArm": Vector3(-0.9, -0.1, -0.3), "RightLowerArm": Vector3(-0.6, 0.4, 0.4)}
const R_SWEEP := {"RightUpperArm": Vector3(0.3, -0.05, 0.95), "RightLowerArm": Vector3(0.6, 0.0, 0.8)}
const R_PALM := {"RightUpperArm": Vector3(-0.2, -0.1, 0.97), "RightLowerArm": Vector3(0.0, 0.25, 0.97)}
const R_DOWN := {"RightUpperArm": Vector3(-0.25, -0.7, 0.66), "RightLowerArm": Vector3(0.0, -0.85, 0.5)}
const R_WIDE := {"RightUpperArm": Vector3(-0.97, 0.15, 0.1), "RightLowerArm": Vector3(-0.95, 0.25, 0.1)}
const L_WIDE := {"LeftUpperArm": Vector3(0.97, 0.15, 0.1), "LeftLowerArm": Vector3(0.95, 0.25, 0.1)}


static func _t(t: float, crouch: float, yaw: float, lean: float, r: Dictionary, l: Dictionary, legs: Dictionary) -> Dictionary:
	return S._k(t, crouch, yaw, lean, Vector3(0, 0, 1), S._a(r, l), legs)


static func steps() -> Array:
	var W = F.FIGHT
	var IN = F.STEPIN
	return [
		{"len": 0.5, "hit": 0.2, "keys": [_t(0.0, 0.1, 0, 0, R_REST, L_REST, W), _t(0.2, 0.12, -8, 4, R_POINT, L_REST, IN), _t(0.5, 0.1, 0, 0, R_REST, L_REST, W)]},
		{"len": 0.6, "hit": 0.26, "keys": [_t(0.0, 0.1, 0, 0, R_REST, L_REST, W), _t(0.14, 0.16, 18, -2, R_WIND, L_REST, W), _t(0.26, 0.18, -20, 6, R_SWEEP, L_REST, IN), _t(0.6, 0.1, 0, 0, R_REST, L_REST, W)]},
		{"len": 0.55, "hit": 0.22, "keys": [_t(0.0, 0.1, 0, 0, R_REST, L_REST, W), _t(0.22, 0.16, 0, 8, R_PALM, L_REST, IN), _t(0.55, 0.1, 0, 0, R_REST, L_REST, W)]},
		{"len": 0.6, "hit": 0.26, "keys": [_t(0.0, 0.1, 0, 0, R_REST, L_REST, W), _t(0.26, 0.3, 0, 14, R_DOWN, L_REST, W), _t(0.6, 0.1, 0, 0, R_REST, L_REST, W)]},
		{"len": 0.6, "hit": 0.18, "keys": [_t(0.0, 0.1, 0, 0, R_REST, L_REST, W), _t(0.18, 0.12, -6, 4, R_POINT, L_REST, IN), _t(0.32, 0.12, 6, 4, R_REST, L_POINT, IN), _t(0.6, 0.1, 0, 0, R_REST, L_REST, W)]},
		{"len": 0.95, "hit": 0.3, "keys": [_t(0.0, 0.1, 0, 0, R_REST, L_REST, W), _t(0.3, 0.06, 0, -8, R_WIDE, L_WIDE, W), _t(0.6, 0.18, 0, 8, R_PALM, L_REST, IN), _t(0.95, 0.1, 0, 0, R_REST, L_REST, W)]},
	]
