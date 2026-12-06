extends RefCounted
## Gövde mekaniği anahtar animasyonu (2026-12-05): uzuv açısı yerine gövde zinciri tarif edilir — kalça konumu/dönüşü,
## göğüs dönüşü, öne/yana eğilme, ayakların yerdeki konumu (topuk kalkışı, ayak dönüşü), yumruğun hedefi. Kollar ve bacaklar
## iki kemik IK ile hedefe uzanır; kemikler DİNLENME pozundan kurulur (alttaki klibin burulması taşınmaz), dirsek/diz menteşesi
## doğru düzlemde bükülür. Kaynak: video kare tarifi (_tmp/ed/temel_desc.md).
##
## Anahtar alanları (yetişkin metre / derece; boy oranıyla ölçeklenir). Model uzayı: +Z ön, +X karakterin solu, +Y yukarı.
##  t        zaman
##  hip      kalça kayması (dinlenmeye göre)            hy  kalça dönüşü (+ = sola döner, sağ kalça öne)
##  cy       göğüs dönüşü (mutlak)                       ln  öne eğilme (+ öne)      rl  yana yatma (+ sağa)
##  hdy/hdp  baş dönüşü / eğimi (mutlak; yoksa göğüsten türetilir)
##  lf / rf  ayak bileği (topuk yerdeyken) konumu       lfh/rfh topuk kalkışı (derece)  lfy/rfy ayak ucu dönüşü (+ sola)
##  lk / rk  diz yönü ipucu (yoksa ayak ucu yönü)
##  lh / rh  el: {"c": göğüs çerçevesinde konum} ya da {"r": model yönü, "e": uzanma 0..1} ; "el": dirsek yönü (göğüs çerç.),
##           "pm": avuç yönü (model)

var _s := -1.0
var _sk: Skeleton3D = null
var _len := {}
var _spr := {}
var _land := {}   # iniş çöküşü durumu
var _fs := {}     # takip yayları: ad -> [değer, hız]
var _prev_t := -1.0
var dbg_joint := {}   # ölçüm: eklem açıları (derece) — anatomik sınır denetimi
var dbg_err := -1.0   # ölçüm: son karede ağırlık merkezinin basan ayaktan yatay uzaklığı (m; iki ayak yerdeyse -1)
static var dbg_dump := false   # ölçüm aracı: poz kurulduktan hemen sonra kemik konumları (modifier dışında okunamaz)
var dbg_pose := {}
var eff_w := {}
## AYAK KİLİDİ (kural: basan ayak ASLA kaymaz): yerdeki ayak dünyada çakılı kalır; gövde ondan çok uzaklaşırsa (yaklaşma, hedefe
## çarpıp durma, geçiş) ayak kalkıp kısa bir adımla yeni yerine basar. Kalkan ayak kilit farkını havada eritir.
var _lk := {}
var _lk_frame := -10
const LOCK_STEP := 0.2     # bu kadar uzaklaşınca adım (yetişkin m)
const LOCK_STEP_T := 0.13  # adım süresi
func _foot_lock(ov, sk: Skeleton3D, p: String, ank: Vector3, dt: float) -> Vector3:
	var fr := Engine.get_process_frames()
	if fr - _lk_frame > 3:
		_lk.clear()   # anahtar animasyon yeni başladı (aradaki kareler başka sistemdeydi)
	_lk_frame = fr
	var gt: Transform3D = sk.global_transform
	var tw: Vector3 = gt * ank
	var st: Dictionary = _lk.get(p, {})
	if not st.has("d"):
		# ilk kare (bekleme klibinden geçiş): ayak şu an nerede duruyorsa oradan başlar — gerekirse adımla duruşa geçer
		var fb: int = ov._fb(sk, "LeftFoot" if p == "l" else "RightFoot")
		if fb >= 0:
			st["d"] = gt * sk.get_bone_global_pose(fb).origin
	var disp: Vector3 = tw
	var planted: bool = ank.y < 0.02 * _s
	if planted:
		if st.has("stp"):
			st["stp"] = float(st["stp"]) + dt / LOCK_STEP_T
			var u: float = minf(1.0, float(st["stp"]))
			disp = (st["from"] as Vector3).lerp(tw, u * u * (3.0 - 2.0 * u)) + Vector3.UP * (0.07 * _s * sin(PI * u))
			if u >= 1.0:
				st.erase("stp")
				st["a"] = tw
		else:
			if not st.has("a"):
				var prev = st.get("d", null)
				if prev != null and Vector2((prev as Vector3).x - tw.x, (prev as Vector3).z - tw.z).length() < LOCK_STEP * _s:
					st["a"] = prev
				elif prev != null:
					st["stp"] = 0.0   # uzakta: oradan adımla gel (ışınlanma yok)
					st["from"] = Vector3((prev as Vector3).x, tw.y, (prev as Vector3).z)
				else:
					st["a"] = tw
			var a: Vector3 = st.get("a", tw)
			if st.has("stp"):
				disp = st["from"]
			elif Vector2(a.x - tw.x, a.z - tw.z).length() > LOCK_STEP * _s:
				st["stp"] = 0.0
				st["from"] = Vector3(a.x, tw.y, a.z)
				st.erase("a")
				disp = Vector3(a.x, tw.y, a.z)
			else:
				disp = Vector3(a.x, tw.y, a.z)
	else:
		# havada: kilit farkı erir (iniş yeri anahtarın yeri)
		if st.has("a") or st.has("stp"):
			var prev2 = st.get("d", tw)
			st["off"] = (prev2 as Vector3) - tw
			st.erase("a")
			st.erase("stp")
		var off: Vector3 = st.get("off", Vector3.ZERO)
		off *= exp(-dt * 16.0)
		st["off"] = off
		disp = tw + off
	st["d"] = disp
	_lk[p] = st
	return gt.affine_inverse() * disp   # vuran uzuv dünya konumları (wriL/wriR/ankL/ankR), her kare
const DUMP_BONES := ["LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot", "LeftToes", "RightToes", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "Neck", "Head", "Hips", "UpperChest"]
var _bal := Vector3.ZERO   # denge: tek ayakta kalçanın basan ayağa kayması (model uzayı, yatay)

## Kütle payları (kemik başlangıç noktası ya da iki kemiğin ortası): ağırlık merkezi tahmini
const MASS := [["Hips", "", 0.15], ["Spine", "", 0.1], ["Chest", "", 0.15], ["UpperChest", "", 0.1], ["Head", "", 0.08],
	["LeftUpperArm", "LeftLowerArm", 0.03], ["RightUpperArm", "RightLowerArm", 0.03], ["LeftLowerArm", "LeftHand", 0.025], ["RightLowerArm", "RightHand", 0.025],
	["LeftUpperLeg", "LeftLowerLeg", 0.1], ["RightUpperLeg", "RightLowerLeg", 0.1], ["LeftLowerLeg", "LeftFoot", 0.045], ["RightLowerLeg", "RightFoot", 0.045]]

const TORSO := [["Hips", 0.0, 0.15, 0.3], ["Spine", 0.3, 0.45, 0.6], ["Chest", 0.65, 0.75, 0.85], ["UpperChest", 1.0, 1.0, 1.0]]


func _measure(ov, sk: Skeleton3D) -> void:
	_sk = sk
	_spr.clear()
	var hb: int = ov._fb(sk, "Hips")
	_s = maxf(0.3, sk.get_bone_global_rest(hb).origin.y / 0.995) if hb >= 0 else 1.0
	for side in ["Left", "Right"]:
		var g = func(b: String) -> Vector3: return sk.get_bone_global_rest(ov._fb(sk, side + b)).origin
		_len[side + "a"] = (g.call("UpperArm") as Vector3).distance_to(g.call("LowerArm"))
		_len[side + "b"] = (g.call("LowerArm") as Vector3).distance_to(g.call("Hand"))
		_len[side + "th"] = (g.call("UpperLeg") as Vector3).distance_to(g.call("LowerLeg"))
		_len[side + "sh"] = (g.call("LowerLeg") as Vector3).distance_to(g.call("Foot"))
		var tb: int = ov._fb(sk, side + "Toes")
		var fo: Vector3 = g.call("Foot")
		var to: Vector3 = sk.get_bone_global_rest(tb).origin if tb >= 0 else fo + Vector3(0, 0, 0.15)
		_len[side + "ft"] = Vector2(to.x - fo.x, to.z - fo.z).length()
		_len[side + "ay"] = fo.y


static func _cr(a, b, c, d, u: float):
	return 0.5 * ((b * 2.0) + (c - a) * u + (a * 2.0 - b * 5.0 + c * 4.0 - d) * u * u + (b * 3.0 - a - c * 3.0 + d) * u * u * u)


static func _f(k: Dictionary, n: String, def := 0.0) -> float:
	return float(k.get(n, def))


static func _v(k: Dictionary, n: String, def := Vector3.ZERO) -> Vector3:
	return k.get(n, def)


static func _rot(yaw: float, pitch: float, roll: float) -> Basis:
	# önce dönüş, sonra eğilme MODEL eksenlerinde: gövde göğsün baktığı yana değil rakibe (model önü) eğilir
	return Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.BACK, deg_to_rad(roll)) * Basis(Vector3.UP, deg_to_rad(yaw))


## Kemiğin MODEL uzayındaki yönelimini dinlenmeye göre "rot" kadar döndürülmüş hâle kur (ebeveyn şu anki pozuyla)
func _set_global(sk: Skeleton3D, bi: int, want: Basis, w: float) -> void:
	var par := sk.get_bone_parent(bi)
	var pg: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY
	var loc := (pg.inverse() * want.orthonormalized()).get_rotation_quaternion()
	sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi).slerp(loc, clampf(w, 0.0, 1.0)))


func _rest_g(sk: Skeleton3D, bi: int) -> Basis:
	return sk.get_bone_global_rest(bi).basis.orthonormalized()


## Kemiği yöne çevir: dinlenmedeki doğrultusu (Y) "dir"e en kısa yayla, sonra kendi ekseni etrafında dinlenmedeki "ref_rest"
## ekseni "ref_want"e bakacak kadar burulur (menteşe düzlemi / avuç yönü)
func _aim(sk: Skeleton3D, bi: int, dir: Vector3, ref_rest: Vector3, ref_want: Vector3, w: float) -> void:
	var rg := _rest_g(sk, bi)
	var d := dir.normalized()
	var b1 := Basis(Quaternion(rg.y.normalized(), d)) * rg
	var f_now := Basis(Quaternion(rg.y.normalized(), d)) * ref_rest
	var a := f_now - d * f_now.dot(d)
	var bw := ref_want - d * ref_want.dot(d)
	if a.length() > 0.001 and bw.length() > 0.001:
		var ang := a.normalized().signed_angle_to(bw.normalized(), d)
		b1 = Basis(d, ang) * b1
	_set_global(sk, bi, b1, w)


## Takip yayı: hedefe yaylı yaklaşır, az sönümle hafifçe aşar (k sertlik, z sönüm oranı)
func _fol(n: String, target: float, k: float, z: float, dt: float) -> float:
	if not _fs.has(n) or dt <= 0.0:
		_fs[n] = [target, 0.0]
		return target
	var st: Array = _fs[n]
	var x: float = st[0]
	var pt: float = st[2] if st.size() > 2 else target
	if absf(target - pt) > 180.0:   # HEDEF tek karede tam tur atladıysa (dönerek tekme -390 → duruş -30) yay geri sarmasın
		x += 360.0 * roundf((target - pt) / 360.0)
	var v: float = st[1]
	var sub := maxi(1, int(ceil(dt / 0.008)))   # sabit küçük adım: alt-tab (arka planda 10 FPS) büyük karede yay patlayıp omurgayı tam tur döndürüyordu (kafa gövdeye gömülürdü)
	var h := dt / float(sub)
	for i in sub:
		v += (k * (target - x) - 2.0 * z * sqrt(k) * v) * h
		x += v * h
	_fs[n] = [x, v, target]
	return x


var _idle_t := 0.0
var idle_k := []
const TemelBM = preload("res://scripts/combat/temel_bm.gd")


## Dövüş bekleme duruşu: döngülü sekme anahtarları aynı gövde mekaniğiyle (kombo sonu duruşla aynı → dikişsiz geçiş)
func idle(ov, sk: Skeleton3D, w: float, dt: float, ks_in: Array = []) -> void:
	var ks: Array = ks_in if ks_in.size() > 1 else TemelBM.idle_keys()   # tarzın kendi savaş duruşu (TemelBM.stance_keys)
	var L: float = ks[ks.size() - 1]["t"]
	_idle_t = fmod(_idle_t + dt, L)
	var n := ks.size()
	var i := 0
	while i < n - 2 and ks[i + 1]["t"] <= _idle_t:
		i += 1
	var k1: Dictionary = ks[i]
	var k2: Dictionary = ks[i + 1]
	var k0: Dictionary = ks[i - 1] if i > 0 else ks[n - 2]
	var k3: Dictionary = ks[i + 2] if i + 2 < n else ks[1]
	var u := clampf((_idle_t - k1["t"]) / maxf(0.001, k2["t"] - k1["t"]), 0.0, 1.0)
	idle_k = [k1, k2, u]   # silahlı duruş: ağız yönü aynı anahtarlardan (PoseOverlay._bm_blade)
	apply(ov, sk, k0, k1, k2, k3, u, w, dt, true)


func apply(ov, sk: Skeleton3D, k0: Dictionary, k1: Dictionary, k2: Dictionary, k3: Dictionary, u: float, w: float, dt: float, chain: bool) -> void:
	if sk != _sk or _s < 0.0:
		_measure(ov, sk)
	if not chain and ov.key_t < 0.03:
		_spr.clear()
		_fs.clear()
		_land.clear()
		_bal = Vector3.ZERO
	var s := _s
	var sc := {}
	for n in ["hy", "cy", "ln", "rl", "lfh", "rfh", "lfy", "rfy"]:
		sc[n] = float(_cr(_f(k0, n), _f(k1, n), _f(k2, n), _f(k3, n), u))
	var hy: float = sc["hy"]
	var cy: float = sc["cy"]
	var ln: float = sc["ln"]
	var rl: float = sc["rl"]
	var hdy := float(_cr(_f(k0, "hdy", _f(k0, "cy") * 0.25), _f(k1, "hdy", _f(k1, "cy") * 0.25), _f(k2, "hdy", _f(k2, "cy") * 0.25), _f(k3, "hdy", _f(k3, "cy") * 0.25), u))
	var hdp := float(_cr(_f(k0, "hdp", 4.0), _f(k1, "hdp", 4.0), _f(k2, "hdp", 4.0), _f(k3, "hdp", 4.0), u))
	# CANLILIK (ortak, her harekette): kalça önden gider; göğüs ve baş onu yaylı gecikmeyle izler ve hedefi hafifçe AŞIP oturur
	# (takip / follow-through). Ayak yere basınca kalça ağırlıkla çöküp toparlanır (iniş).
	# ÖLÇÜLMÜŞ anahtar ("m"): gerçek hareketin gecikmesi / aşması zaten içinde; yay, iniş çöküşü, denge kayması eklenmez
	var meas: bool = k1.get("m", false)
	if not meas:
		cy = _fol("cy", cy, 900.0, 0.42, dt)
		ln = _fol("ln", ln, 700.0, 0.45, dt)
		rl = _fol("rl", rl, 700.0, 0.45, dt)
		hdy = _fol("hdy", hdy, 420.0, 0.5, dt)
		hdp = _fol("hdp", hdp, 420.0, 0.5, dt)
	hdy = clampf(hdy, cy - 85.0, cy + 85.0)   # boyun dönüşü göğse göre en çok 85° (yay aşması boynu koparmasın)
	dbg_joint["bas_yaw"] = hdy
	dbg_joint["gogus_yaw"] = cy
	var land := 0.0
	for p in ["l", "r"]:
		var fy: float = _cr(_v(k0, p + "f"), _v(k1, p + "f"), _v(k2, p + "f"), _v(k3, p + "f"), u).y
		var was: float = float(_land.get(p, 0.0))
		if was > 0.06 and fy < 0.02:
			_land["v"] = float(_land.get("v", 0.0)) - minf(was, 0.5) * 2.2   # inişte kalçaya aşağı hız (yükseklikle orantılı)
		_land[p] = fy
	if dt > 0.0 and not meas:
		var ly: float = float(_land.get("y", 0.0))
		var lv: float = float(_land.get("v", 0.0))
		var lsub := maxi(1, int(ceil(dt / 0.008)))   # büyük karede (arka plan 10 FPS) patlamasın
		var lh := dt / float(lsub)
		for _i in lsub:
			lv += (-260.0 * ly - 2.0 * 0.55 * sqrt(260.0) * lv) * lh
			ly += lv * lh
		_land["y"] = ly
		_land["v"] = lv
		land = ly
	var hip: Vector3 = _cr(_v(k0, "hip"), _v(k1, "hip"), _v(k2, "hip"), _v(k3, "hip"), u) * s + _bal + Vector3(0, land * s, 0)
	# --- gövde: kalça konumu + kalçadan göğse dağılan dönüş / eğilme (kinetik zincir anahtarlarda: kalça önce, göğüs sonra)
	var hb: int = ov._fb(sk, "Hips")
	if hb < 0:
		return
	var par := sk.get_bone_parent(hb)
	var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY
	var hp: Vector3 = sk.get_bone_rest(hb).origin + pb.inverse() * hip
	sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb).lerp(hp, w))
	# leğen kendi başına eğilip yatabilir (pp öne/geri, pr yana; gerçek döner tekmede leğen ~50° yana yatar, 20° geri);
	# omurga leğenden göğse doğru kademeyle geçer. Verilmezse eski dağılım (ln/rl'nin payı)
	var pp: float = float(_cr(_f(k0, "pp", _f(k0, "ln") * 0.15), _f(k1, "pp", _f(k1, "ln") * 0.15), _f(k2, "pp", _f(k2, "ln") * 0.15), _f(k3, "pp", _f(k3, "ln") * 0.15), u))
	var pr: float = float(_cr(_f(k0, "pr", _f(k0, "rl") * 0.3), _f(k1, "pr", _f(k1, "rl") * 0.3), _f(k2, "pr", _f(k2, "rl") * 0.3), _f(k3, "pr", _f(k3, "rl") * 0.3), u))
	var own: bool = k1.has("pp") or k2.has("pp") or k1.has("pr") or k2.has("pr")
	dbg_joint["legen_egim"] = pp
	dbg_joint["legen_yana"] = pr
	for e in TORSO:
		var bi: int = ov._fb(sk, e[0])
		if bi < 0:
			continue
		if own:
			# leğen kendi eksenlerinde (dönük leğenin kendi yanı / önü), omurga leğenden göğse küresel geçiş
			var qp := Quaternion(Basis(Vector3.UP, deg_to_rad(hy)) * Basis(Vector3.RIGHT, deg_to_rad(pp)) * Basis(Vector3.BACK, deg_to_rad(pr)))
			var qc := Quaternion(_rot(cy, ln, rl))
			_set_global(sk, bi, Basis(qp.slerp(qc, float(e[1]))) * _rest_g(sk, bi), w)
			continue
		var yaw: float = hy + (cy - hy) * float(e[1])
		var tp := (float(e[2]) - 0.15) / 0.85
		var tr := (float(e[3]) - 0.3) / 0.7
		_set_global(sk, bi, _rot(yaw, lerpf(pp, ln, tp), lerpf(pr, rl, tr)) * _rest_g(sk, bi), w)
	var nb: int = ov._fb(sk, "Neck")
	if nb >= 0:
		_set_global(sk, nb, _rot(lerpf(cy, hdy, 0.5), lerpf(ln, hdp, 0.5), rl * 0.5) * _rest_g(sk, nb), w)
	var hdb: int = ov._fb(sk, "Head")
	if hdb >= 0:
		_set_global(sk, hdb, _rot(hdy, hdp, rl * 0.2) * _rest_g(sk, hdb), w)
	# --- bacaklar: ayak bileği hedefi (topuk kalkınca bilek parmak ekleminin etrafında yükselir), diz ayak ucu yönünde
	for side in ["Left", "Right"]:
		var p := "l" if side == "Left" else "r"
		var ank: Vector3 = _cr(_v(k0, p + "f"), _v(k1, p + "f"), _v(k2, p + "f"), _v(k3, p + "f"), u) * s
		ank += _bal * clampf((ank.y / s - 0.02) / 0.08, 0.0, 1.0)   # havadaki ayak gövdeyle taşınır (denge kayması)
		if (meas or k1.get("fl", false)) and ov.grounded:
			ank = _foot_lock(ov, sk, p, ank, dt)   # "fl": elle kurulan / çevrilen silah anahtarlarında da basan ayak kaymaz
		_leg(ov, sk, side, ank, sc[p + "fh"], sc[p + "fy"], hy, [k0, k1, k2, k3], u, w)
	# --- omuzlar dinlenmede (alttaki klibin omuz silkmesi taşınmaz), sonra kollar
	var ucb: int = ov._fb(sk, "UpperChest")
	var ucg: Transform3D = sk.get_bone_global_pose(ucb)
	var crot: Basis = ucg.basis.orthonormalized() * _rest_g(sk, ucb).inverse()
	for side in ["Left", "Right"]:
		var p := "l" if side == "Left" else "r"
		var sb: int = ov._fb(sk, side + "Shoulder")
		var pts := []
		var els := []
		var pms := []
		var reach := 0.0
		var msh: bool = k1.has(p + "sp") and sb >= 0
		if msh:
			# ölçülmüş omuz kuşağı ÖNCE kurulur: el hedefi omuz ekleminin yeni yerinden hesaplanır (yoksa hedef kayar)
			var sg0 := 1.0 if side == "Left" else -1.0
			var spro0 := float(_cr(_f(k0, p + "sp"), _f(k1, p + "sp"), _f(k2, p + "sp"), _f(k3, p + "sp"), u))
			var sel0 := float(_cr(_f(k0, p + "se"), _f(k1, p + "se"), _f(k2, p + "se"), _f(k3, p + "se"), u))
			_set_global(sk, sb, crot * Basis(Vector3.UP, deg_to_rad(-sg0 * spro0)) * Basis(Vector3.BACK, deg_to_rad(sg0 * sel0)) * _rest_g(sk, sb), w)
		for k in [k0, k1, k2, k3]:
			var r: Array = _hand(ov, sk, side, k.get(p + "h", {}), ucg.origin, crot)
			pts.append(r[0])
			els.append(r[1])
			pms.append(r[2])
		var tgt: Vector3 = _cr(pts[0], pts[1], pts[2], pts[3], u)
		var elb: Vector3 = _cr(els[0], els[1], els[2], els[3], u)
		var pm: Vector3 = _cr(pms[0], pms[1], pms[2], pms[3], u)
		if dt > 0.0 and not meas:
			tgt = ov._spring("bm_" + p, tgt, 34.0, 0.8, dt)
		if sb >= 0 and not msh:
			# tam uzanmada omuz öne çıkar ve kalkar (çene korunur, menzil artar)
			var sh0: Vector3 = sk.get_bone_global_pose(ov._fb(sk, side + "UpperArm")).origin
			var al: float = (_len[side + "a"] + _len[side + "b"])
			reach = clampf((sh0.distance_to(tgt) / al - 0.8) / 0.25, 0.0, 1.0)
			var sg := 1.0 if side == "Left" else -1.0
			var spro := 16.0 * reach
			var sel := 12.0 * reach
			_set_global(sk, sb, crot * Basis(Vector3.UP, deg_to_rad(-sg * spro)) * Basis(Vector3.BACK, deg_to_rad(sg * sel)) * _rest_g(sk, sb), w)
		_arm(ov, sk, side, tgt, crot * elb, pm, w)
	ov._fs_fist = {"Left": 1.0, "Right": 1.0}
	_balance(ov, sk, k0, k1, k2, k3, u, dt)
	if meas:
		_bal = Vector3.ZERO   # ölçülen denge gerçek; dbg_err yalnız ölçüm için kalır
	# TEMAS: el / ayak bileklerinin dünya konumu (vuruş isabeti gerçek uzuvdan; Combat.contact_pt)
	var gt: Transform3D = sk.global_transform
	for q in [["wriL", "LeftHand"], ["wriR", "RightHand"], ["ankL", "LeftFoot"], ["ankR", "RightFoot"]]:
		var bq: int = ov._fb(sk, q[1])
		if bq >= 0:
			eff_w[q[0]] = gt * sk.get_bone_global_pose(bq).origin
	if dbg_dump:
		for bn in DUMP_BONES:
			var bi: int = ov._fb(sk, bn)
			dbg_pose[bn] = sk.get_bone_global_pose(bi).origin if bi >= 0 else Vector3.ZERO


## Denge: bir ayak yerden kesildikçe vücudun ağırlık merkezi basan ayağın (topuk-parmak arası) üstüne gelir — kalça o yana
## kayar (sonraki karede uygulanır, yaylı). İki ayak yerdeyken düzeltme söner. Bütün gövde mekaniği hareketlerinde otomatik.
func _balance(ov, sk: Skeleton3D, k0: Dictionary, k1: Dictionary, k2: Dictionary, k3: Dictionary, u: float, dt: float) -> void:
	if dt <= 0.0:
		return
	var lift := {}
	for p in ["l", "r"]:
		var a: Vector3 = _cr(_v(k0, p + "f"), _v(k1, p + "f"), _v(k2, p + "f"), _v(k3, p + "f"), u)
		lift[p] = clampf((a.y - 0.02) / 0.08, 0.0, 1.0)   # 2 cm üstü kalkıyor, 10 cm'de tamamen havada
	var air: float = maxf(lift["l"], lift["r"])
	if air <= 0.0 or (lift["l"] > 0.5 and lift["r"] > 0.5):
		_bal = _bal.lerp(Vector3.ZERO, clampf(dt * 8.0, 0.0, 1.0))
		dbg_err = -1.0
		return
	var stand := "Left" if lift["l"] < lift["r"] else "Right"
	var com := Vector3.ZERO
	var m := 0.0
	for e in MASS:
		var a: int = ov._fb(sk, e[0])
		if a < 0:
			continue
		var q: Vector3 = sk.get_bone_global_pose(a).origin
		if e[1] != "":
			var b: int = ov._fb(sk, e[1])
			if b >= 0:
				q = (q + sk.get_bone_global_pose(b).origin) * 0.5
		com += q * float(e[2])
		m += float(e[2])
	com /= maxf(m, 0.001)
	var fa: Vector3 = sk.get_bone_global_pose(ov._fb(sk, stand + "Foot")).origin
	var tb: int = ov._fb(sk, stand + "Toes")
	var sup: Vector3 = (fa + sk.get_bone_global_pose(tb).origin) * 0.5 if tb >= 0 else fa
	var err := Vector3(sup.x - com.x, 0.0, sup.z - com.z) * air
	dbg_err = Vector2(sup.x - com.x, sup.z - com.z).length() if air > 0.99 else -1.0
	_bal = (_bal + err * clampf(dt * 14.0, 0.0, 1.0)).limit_length(0.45 * _s)


## El tarifi -> [bilek konumu (model), dirsek ipucu (göğüs çerç.), avuç yönü (model)]
func _hand(ov, sk: Skeleton3D, side: String, h: Dictionary, uc: Vector3, crot: Basis) -> Array:
	var sg := 1.0 if side == "Left" else -1.0
	var el: Vector3 = h.get("el", Vector3(0.45 * sg, -1.0, -0.25))
	var inward := Vector3(-sg, 0, 0)
	if h.has("r"):
		var sh: Vector3 = sk.get_bone_global_pose(ov._fb(sk, side + "UpperArm")).origin
		var al: float = (_len[side + "a"] + _len[side + "b"])
		var p: Vector3 = sh + (h["r"] as Vector3).normalized() * al * float(h.get("e", 0.95))
		if h.has("em"):
			el = crot.inverse() * (h["em"] as Vector3)   # ölçülmüş dirsek yönü model uzayında (göğüs kalibrasyonundan bağımsız)
		return [p, el, h.get("pm", (inward * 0.45 + Vector3.DOWN).normalized())]
	var c: Vector3 = h.get("c", Vector3(0.09 * sg, 0.16, 0.2))
	return [uc + crot * (c * _s), el, h.get("pm", crot * (inward * 0.9 + Vector3(0, -0.2, -0.35)).normalized())]


func _arm(ov, sk: Skeleton3D, side: String, tgt: Vector3, pole: Vector3, palm: Vector3, w: float) -> void:
	var ub: int = ov._fb(sk, side + "UpperArm")
	var lb: int = ov._fb(sk, side + "LowerArm")
	var hb: int = ov._fb(sk, side + "Hand")
	if ub < 0 or lb < 0:
		return
	var S: Vector3 = sk.get_bone_global_pose(ub).origin
	var a: float = S.distance_to(sk.get_bone_global_pose(lb).origin)   # canlı boy (çocuk / kas ölçeği)
	var b: float = sk.get_bone_global_pose(lb).origin.distance_to(sk.get_bone_global_pose(hb).origin) if hb >= 0 else _len[side + "b"]
	var d := tgt - S
	var dist := clampf(d.length(), 0.05, a + b - 0.003)
	var dn := d.normalized()
	var perp := pole - dn * pole.dot(dn)
	if perp.length() < 0.001:
		perp = Vector3.DOWN
	perp = perp.normalized()
	var cos_a := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var E := S + (dn * cos_a + perp * sqrt(1.0 - cos_a * cos_a)) * a
	var H := S + dn * dist
	# üst kol: dinlenmede ön (+Z) = dirseğin büküldüğü yön -> ön kolun gittiği yan
	var fold := (H - E) - (E - S).normalized() * (H - E).dot((E - S).normalized())
	if fold.length() < 0.01:
		fold = -perp
	_aim(sk, ub, E - S, Vector3.BACK, fold, w)
	# ön kol: dinlenmede avuç aşağı (-Y)
	_aim(sk, lb, H - sk.get_bone_global_pose(lb).origin, Vector3.DOWN, palm, w)
	if hb >= 0:
		sk.set_bone_pose_rotation(hb, sk.get_bone_pose_rotation(hb).slerp(sk.get_bone_rest(hb).basis.get_rotation_quaternion(), w))


func _leg(ov, sk: Skeleton3D, side: String, ank_flat: Vector3, heel: float, fyaw: float, hy: float, ks: Array, u: float, w: float) -> void:
	var ub: int = ov._fb(sk, side + "UpperLeg")
	var lb: int = ov._fb(sk, side + "LowerLeg")
	var fb: int = ov._fb(sk, side + "Foot")
	var tb: int = ov._fb(sk, side + "Toes")
	if ub < 0 or lb < 0 or fb < 0:
		return
	# ayak yönü kalçanın dönüş sınırında (sol: iç 40 / dış 45, sağ tersi): ayak bacaktan bağımsız dönemez
	var rel := wrapf(fyaw - hy, -180.0, 180.0)
	fyaw = hy + clampf(rel, -60.0, 60.0)   # gerçek tekme ölçümünde basan bacak ~60°
	var yb := Basis(Vector3.UP, deg_to_rad(fyaw))
	var fwd := yb * Vector3.BACK
	var fl: float = _len[side + "ft"]
	ank_flat.y += _len[side + "ay"]
	var hr := deg_to_rad(heel)          # eksi: ayak ucu yukarı (havadaki ayak, ön tekmede taban öne)
	var h := maxf(0.0, hr)
	var ball := ank_flat + fwd * fl
	var ank := ball - fwd * fl * cos(h) + Vector3.UP * fl * sin(h)
	var S: Vector3 = sk.get_bone_global_pose(ub).origin
	var a: float = S.distance_to(sk.get_bone_global_pose(lb).origin)
	var b: float = sk.get_bone_global_pose(lb).origin.distance_to(sk.get_bone_global_pose(fb).origin)
	var d := ank - S
	dbg_joint[side + "_ayak_yuk"] = ank.y
	dbg_joint[side + "_hedef"] = ank
	dbg_joint[side + "_kalca_ek"] = S
	dbg_joint["bal"] = _bal
	var dist := clampf(d.length(), 0.05, a + b - 0.003)
	var dn := d.normalized()
	var p := "l" if side == "Left" else "r"
	# diz ayak ucunun baktığı yöne bakar: ayağın yönü bacağın kalçadan dönmesiyle gelir (bilek burulmaz)
	# DİZ (anatomi): diz kapağının yönünü elle verilen bir yön değil KALÇA belirler. Kalçadan ayağa uzanan bacak çizgisine
	# göre "nötr" diz kapağı = leğenin önü, leğenin aşağısından bacak çizgisine en kısa dönüşle taşınmış hâli (uyluk öne
	# kalkınca kapak yukarı, ayakta öne bakar). Üstüne yalnız kalçanın uyluk ekseni dönüşü eklenir (yerde ayağın yönü,
	# havada "kr" anahtarı; ±60). Diz yalnız bu düzlemde, kapağın tersine bükülür: ters / yana bükülme kurulamaz.
	var PB: Basis = Basis(Vector3.UP, deg_to_rad(hy))   # leğenin baktığı yön (yana yatış diz yönünü kaydırmaz)
	var pdown: Vector3 = Vector3.DOWN
	var neutral_k: Vector3
	if pdown.dot(dn) < -0.98:
		neutral_k = PB * Vector3.BACK
	else:
		neutral_k = Basis(Quaternion(pdown, dn)) * (PB * Vector3.BACK)
	# yerdeki ayakta dönüş ayağın yönünden; havadaki bacakta nötr (kapak bacağın kalkış yönünde), "kr" ile değişir
	var gnd: float = 1.0 - clampf((ank_flat.y - _len[side + "ay"] - 0.02) / 0.1, 0.0, 1.0)
	var krot := clampf(wrapf(fyaw - hy, -180.0, 180.0), -60.0, 60.0) * gnd
	if ks[1].has(p + "kr") or ks[2].has(p + "kr"):
		krot = clampf(float(_cr(_f(ks[0], p + "kr", krot), _f(ks[1], p + "kr", krot), _f(ks[2], p + "kr", krot), _f(ks[3], p + "kr", krot), u)), -60.0, 60.0)
	dbg_joint[side + "_kalca_donus"] = krot
	var pole: Vector3 = Basis(dn, -deg_to_rad(krot)) * neutral_k
	var perp := pole - dn * pole.dot(dn)
	if perp.length() < 0.001:
		perp = PB * Vector3.BACK
	perp = perp.normalized()
	var cos_a := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var K := S + (dn * cos_a + perp * sqrt(1.0 - cos_a * cos_a)) * a
	dbg_joint[side + "_diz_yon"] = perp
	dbg_joint[side + "_diz_nok"] = K
	dbg_joint[side + "_diz"] = 180.0 - rad_to_deg(acos(clampf((a * a + b * b - dist * dist) / (2.0 * a * b), -1.0, 1.0)))
	_aim(sk, ub, K - S, Vector3.BACK, perp, w)
	_aim(sk, lb, (S + dn * dist) - sk.get_bone_global_pose(lb).origin, Vector3.BACK, perp, w)
	dbg_joint[side + "_diz_gercek"] = sk.get_bone_global_pose(lb).origin
	dbg_joint[side + "_kalca_gercek"] = sk.get_bone_global_pose(ub).origin
	dbg_joint[side + "_ayak_gercek"] = sk.get_bone_global_pose(fb).origin
	# ayak bileği GERÇEK EKLEM: ayak baldıra bağlı; yalnız menteşe ekseninde (aşağı 65° / yukarı 25°) bükülür ve baldır
	# ekseninde en çok 25° burulur. Hedef yön (yerde: dönüş + topuk; havada: baldır doğrultusu) bu sınırlar içinde yaklaşılır
	var rs := _rest_g(sk, lb)
	var rf := _rest_g(sk, fb)
	var ff_rest := Vector3.BACK
	if tb >= 0:
		var tv: Vector3 = sk.get_bone_global_rest(tb).origin - sk.get_bone_global_rest(fb).origin
		tv.y = 0.0
		if tv.length() > 0.01:
			ff_rest = tv.normalized()
	var ffl: Vector3 = rf.inverse() * ff_rest
	var df: Vector3 = yb * (Basis(Vector3.RIGHT, hr) * ff_rest)
	var pw := 0.0
	if ks[1].has(p + "fp") or ks[2].has(p + "fp"):
		pw = clampf(float(_cr(_f(ks[0], p + "fp"), _f(ks[1], p + "fp"), _f(ks[2], p + "fp"), _f(ks[3], p + "fp"), u)), 0.0, 1.0)
	var sg: Basis = sk.get_bone_global_pose(lb).basis.orthonormalized()
	var shin_dir: Vector3 = sg.y.normalized()
	if pw > 0.0:
		df = df.slerp(shin_dir, pw)   # uzatılmış ayak (ayak sırtıyla vuruş): baldırın devamı yönünde
	var neutral: Basis = sg * (rs.inverse() * rf)
	var hinge: Vector3 = (sg * (rs.inverse() * Vector3.RIGHT)).normalized()
	var nf: Vector3 = neutral * ffl
	var nfp := nf - hinge * nf.dot(hinge)
	var dfp := df - hinge * df.dot(hinge)
	var ang := 0.0
	if nfp.length() > 0.001 and dfp.length() > 0.001:
		ang = clampf(nfp.signed_angle_to(dfp, hinge), deg_to_rad(-20.0), deg_to_rad(45.0))   # dorsifleksiyon 20 / plantar 45
	dbg_joint[side + "_bilek"] = rad_to_deg(ang)
	var fbas: Basis = Basis(hinge, ang) * neutral
	# yere basan ayak: taban yere düz (yön + topuk kalkışı yerden gelir), bacak üstünde döner. Havadaki ayak baldıra bağlı.
	var ground: float = 1.0 - clampf((ank_flat.y - _len[side + "ay"] - 0.02) / 0.08, 0.0, 1.0)
	if ground > 0.0 and pw <= 0.0:
		var hq: Quaternion = fbas.get_rotation_quaternion()
		var gb: Basis = yb * Basis(Vector3.RIGHT, hr) * rf
		fbas = Basis(hq.slerp(gb.get_rotation_quaternion(), ground))
		# bilek yana en çok 15° esner (anatomik iç 25 / dış 10 ortası); fazlası bacak tarafına bırakılır
		var yan := absf(asin(clampf((fbas * (rf.inverse() * Vector3.UP)).normalized().dot(hinge), -1.0, 1.0)))
		if yan > deg_to_rad(15.0):
			fbas = Basis(fbas.get_rotation_quaternion().slerp(hq, (yan - deg_to_rad(15.0)) / yan))
	# ölçüm: bilek yana esneme (taban ile baldır menteşesi arası; anatomik iç 25 / dış 10)
	dbg_joint[side + "_bilek_yan"] = rad_to_deg(asin(clampf((fbas * (rf.inverse() * Vector3.UP)).normalized().dot(hinge), -1.0, 1.0)))
	_set_global(sk, fb, fbas, w)
	if tb >= 0:
		# ayak tek parça: parmak eklemi bükülmez, ayağın devamı
		_set_global(sk, tb, fbas * (rf.inverse() * _rest_g(sk, tb)), w)
