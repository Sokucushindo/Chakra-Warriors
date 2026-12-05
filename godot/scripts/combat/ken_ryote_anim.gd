extends RefCounted
## İKİ ELLE (ryōte) kılıç kombosu — Ağır duruş, uzun tek elli kılıçlar (WeaponStance). Kaynak yok, kendime anlatım (kendo / kenjutsu
## temel kesikleri): iki el kabzada, sağ önde sol arkada; ağır ritim — geri çek -> dur -> hızlı vur -> ağırlıkla devam -> yavaş topla.
## 1 Kesa-giri: sağ omzun üstünden sol dize çapraz  2 Gyaku-kesa: sol alttan sağ omza yükselen  3 Men-uchi: başın üstünden
## dümdüz aşağı (bloğu ezer)  4 Dō-giri: sağ kalçaya çekip bel hizasında yatay  5 Morote-zuki: iki elle saplama, uzun adım
## 6 Kabuto-wari (bitiriş): jōdan'da uzun bekleme, çömelerek yere kadar inen kesik (yere serer).

const S = preload("res://scripts/combat/samehada_anim.gd")
const N = preload("res://scripts/combat/nodachi_anim.gd")   # iki elli kol pozları (sol el IK ile kabzada; nodachi'de denendi)

const R_READY := {"RightUpperArm": Vector3(-0.15, -0.75, 0.64), "RightLowerArm": Vector3(0.3, 0.1, 0.95)}       # chūdan: eller göbek önünde
const L_READY := {"LeftUpperArm": Vector3(0.3, -0.8, 0.52), "LeftLowerArm": Vector3(-0.3, 0.05, 0.95)}
const R_ABOVE := {"RightUpperArm": Vector3(-0.25, 0.92, 0.3), "RightLowerArm": Vector3(0.15, 0.95, -0.25)}       # jōdan: eller başın üstünde
const L_ABOVE := {"LeftUpperArm": Vector3(0.25, 0.92, 0.3), "LeftLowerArm": Vector3(-0.15, 0.95, -0.25)}
const R_MEN := {"RightUpperArm": Vector3(-0.1, -0.15, 0.98), "RightLowerArm": Vector3(0.1, -0.3, 0.95)}           # kollar önde uzanmış (men)
const L_MEN := {"LeftUpperArm": Vector3(0.15, -0.25, 0.96), "LeftLowerArm": Vector3(-0.15, -0.3, 0.94)}
const R_GROUND := {"RightUpperArm": Vector3(-0.05, -0.75, 0.66), "RightLowerArm": Vector3(0.1, -0.7, 0.7)}        # yere inmiş
const L_GROUND := {"LeftUpperArm": Vector3(0.15, -0.75, 0.64), "LeftLowerArm": Vector3(-0.1, -0.7, 0.7)}


static func _t(t: float, crouch: float, yaw: float, lean: float, blade: Vector3, r: Dictionary, l: Dictionary, legs: Dictionary) -> Dictionary:
	return S._k(t, crouch, yaw * 1.4, lean * 1.3, blade.normalized(), S._a(r, l), legs)


static func steps() -> Array:
	var W = S.LEG_WIDE
	var L = S.LEG_LUNGE
	var BK = S.LEG_BACK
	var ST = S.LEG_STEP
	var CR = S.LEG_CROSS
	var RDY = Vector3(0.05, 0.4, 0.92)
	return [
		{"len": 0.95, "hit": 0.44, "two": true, "keys": [
			_t(0.0, 0.4, 0, 6, RDY, R_READY, L_READY, W),
			_t(0.2, 0.42, -18, -14, Vector3(-0.2, 0.8, -0.55), N.R_SHOULDER, N.L_SHOULDER, BK),
			_t(0.36, 0.44, -20, -16, Vector3(-0.2, 0.8, -0.55), N.R_SHOULDER, N.L_SHOULDER, BK),
			_t(0.44, 0.56, 22, 26, Vector3(0.6, -0.6, 0.5), N.R_LOWEND, N.L_LOWEND, L),
			_t(0.64, 0.56, 26, 22, Vector3(0.65, -0.65, 0.4), N.R_LOWEND, N.L_LOWEND, L),
			_t(0.95, 0.4, 0, 6, RDY, R_READY, L_READY, W),
		]},
		{"len": 0.9, "hit": 0.42, "two": true, "keys": [
			_t(0.0, 0.4, 0, 6, RDY, R_READY, L_READY, W),
			_t(0.2, 0.62, 30, 22, Vector3(0.6, -0.65, -0.4), N.R_LOWEND, N.L_LOWEND, CR),
			_t(0.36, 0.64, 34, 24, Vector3(0.6, -0.65, -0.4), N.R_LOWEND, N.L_LOWEND, CR),
			_t(0.42, 0.36, -24, -10, Vector3(-0.55, 0.75, 0.35), N.R_RISE, N.L_RISE, L),
			_t(0.62, 0.34, -28, -12, Vector3(-0.55, 0.8, 0.25), N.R_RISE, N.L_RISE, L),
			_t(0.9, 0.4, 0, 6, RDY, R_READY, L_READY, W),
		]},
		# 3 Men-uchi: jōdan'a kaldır, bekle -> dümdüz aşağı, uç rakibin başı hizasında durur
		{"len": 1.0, "hit": 0.5, "two": true, "keys": [
			_t(0.0, 0.4, 0, 6, RDY, R_READY, L_READY, W),
			_t(0.24, 0.3, 0, -14, Vector3(0, 0.45, -0.9), R_ABOVE, L_ABOVE, BK),
			_t(0.42, 0.3, 0, -16, Vector3(0, 0.42, -0.9), R_ABOVE, L_ABOVE, BK),
			_t(0.5, 0.5, 0, 24, Vector3(0, -0.1, 1), R_MEN, L_MEN, L),
			_t(0.7, 0.52, 0, 22, Vector3(0, -0.15, 1), R_MEN, L_MEN, L),
			_t(1.0, 0.4, 0, 6, RDY, R_READY, L_READY, W),
		]},
		{"len": 1.0, "hit": 0.48, "two": true, "keys": [
			_t(0.0, 0.4, 0, 6, RDY, R_READY, L_READY, W),
			_t(0.22, 0.46, -50, -6, Vector3(-0.85, 0.2, -0.45), N.R_BACK_R, N.L_BACK_R, BK),
			_t(0.4, 0.48, -56, -8, Vector3(-0.85, 0.2, -0.45), N.R_BACK_R, N.L_BACK_R, BK),
			_t(0.48, 0.5, 8, 14, Vector3(-0.2, 0.1, 0.97), N.R_STAB, N.L_STAB, ST),
			_t(0.56, 0.52, 56, 18, Vector3(0.9, 0.1, 0.35), N.R_ACROSS, N.L_ACROSS, L),
			_t(0.78, 0.5, 64, 14, Vector3(0.9, 0.05, 0.3), N.R_ACROSS, N.L_ACROSS, L),
			_t(1.0, 0.4, 0, 6, RDY, R_READY, L_READY, W),
		]},
		{"len": 0.92, "hit": 0.44, "two": true, "keys": [
			_t(0.0, 0.4, 0, 6, RDY, R_READY, L_READY, W),
			_t(0.2, 0.5, -20, -8, Vector3(0, 0.05, 1), N.R_CHAMBER, N.L_CHAMBER, BK),
			_t(0.36, 0.52, -22, -10, Vector3(0, 0.05, 1), N.R_CHAMBER, N.L_CHAMBER, BK),
			_t(0.44, 0.64, 10, 32, Vector3(0, 0.0, 1), N.R_STAB, N.L_STAB, L),
			_t(0.66, 0.62, 8, 28, Vector3(0, 0.0, 1), N.R_STAB, N.L_STAB, L),
			_t(0.92, 0.4, 0, 6, RDY, R_READY, L_READY, W),
		]},
		# 6 Kabuto-wari: jōdan'da uzun bekleme (ağırlık arka ayakta) -> çömelerek yere kadar inen kesik, ağız yerde bir an durur
		{"len": 1.5, "hit": 0.86, "two": true, "keys": [
			_t(0.0, 0.4, 0, 6, RDY, R_READY, L_READY, W),
			_t(0.3, 0.28, -6, -16, Vector3(0, 0.5, -0.86), R_ABOVE, L_ABOVE, BK),
			_t(0.74, 0.3, -8, -18, Vector3(0, 0.48, -0.87), R_ABOVE, L_ABOVE, BK),
			_t(0.8, 0.46, 0, 10, Vector3(0, 0.6, 0.8), R_MEN, L_MEN, ST),
			_t(0.86, 0.72, 4, 34, Vector3(0, -0.75, 0.66), R_GROUND, L_GROUND, L),
			_t(1.15, 0.74, 4, 34, Vector3(0, -0.78, 0.62), R_GROUND, L_GROUND, L),
			_t(1.5, 0.4, 0, 6, RDY, R_READY, L_READY, W),
		]},
	]
