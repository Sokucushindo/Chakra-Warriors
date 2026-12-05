extends RefCounted
## TERS TUTUŞ (gyakute) kılıç kombosu — Hafif duruş, kılıç ailesi + kısa bıçaklar (WeaponStance). Kaynak: oyuncu referansları
## lazimdirrrr.png (bekleme: kol yanda sarkık, ağız ön kolun boyunca geriye-yukarı) + lazimbabacum.png (blok); hareketler kendime
## anlatım: ters tutuşta ağız SERÇE PARMAK tarafından çıkar — yumruk önde gider, ağız ön kolun dışında arkadan sürünür, kesik
## yumruğun geçtiği yerde olur (kısa menzil, çok hızlı). Vurgu bilekte: kurulma kısa, vuruş sert, geri dönüş hemen.
## 1 Gyaku Ichimonji: sol omuzdan sağa ters el yatay kesik  2 Kaeshi: sağdan sola kanca gibi dönüş kesiği
## 3 Kiriage: sağ dizden sol omzun üstüne yükselen kesik (ağız yumruğun altından sarkar)  4 Senpū: kol göğüste çapraz, ağız dışa
## taşar — tam tur dönerek biçme  5 Otoshi: yumruk başın üstüne, ağız aşağı — çekiç gibi aşağı saplama
## 6 Ushiro-zuki (bitiriş): rakibe sırt dönülür, ağız koltuk altından geriye saplanır, sonra dönerek çekilip yatay kesik.

const S = preload("res://scripts/combat/samehada_anim.gd")

# sağ kol (iskelet uzayı: +Z ön, +X karakterin solu, +Y yukarı)
const R_READY := {"RightUpperArm": Vector3(-0.22, -0.96, 0.08), "RightLowerArm": Vector3(-0.16, -0.95, 0.25)}      # kol yanda sarkık, yumruk kalçanın yanında (gövdenin dışında)
const R_LSH := {"RightUpperArm": Vector3(0.25, -0.2, 0.95), "RightLowerArm": Vector3(0.92, 0.3, 0.2)}              # yumruk sol omuz önünde (kurulma)
const R_FRONT := {"RightUpperArm": Vector3(-0.25, -0.2, 0.95), "RightLowerArm": Vector3(-0.1, -0.05, 1.0)}         # önde göğüs hizası
const R_SIDE := {"RightUpperArm": Vector3(-0.9, -0.2, 0.38), "RightLowerArm": Vector3(-0.8, -0.1, 0.58)}          # sağa açılmış
const R_ACROSS := {"RightUpperArm": Vector3(0.3, -0.35, 0.89), "RightLowerArm": Vector3(0.9, -0.1, 0.42)}         # sol önüne süpürülmüş
const R_LOWR := {"RightUpperArm": Vector3(-0.45, -0.85, 0.28), "RightLowerArm": Vector3(-0.25, -0.75, 0.6)}       # sağ diz önü
const R_LHIGH := {"RightUpperArm": Vector3(0.15, 0.65, 0.75), "RightLowerArm": Vector3(0.55, 0.8, 0.25)}          # sol omzun üstü
const R_CHEST := {"RightUpperArm": Vector3(0.2, -0.45, 0.87), "RightLowerArm": Vector3(0.95, 0.15, 0.25)}         # kol göğüste çapraz (dönüş)
const R_HIGH := {"RightUpperArm": Vector3(-0.25, 0.85, 0.45), "RightLowerArm": Vector3(0.0, 0.7, 0.72)}           # yumruk başın üstünde önde
const R_STAB := {"RightUpperArm": Vector3(-0.15, -0.5, 0.85), "RightLowerArm": Vector3(0.0, -0.05, 1.0)}          # yumruk önde göğüs altı
const R_TUCK := {"RightUpperArm": Vector3(-0.4, -0.9, 0.1), "RightLowerArm": Vector3(-0.3, -0.3, 0.9)}            # yumruk kalçanın dışında önde (geri saplama kurulumu)
const R_BACKSTAB := {"RightUpperArm": Vector3(-0.35, -0.9, -0.25), "RightLowerArm": Vector3(-0.3, -0.75, -0.6)}   # kol kalçanın yanından geriye inmiş
# sol kol: kılıca dokunmaz, denge
const L_GUARD := {"LeftUpperArm": Vector3(0.25, -0.75, 0.6), "LeftLowerArm": Vector3(-0.2, 0.35, 0.92)}
const L_OUT := {"LeftUpperArm": Vector3(0.95, -0.2, 0.2), "LeftLowerArm": Vector3(0.9, -0.15, 0.35)}
const L_BACK := {"LeftUpperArm": Vector3(0.5, -0.65, -0.58), "LeftLowerArm": Vector3(0.3, -0.55, -0.78)}
const L_POINT := {"LeftUpperArm": Vector3(0.15, 0.0, 1.0), "LeftLowerArm": Vector3(0.05, 0.0, 1.0)}
const L_HANG := {"LeftUpperArm": Vector3(0.18, -0.98, 0.05), "LeftLowerArm": Vector3(0.1, -0.95, 0.3)}


## Ters tutuşta ağız yönü: ön kola dik, serçe parmak tarafına (avuç içe bakarken aşağı; "pinky" ile başka yön);
## along: ağız ön kolun boyunca dirseğe doğru ne kadar yatık (0 = çekiç gibi dik, 90 = ön kola yapışık)
static func rb(r: Dictionary, along: float, pinky := Vector3.DOWN) -> Vector3:
	var f: Vector3 = (r["RightLowerArm"] as Vector3).normalized()
	var p := pinky - f * pinky.dot(f)
	if p.length() < 0.05:
		p = Vector3(0, 0, -1) - f * f.z
	p = p.normalized()
	var a := deg_to_rad(along)
	return (p * cos(a) - f * sin(a)).normalized()


static func _t(t: float, crouch: float, yaw: float, lean: float, blade: Vector3, r: Dictionary, l: Dictionary, legs: Dictionary) -> Dictionary:
	return S._k(t, crouch, yaw * 1.3, lean * 1.2, blade.normalized(), S._a(r, l), legs)


static func steps() -> Array:
	var W = S.LEG_WIDE
	var L = S.LEG_LUNGE
	var LL = S.mirror(S.LEG_LUNGE)
	var BK = S.LEG_BACK
	var ST = S.LEG_STEP
	var CR = S.LEG_CROSS
	var RDY = Vector3(-0.3, 0.5, -0.81)   # ağız yumruktan arkaya-yukarı, gövdenin dışından (ref lazimdirrrr)
	var out := [
		# 1 Gyaku Ichimonji: yumruk sol omuza (ağız sağa taşar, gövde sola burulur) -> ters elle sağa yatay kesik
		{"len": 0.48, "hit": 0.19, "keys": [
			_t(0.0, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
			_t(0.1, 0.44, 24, 12, rb(R_LSH, 25.0, Vector3(0, -0.6, 0.8)), R_LSH, L_GUARD, CR),
			_t(0.14, 0.45, 26, 12, rb(R_LSH, 25.0, Vector3(0, -0.6, 0.8)), R_LSH, L_GUARD, CR),
			_t(0.19, 0.42, 0, 16, rb(R_FRONT, 8.0, Vector3(1, -0.4, 0)), R_FRONT, L_OUT, ST),
			_t(0.26, 0.42, -22, 16, rb(R_SIDE, 25.0, Vector3(0, -0.4, 1)), R_SIDE, L_OUT, L),
			_t(0.34, 0.4, -24, 14, rb(R_SIDE, 25.0, Vector3(0, -0.4, 1)), R_SIDE, L_OUT, L),
			_t(0.48, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
		]},
		# 2 Kaeshi: sağda açık koldan sola kanca kesik (yumruk önden geçer, ağız arkadan sürünür)
		{"len": 0.44, "hit": 0.16, "keys": [
			_t(0.0, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
			_t(0.08, 0.44, -26, 10, rb(R_SIDE, 30.0), R_SIDE, L_GUARD, BK),
			_t(0.11, 0.44, -28, 10, rb(R_SIDE, 30.0), R_SIDE, L_GUARD, BK),
			_t(0.16, 0.42, 4, 16, rb(R_FRONT, 8.0, Vector3(-1, -0.4, 0)), R_FRONT, L_BACK, ST),
			_t(0.23, 0.42, 26, 16, rb(R_ACROSS, 15.0, Vector3(0, -0.4, 1)), R_ACROSS, L_BACK, LL),
			_t(0.32, 0.4, 28, 14, rb(R_ACROSS, 15.0, Vector3(0, -0.4, 1)), R_ACROSS, L_BACK, LL),
			_t(0.44, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
		]},
		# 3 Kiriage: çömelip yumruk sağ dize, ağız geride aşağı -> sol omzun üstüne yükselen kesik, ağız yumruğun altından sarkar
		{"len": 0.5, "hit": 0.2, "keys": [
			_t(0.0, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
			_t(0.11, 0.58, -16, 22, rb(R_LOWR, 5.0, Vector3(-0.5, -1, 0.3)), R_LOWR, L_POINT, BK),
			_t(0.15, 0.6, -18, 24, rb(R_LOWR, 5.0, Vector3(-0.5, -1, 0.3)), R_LOWR, L_POINT, BK),
			_t(0.2, 0.42, 6, 4, rb(R_FRONT, 0.0), R_FRONT, L_OUT, ST),
			_t(0.27, 0.3, 22, -8, rb(R_LHIGH, 20.0), R_LHIGH, L_OUT, L),
			_t(0.36, 0.3, 24, -8, rb(R_LHIGH, 20.0), R_LHIGH, L_OUT, L),
			_t(0.5, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
		]},
		# 4 Senpū: kol göğüste çapraz (ağız sağdan dışa taşar), çömelip tam tur döner — ağız çevreyi biçer
		{"len": 0.62, "hit": 0.3, "extra_hits": [0.4], "extra_radius": 2.2, "keys": [
			_t(0.0, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
			_t(0.12, 0.52, 30, 14, rb(R_CHEST, 75.0), R_CHEST, L_HANG, CR),
			_t(0.2, 0.56, 120, 16, rb(R_CHEST, 80.0), R_CHEST, L_OUT, W),
			_t(0.3, 0.56, 230, 16, rb(R_CHEST, 80.0), R_CHEST, L_OUT, W),
			_t(0.42, 0.52, 360, 12, rb(R_CHEST, 80.0), R_CHEST, L_OUT, W),
			_t(0.62, 0.36, 360, 4, RDY, R_READY, L_GUARD, W),
		]},
		# 5 Otoshi: yumruk başın üstüne kalkar, ağız aşağı-öne -> çekiç gibi aşağı saplama, ağırlık öne
		{"len": 0.55, "hit": 0.27, "keys": [
			_t(0.0, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
			_t(0.14, 0.26, -10, -10, rb(R_HIGH, 0.0, Vector3(0, -0.5, 1)), R_HIGH, L_POINT, BK),
			_t(0.21, 0.24, -12, -12, rb(R_HIGH, 0.0, Vector3(0, -0.5, 1)), R_HIGH, L_POINT, BK),
			_t(0.27, 0.56, 8, 28, rb(R_STAB, -25.0), R_STAB, L_BACK, L),
			_t(0.38, 0.58, 8, 28, rb(R_STAB, -25.0), R_STAB, L_BACK, L),
			_t(0.55, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
		]},
		# 6 Ushiro-zuki (bitiriş): yarım tur dönüp rakibe sırt verir, dirsek kalçada -> ağız koltuk altından geriye saplanır (bekler)
		#   -> dönerek çekip yatay kesik
		{"len": 1.0, "hit": 0.36, "extra_hits": [0.7], "extra_radius": 2.0, "keys": [
			_t(0.0, 0.36, 0, 4, RDY, R_READY, L_GUARD, W),
			_t(0.16, 0.42, 120, 8, rb(R_TUCK, 0.0, Vector3(-0.4, -0.3, -1)), R_TUCK, L_GUARD, CR),
			_t(0.26, 0.46, 180, 10, rb(R_TUCK, 0.0, Vector3(-0.4, -0.3, -1)), R_TUCK, L_GUARD, W),
			_t(0.36, 0.52, 180, 18, rb(R_BACKSTAB, 0.0, Vector3(-0.3, 0, -1)), R_BACKSTAB, L_POINT, W),
			_t(0.56, 0.54, 180, 20, rb(R_BACKSTAB, 0.0, Vector3(-0.3, 0, -1)), R_BACKSTAB, L_POINT, W),
			_t(0.63, 0.5, 250, 16, Vector3(-0.9, 0.0, -0.4), R_SIDE, L_OUT, W),   # dönerken ağız dışa açık (gövdeden geçmez)
			_t(0.7, 0.46, 330, 14, Vector3(-0.8, 0.2, 0.55), R_SIDE, L_OUT, L),
			_t(0.8, 0.44, 360, 12, Vector3(-0.8, 0.2, 0.55), R_SIDE, L_OUT, L),
			_t(1.0, 0.36, 360, 4, RDY, R_READY, L_GUARD, W),
		]},
	]
	# dönüş: son vuruştan bekleme pozuna giderken ağız önce dışa-aşağı açılır, sonra arkaya kalkar (ölçüm: düz geçişte ağız kalçanın
	# içinden geçiyordu, 14 cm)
	var OUT := Vector3(-0.85, 0.15, 0.5)
	for st in out:
		var ks: Array = st["keys"]
		var last: Dictionary = ks[ks.size() - 1]
		var mid: Dictionary = last.duplicate(true)
		mid["t"] = float(last["t"]) - 0.08
		mid["blade"] = OUT.normalized()
		ks.insert(ks.size() - 1, mid)
	return out
