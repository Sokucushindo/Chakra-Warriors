extends RefCounted
## Kendi kurduğumuz anime gövdesi (deneme): kesit kesit beden, el, kafa, çizilmiş yüz, kıyafet; oyunun iskeletine derilenir.
## Kaynak: _tmp/kadin/k.gd (çekim deneme betiği) — orada değişen biçim buraya aynen taşınır.

const NA := 40
const MeshArr = preload("res://scripts/core/mesh_arr.gd")
const SKIN := Color(0.92, 0.74, 0.62)   # eski 0.98/0.84/0.74 güneşte beyaz-sarıya doyuyordu
const TOP := Color(0.45, 0.3, 0.55)
const SHORTS := Color(0.18, 0.18, 0.22)
const SHOE := Color(0.26, 0.3, 0.44)
const HAIR := Color(0.16, 0.12, 0.13)
const SKIRT := Color(0.45, 0.3, 0.55)
const PU := Color(0.52, 0.32, 0.62)
const PUD := Color(0.32, 0.19, 0.4)
const LAV := Color(0.78, 0.7, 0.88)
const NETD := Color(0.22, 0.2, 0.26)
var MK := true
var NIN := false
const NAVY := Color(0.17, 0.19, 0.29)
const PANT := Color(0.25, 0.25, 0.28)
const BAND := Color(0.9, 0.88, 0.83)
const STRAP := Color(0.47, 0.34, 0.22)
# ERKEK (SEX=m): geniş omuz, dar kalça, düz göğüs + göğüs kası, kalın boyun / kol / el, köşeli çene, kalın kaş, küçük göz
var M := false
var AXO := 0.0     # omuz / kol dışa
var AT := 1.0       # kol kalınlığı
var HT := 1.0       # el / parmak kalınlığı
var SC := 1.0       # boy
const HAND_TW := 0.55               # el dönüşü (rad): avuç uyluğa değil biraz geriye bakar, önden elin sırtı görünür
const HS := 1.15                   # el ölçeği (ikisinde de; karşıdan bakınca el küçük / ince görünüyordu)
var HB := 1.405   # çene ucu yüksekliği
var HC := Vector3(0, 0, 0)
var body_pts := PackedVector3Array()
var body_nrm := PackedVector3Array()

static func sup(a: float, w: float, df: float, db: float, n: float) -> Vector2:
	var s := sin(a)
	var c := cos(a)
	var e := 2.0 / n
	return Vector2(signf(s) * pow(absf(s), e) * w, signf(c) * pow(absf(c), e) * (df if c > 0.0 else db))


## keys: [[t, v0, v1, ...]] artan t; Catmull-Rom ara değer
static func kv(keys: Array, t: float) -> Array:
	var n := keys.size()
	if t <= float(keys[0][0]):
		return keys[0].slice(1)
	if t >= float(keys[n - 1][0]):
		return keys[n - 1].slice(1)
	var i := 0
	while i < n - 2 and t > float(keys[i + 1][0]):
		i += 1
	var k0: Array = keys[maxi(i - 1, 0)]
	var k1: Array = keys[i]
	var k2: Array = keys[i + 1]
	var k3: Array = keys[mini(i + 2, n - 1)]
	var u := (t - float(k1[0])) / (float(k2[0]) - float(k1[0]))
	var out := []
	for j in range(1, k1.size()):
		var p0: float = k0[j]
		var p1: float = k1[j]
		var p2: float = k2[j]
		var p3: float = k3[j]
		var m1 := (p2 - p0) * 0.5
		var m2 := (p3 - p1) * 0.5
		if i == 0:
			m1 = p2 - p1
		if i + 2 >= n:
			m2 = p2 - p1
		var u2 := u * u
		var u3 := u2 * u
		out.append((2 * u3 - 3 * u2 + 1) * p1 + (u3 - 2 * u2 + u) * m1 * 0.6 + (-2 * u3 + 3 * u2) * p2 + (u3 - u2) * m2 * 0.6)
	return out


## Halkalardan kapalı tüp ağı; uçlar merkez noktasıyla kapanır
static func grid(rings: Array, cols: Array, cap0 := true, cap1 := true, closed := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nr := rings.size()
	var na: int = (rings[0] as Array).size()
	var V := PackedVector3Array()
	var C := PackedColorArray()
	for r in nr:
		for i in na:
			V.append(rings[r][i])
			C.append(cols[r][i])
	var ci0 := V.size()
	var c0 := Vector3.ZERO
	var c1 := Vector3.ZERO
	for i in na:
		c0 += rings[0][i]
		c1 += rings[nr - 1][i]
	V.append(c0 / na); C.append(cols[0][0])
	V.append(c1 / na); C.append(cols[nr - 1][0])
	for i in V.size():
		st.set_color(C[i])
		st.add_vertex(V[i])
	for r in nr - 1:
		for i in (na if closed else na - 1):
			var a := r * na + i
			var b := r * na + (i + 1) % na
			var c := (r + 1) * na + i
			var d := (r + 1) * na + (i + 1) % na
			st.add_index(a); st.add_index(c); st.add_index(b)
			st.add_index(b); st.add_index(c); st.add_index(d)
	if cap0:
		for i in na:
			st.add_index(ci0); st.add_index(i); st.add_index((i + 1) % na)
	if cap1:
		for i in na:
			st.add_index(ci0 + 1); st.add_index((nr - 1) * na + (i + 1) % na); st.add_index((nr - 1) * na + i)
	st.generate_normals()
	return st.commit()


## Yol boyunca kesitli uzuv: pts merkezler, prof(t) -> [w, df, db, n], fwd ön yönü ipucu
static func limb(pts: Array, prof: Callable, fwd: Vector3, colf: Callable, na := NA, twist := Callable(), caps := true) -> ArrayMesh:
	var rings := []
	var cols := []
	var n := pts.size()
	for i in n:
		var p: Vector3 = pts[i]
		var dir: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := dir.cross(fwd).normalized()
		var v := u.cross(dir).normalized()
		var t := float(i) / (n - 1)
		if twist.is_valid():   # ön kol dönüşü: kesit ekseni yol boyunca döner
			var tw: float = twist.call(t)
			u = u.rotated(dir, tw)
			v = v.rotated(dir, tw)
		var pr: Array = prof.call(t)
		var ring := []
		var cr := []
		for j in na:
			var a := TAU * j / na
			var q := sup(a, pr[0], pr[1], pr[2], pr[3])
			var pos := p + u * q.x + v * q.y
			ring.append(pos)
			cr.append(colf.call(t, pos))
		rings.append(ring)
		cols.append(cr)
	return grid(rings, cols, caps, caps)


static func curve(ctrl: Array, n: int) -> Array:
	var out := []
	for i in n:
		var t := float(i) / (n - 1)
		var k := []
		for j in ctrl.size():
			k.append([float(j) / (ctrl.size() - 1), (ctrl[j] as Vector3).x, (ctrl[j] as Vector3).y, (ctrl[j] as Vector3).z])
		var v := kv(k, t)
		out.append(Vector3(v[0], v[1], v[2]))
	return out


# ------------------------------------------------------------------ gövde
func _torso() -> ArrayMesh:
	# y, yarı en, merkez z, ön derinlik, arka derinlik, üs
	var keys := _tkeys()
	var rings := []
	var cols := []
	var nr := 72
	for r in nr:
		var y := lerpf(0.765, 1.36 if M else 1.355, float(r) / (nr - 1))
		var v := kv(keys, y)
		var ring := []
		var cr := []
		for i in NA * 2:
			var a := TAU * i / (NA * 2)
			var q := sup(a, v[0], v[2], v[3], v[4])
			var p := Vector3(q.x, y, q.y + float(v[1]))
			p.z += _bust(p) - _butt(p) * 0.0 + 0.0
			p.z -= _butt(p)
			ring.append(p)
			cr.append(_body_col(p))
		rings.append(ring)
		cols.append(cr)
	return grid(rings, cols)


func _tkeys() -> Array:
	if M:
		# erkek: kalça dar, bel kalın ve düz, göğüs kafesi geniş-derin, omuz geniş (V)
		return [
			[0.765, 0.035, 0.0, 0.03, 0.03, 2.0],
			[0.80, 0.106, 0.0, 0.058, 0.066, 2.3],
			[0.85, 0.118, -0.002, 0.06, 0.064, 2.4],
			[0.90, 0.117, -0.002, 0.062, 0.064, 2.4],
			[0.97, 0.108, 0.0, 0.064, 0.066, 2.25],
			[1.04, 0.102, 0.004, 0.064, 0.064, 2.2],
			[1.10, 0.108, 0.005, 0.068, 0.067, 2.25],
			[1.17, 0.12, 0.003, 0.074, 0.073, 2.35],
			[1.24, 0.133, 0.0, 0.079, 0.077, 2.5],
			[1.285, 0.145, 0.0, 0.078, 0.072, 2.45],   # göğüs üstü dolu (yandan yakanın altı içe kaçıyordu: 1.24 -> 1.338 arası 7.3 -> 3.2 cm)
			[1.315, 0.144, 0.0, 0.072, 0.064, 2.5],   # 2026-12-11 oyuncu "kamburluk, göğüs boşluğu": sırt üstü boyna doğru öne iner, göğüs üstü dolu
			[1.338, 0.135, -0.002, 0.064, 0.057, 2.6],
			[1.358, 0.108, -0.006, 0.054, 0.05, 2.4],
			[1.375, 0.062, -0.012, 0.046, 0.047, 2.1]]   # 2026-12-11 anime ref (Minato/Itachi): geniş omuz, trapez boyna yükselir (boyun kısa görünür)
	return [
		[0.765, 0.035, 0.0, 0.03, 0.03, 2.0],
		[0.80, 0.11, 0.0, 0.058, 0.068, 2.3],
		[0.85, 0.126, -0.002, 0.064, 0.07, 2.45],
		[0.90, 0.124, -0.002, 0.066, 0.07, 2.45],
		[0.97, 0.11, 0.0, 0.066, 0.07, 2.3],
		[1.04, 0.094, 0.005, 0.064, 0.066, 2.2],
		[1.10, 0.1, 0.005, 0.068, 0.07, 2.25],
		[1.17, 0.113, 0.0, 0.075, 0.076, 2.4],
		[1.24, 0.122, -0.005, 0.08, 0.08, 2.55],
		[1.29, 0.137, -0.002, 0.077, 0.07, 2.4],
		[1.317, 0.135, -0.002, 0.07, 0.062, 2.45],
		[1.338, 0.128, -0.004, 0.062, 0.055, 2.6],
		[1.355, 0.1, -0.008, 0.052, 0.05, 2.4],
		[1.37, 0.054, -0.015, 0.042, 0.047, 2.1]]

## İki göğüs lobu (önde), aşağı yuvarlak, yukarı yumuşak geçiş
func _bust(p: Vector3) -> float:
	if p.z <= 0.0:
		return 0.0
	if M:
		# göğüs kası: geniş yassı plaka, alt kenarı belirgin
		var ty2 := (p.y - 1.215) / (0.06 if p.y > 1.215 else 0.022)
		var l2 := exp(-pow((absf(p.x) - 0.06) / 0.055, 2.0))
		return 0.007 * exp(-ty2 * ty2) * l2 * smoothstep(0.0, 0.05, p.z)
	var yc := 1.2
	var xc := 0.058
	var ty := (p.y - yc) / (0.075 if p.y > yc else 0.038)
	var l := exp(-pow((absf(p.x) - xc) / 0.05, 2.0))
	if absf(p.x) < xc:
		l = maxf(l, 0.75 + 0.25 * l)
	return 0.05 * exp(-ty * ty) * l * smoothstep(0.0, 0.05, p.z)


func _butt(p: Vector3) -> float:
	if p.z >= 0.0:
		return 0.0
	var ty := (p.y - 0.87) / (0.06 if p.y > 0.87 else 0.045)
	var l := exp(-pow((absf(p.x) - 0.062) / 0.06, 2.0))
	return (0.0 if M else 0.028) * exp(-ty * ty) * l * smoothstep(0.0, -0.05, p.z)   # 2026-12-13 kullanıcı: kadın kalçası eski hâline (v0.604: 0.028); 12-11 küçültmesi (0.004) düz yapıyordu


func _body_col(p: Vector3) -> Color:
	if NAKED or OUTFIT.begins_with("set:"):   # yalın beden (kıyafet bedenin üstüne sonra kurulur): yalnız iç çamaşırı
		if p.y > 0.8 and p.y < 0.975:
			return SHORTS
		if not M and p.y > 1.15 and p.y < 1.3 and absf(p.x) < 0.125:
			return SHORTS
		return SKIN
	if NIN:
		if OUTFIT == "chunin":
			return NAVY if p.y > 0.95 else NAVY.darkened(0.15)
		return NAVY if p.y > 0.95 else PANT
	if M and not MK:
		return TOP if p.y > 0.965 else (SHORTS if p.y > 0.7 else SKIN)   # erkek: kolsuz üst + pantolon
	if MK:
		return _net(p, atan2(p.x, p.z)) if (p.y < 0.99 and p.y > 0.7) else SKIN
	if p.y > 1.095 and p.y < 1.33:
		var arm := absf(p.x) > 0.118 and p.y > 1.24
		if not arm:
			return TOP
	if p.y < 0.99 and p.y > 0.7:
		return SHORTS
	return SKIN


# yalnız kafa: boynun alt ucunun arkası daraltılır (kafa geriye kayık oturduğu için eski kıyafetin sırtından / yakasından ten çıkıyordu, 2026-12-12)
func _neck() -> ArrayMesh:
	var pts := curve([Vector3(0, 1.36 if head_only else 1.32, -0.014 if head_only else -0.016), Vector3(0, 1.405, -0.012 if head_only else -0.008), Vector3(0, 1.485, -0.03 if head_only else -0.006)], 18)   # 2026-12-12 ref yan profil: boyun çenenin altında değil, çene altının gerisinden çıkar   # yalnız kafa: boyun kısa, eski bedenin boynunun içinden çıkıp çene altını doldurur (yandan gırtlakta boşluk kalıyordu)   # 2026-12-11 oyuncu "bu nasıl boyun": boyun kafatasının altına kadar çıkar, arkada ense kafatasına yayılır (eskiden kafanın altında basamak kalıyordu)
	var nk := 0.92 if M else 0.84
	if head_only:
		nk *= float(OS.get_environment("PB_HONK")) if OS.has_environment("PB_HONK") else 1.0   # anime: boyun eni kafa eninin ~yarısı (1.12 kalın, 0.88 ince-uzun "deve")   # 2026-12-11 oyuncu: "boyun deve gibi" (erkek 3.3-4 cm ince sap): kalın, tabanı omza yayılır
	return limb(pts, func(t): return [lerpf(0.05, 0.04, smoothstep(0.0, 0.35, t)) * nk, lerpf(0.045, 0.038, smoothstep(0.0, 0.35, t)) * nk, (lerpf(0.049, 0.042, smoothstep(0.0, 0.35, t)) ) * nk * (lerpf(0.6, 1.0, smoothstep(0.0, 0.45, t)) if head_only else 1.0), 2.0], Vector3(0, 0, 1), func(_t, _p): return SKIN)   # tek renk (çene altı koyu bandı yandan boynun ortasında çizgi gibi duruyordu)


# ------------------------------------------------------------------ bacak + ayak
var NAKED := OS.get_environment("PB_NAKED") == "1"


func _leg(s: float) -> ArrayMesh:
	var pts := curve([Vector3((0.066 if M else 0.072) * s, 0.9, 0.0), Vector3(0.082 * s, 0.75, 0.005), Vector3(0.074 * s, 0.6, 0.01), Vector3(0.068 * s, 0.45, 0.012), Vector3(0.064 * s, 0.28, -0.003), Vector3(0.062 * s, 0.075, -0.008)], 60)
	var keys := [[0.0, 0.062, 0.066, 0.07, 2.2], [0.17, 0.07, 0.07, 0.074, 2.2], [0.35, 0.064, 0.064, 0.066, 2.2], [0.5, 0.05, 0.052, 0.05, 2.1],
		[0.55, 0.045, 0.05, 0.045, 2.2], [0.6, 0.045, 0.045, 0.048, 2.1], [0.7, 0.047, 0.04, 0.06, 2.0], [0.82, 0.04, 0.038, 0.046, 2.0], [0.93, 0.034, 0.034, 0.036, 2.0], [1.0, 0.032, 0.033, 0.033, 2.0]]
	var lg := 1.02 if M else 1.0
	return limb(pts, func(t):
		var kk: Array = kv(keys, t)
		var g: float = lerpf(lg, 1.0, 0.3) if t < 0.35 else lg   # erkek: baldır / diz kalın, uyluk az
		if M:
			g *= lerpf(0.86, 1.0, smoothstep(0.0, 0.12, t))   # bacak kökü kalçanın içinde kalır (yanda basamak yapmaz)
		g *= lerpf(0.62, 1.0, smoothstep(0.0, 0.13, t))   # kalça ekleminin üstü gövdenin içinde: koşuda uyluk kalkınca bu kısım kalçanın arkasından çıkıp balon yapıyordu
		return [float(kk[0]) * g, float(kk[1]) * g, float(kk[2]) * g, kk[3]], Vector3(0, 0, 1), func(_t, p): return (SHORTS if p.y > 0.8 else SKIN) if NAKED else (BAND if NIN else SKIN) if p.y < 0.115 else (SHORTS if p.y > 0.8 else SKIN) if OUTFIT.begins_with("set:") else ((_net(p, atan2(p.x - 0.072 * s, p.z) * 0.5) if p.y > 0.585 else SKIN) if MK else (((NAVY.darkened(0.15) if OUTFIT == "chunin" else PANT) if p.y > 0.3 else BAND) if NIN else (SHORTS if p.y > (0.13 if M else 0.79) else SKIN))))


func _foot_ring(s: float, z: float, na: int, off: float) -> Array:
	var sec := _foot_sec(s, z)
	var cx: float = sec[0]
	var hw: float = float(sec[1]) + off
	var top: float = float(sec[2]) + off
	var endc := sqrt(maxf(1.0 - pow(maxf(-0.046 - z, 0.0) / 0.012, 2.0), 0.0)) * 0.85 + 0.15
	var ring := []
	for i in na:
		var a := TAU * i / na
		var sx := sin(a)
		var cy := cos(a)
		var x := cx + signf(sx) * pow(absf(sx), 0.75) * hw * endc
		var inner := (sx * s < 0.0)
		var arch := 0.006 * exp(-pow((z - 0.02) / 0.035, 2.0)) if inner else 0.0
		var y: float
		if cy >= 0.0:
			y = SOLE_Y + 0.004 + arch + pow(cy, 0.8) * (top - SOLE_Y - 0.004) * endc
		else:
			y = SOLE_Y + 0.004 - off * 0.5 + arch * (1.0 - pow(-cy, 3.0)) - pow(-cy, 6.0) * 0.004
		ring.append(Vector3(x, y, z - (off if z < -0.05 else 0.0)))
	ring.reverse()   # yüzler dışa baksın (ters sıra ayak sırtını konturla örtüyordu)
	return ring


## Ayak: topuktan parmak köküne tek parça, tabanı düz, üstü kemerli; parmaklar yassı ve bitişik, tırnaklı
const FK := [[-0.056, 0.019, 0.034, 0.0], [-0.04, 0.024, 0.05, 0.0], [-0.015, 0.026, 0.074, 0.0], [0.015, 0.028, 0.066, 0.002],
	[0.05, 0.033, 0.047, 0.005], [0.085, 0.038, 0.032, 0.008], [0.108, 0.039, 0.026, 0.009], [0.118, 0.037, 0.022, 0.009]]
const SOLE_Y := 0.013


func _foot_sec(s: float, z: float) -> Array:
	# [orta x, yarı en, üst yükseklik]
	var k := [[-0.056, 0.019, 0.034, 0.0]]
	var t := clampf((z + 0.056) / 0.174, 0.0, 1.0)
	var keys := []
	for e in FK:
		keys.append([(float(e[0]) + 0.056) / 0.174, e[1], e[2], e[3]])
	var v := kv(keys, t)
	return [0.062 * s + float(v[2]) * s, v[0], v[1]]


func _foot(s: float) -> Array:
	var out := []
	var rings := []
	var cols := []
	var nz := 40
	var na := 40
	for r in nz:
		var z := lerpf(-0.056, 0.118, float(r) / (nz - 1))
		rings.append(_foot_ring(s, z, na, 0.0))
		var cr0 := []
		for i in na:
			cr0.append(SKIN)
		cols.append(cr0)
	out.append(grid(rings, cols))
	if false:
		var z := 0.0
		var sec := _foot_sec(s, z)
		var cx: float = sec[0]
		var hw: float = sec[1]
		var top: float = sec[2]
		# topuk arkası ve parmak kökü yuvarlanır
		var endc := sqrt(maxf(1.0 - pow(maxf(-0.046 - z, 0.0) / 0.012, 2.0), 0.0)) * 0.85 + 0.15
		var ring := []
		var cr := []
		for i in na:
			var a := TAU * i / na
			var sx := sin(a)
			var cy := cos(a)
			var x := cx + signf(sx) * pow(absf(sx), 0.75) * hw * endc
			# iç yan (başparmak tarafı) kemerli: tabanın ortası yerden kalkar
			var inner := (sx * s < 0.0)
			var arch := 0.006 * exp(-pow((z - 0.02) / 0.035, 2.0)) if inner else 0.0
			var y: float
			if cy >= 0.0:
				y = SOLE_Y + 0.004 + arch + pow(cy, 0.8) * (top - SOLE_Y - 0.004) * endc
			else:
				y = SOLE_Y + 0.004 + arch * (1.0 - pow(-cy, 3.0)) - pow(-cy, 6.0) * 0.004
			ring.append(Vector3(x, y, z))
			cr.append(SKIN)
		rings.append(ring)
		cols.append(cr)
	# parmaklar: başparmak iri ve uzun, dışa doğru küçülür; yassı, uçta tırnak
	var toes := [[-0.026, 0.046, 0.0088, 0.0066], [-0.0105, 0.039, 0.006, 0.0048], [0.002, 0.035, 0.0056, 0.0045], [0.0135, 0.03, 0.0052, 0.0042], [0.0245, 0.024, 0.0048, 0.0039]]
	for k in 5:
		var tdef: Array = toes[k]
		var base_z := 0.098 - 0.004 * k * k * 0.35
		var sec := _foot_sec(s, base_z)
		var bx: float = float(sec[0]) + float(tdef[0]) * s
		var b0 := Vector3(bx, SOLE_Y + float(tdef[3]) + 0.002, base_z)
		var ln: float = tdef[1]
		var tp := []
		for i in 14:
			var t := sin(float(i) / 13.0 * PI * 0.5)
			tp.append(b0 + Vector3(s * 0.0025 * t * (k - 1.5) * 0.6, -0.0045 * t * t, ln * t))
		var rw: float = tdef[2]
		var rh: float = tdef[3]
		out.append(limb(tp, func(t):
			var cap := 0.1 + 0.9 * sqrt(maxf(1.0 - pow(maxf(t - 0.72, 0.0) / 0.28, 2.0), 0.0))
			return [rw * cap, rh * cap * 0.9, rh * cap, 2.2], Vector3(0, 1, 0), func(t, p): return Color(1.0, 0.9, 0.87) if (t > 0.8 and p.y > b0.y - 0.0035 * t * t + rh * 0.35) else SKIN, 14))
	# sandalet tabanı: ayağın izini 6 mm taşar
	var sr := []
	var sc := []
	for r in 34:
		var z := lerpf(-0.064, 0.172, float(r) / 33.0)
		var sec := _foot_sec(s, minf(z, 0.118))
		var hw: float = float(sec[1]) + 0.006
		var endc := sqrt(maxf(1.0 - pow(maxf(z - 0.13, 0.0) / 0.042, 2.0), 0.0)) * sqrt(maxf(1.0 - pow(maxf(-0.05 - z, 0.0) / 0.014, 2.0), 0.0))
		endc = 0.08 + 0.92 * endc
		var ring := []
		var cr := []
		for i in 32:
			var a := TAU * i / 32
			var q := sup(a, hw * endc, 0.0065, 0.0065, 6.0)
			ring.append(Vector3(float(sec[0]) + q.x, 0.0065 + q.y, z))
			cr.append(SHOE if q.y > 0.0 else SHOE.darkened(0.3))
		sr.append(ring)
		sc.append(cr)
	out.append(grid(sr, sc))
	# ninja sandaleti üstü: topuk, iki yan ve ayak sırtı kapalı kabuk (deriden 3.5 mm), parmaklar açık;
	# ön kenar ortada parmak köküne yaklaşır, yanlarda geri çekilir; kenarda açık renk biye
	var hr := []
	var hc := []
	var nzs := 30
	for r in nzs:
		var u := float(r) / (nzs - 1)
		var ring := []
		var cr := []
		for i in 40:
			var a := TAU * i / 40
			var cy := cos(a)
			var zf := lerpf(0.045, 0.078, maxf(cy, 0.0))
			var z := lerpf(-0.06, zf, u)
			var rr: Array = _foot_ring(s, z, 40, 0.0035)
			ring.append(rr[i])
			cr.append(SHOE.lightened(0.25) if r >= nzs - 2 else SHOE)
		hr.append(ring)
		hc.append(cr)
	out.append(grid(hr, hc, true, false))
	# bilek bandı: topuk kabuğunun üstünden bileğe
	var cuff := []
	for i in 6:
		cuff.append(Vector3(0.062 * s, 0.05 + 0.014 * i, -0.008))
	# bacak beden biçimiyle kalınlaşıyor (baldır ×1.12): bilek kısmı bacağın içine gömülmesin diye 6 mm pay
	out.append(limb(cuff, func(t): return [0.036 - 0.003 * t, 0.037 - 0.003 * t, 0.04 - 0.005 * t, 2.0], Vector3(0, 0, 1), func(t, _p): return SHOE, 32))
	# bilek ağzı: kıvrılmış kalın kenar (boyalı geçiş değil, gerçek kumaş dudağı)
	var top_c: Vector3 = cuff[cuff.size() - 1]
	var lip := []
	for i in 41:
		var a := TAU * i / 40.0
		lip.append(top_c + Vector3(cos(a) * 0.0335, 0.0, sin(a) * 0.035))
	out.append(limb(lip, func(_t): return [0.0032, 0.0032, 0.0032, 2.0], Vector3(0, 1, 0), func(_t, _p): return SHOE.lightened(0.22), 10))
	# arka dikiş + ayak sırtı kayışı (kabuğun üstünden), topukta dikiş çizgisi
	var seam := []
	for i in 8:
		var y := lerpf(0.02, top_c.y - 0.004, i / 7.0)
		seam.append(Vector3(0.062 * s, y, -0.008 + 0.002 * (y - 0.05) / 0.014 - (0.031 if y > 0.045 else lerpf(0.06, 0.031, smoothstep(0.02, 0.045, y))) - 0.003))
	out.append(limb(seam, func(_t): return [0.0018, 0.0022, 0.0018, 2.0], Vector3(0, 0, -1), func(_t, _p): return SHOE.darkened(0.35), 8))
	return out


# ------------------------------------------------------------------ kol + el
func _arm(s: float) -> ArrayMesh:
	var pts := curve([Vector3(0.1 * s, 1.312, -0.012), Vector3(0.142 * s, 1.288, -0.014), Vector3(0.158 * s, 1.16, -0.024), Vector3(0.179 * s, 1.05, -0.03), Vector3(0.204 * s, 0.95, -0.002), Vector3(0.218 * s, 0.865, 0.035)], 56)
	for i in pts.size():
		var ti := float(i) / (pts.size() - 1)
		# erkek: omuz eklemi dışa ve biraz aşağı (deltoid trapezin altında kalır, boynun yanında sivri tepe olmaz)
		pts[i] = pts[i] + Vector3(AXO * s * smoothstep(0.0, 0.25, ti) + (0.006 * s if M else 0.0), -0.016 * (1.0 - smoothstep(0.0, 0.35, ti)) if M else 0.0, 0)
	var keys := [[0.0, 0.044, 0.044, 0.044, 2.0], [0.07, 0.051, 0.048, 0.05, 2.0], [0.14, 0.046, 0.044, 0.046, 2.0], [0.25, 0.038, 0.037, 0.038, 2.0], [0.45, 0.031, 0.031, 0.032, 2.0], [0.52, 0.029, 0.03, 0.03, 2.0],
		[0.62, 0.032, 0.03, 0.03, 2.1], [0.85, 0.024, 0.02, 0.02, 2.4], [1.0, 0.02, 0.017, 0.017, 2.4]]
	# avuç kolun devamı: bilekten parmak köklerine, eni öne-arkaya (avuç gövdeye bakar)
	var wr: Vector3 = pts[pts.size() - 1]
	var dn := _hand_down(s)
	var na := pts.size()
	for i in range(1, 17):
		var t := float(i) / 16.0
		pts.append(wr + dn * (0.075 * HS * t) + Vector3(-s, 0, 0) * 0.004 * sin(t * PI))
	var n := pts.size()
	var tw := float(na - 1) / (n - 1)
	return limb(pts, func(t):
		if t <= tw:
			var kk: Array = kv(keys, t / tw)
			# erkek: üst kol (pazı / omuz) daha dolgun, ön kol biraz
			var g: float = lerpf(AT, lerpf(1.0, AT, 0.75), smoothstep(0.4, 0.7, t / tw)) * lerpf(0.9, 1.0, smoothstep(0.0, 0.16, t / tw)) if M else 1.0
			return [float(kk[0]) * g, float(kk[1]) * g, float(kk[2]) * g, kk[3]]
		var u: float = (float(t) - tw) / (1.0 - tw)
		# avuç yassı plaka: uçta (parmak kökleri) yuvarlak top değil düz uç; kalınlık uca doğru incelir
		var cap := sqrt(maxf(1.0 - pow(maxf(u - 0.84, 0.0) / 0.16, 2.0), 0.0)) * 0.6 + 0.4
		var th := lerpf(0.019 * lerpf(1.0, AT, 0.75), 0.0098 * HT * HS, smoothstep(0.0, 0.6, u)) * lerpf(1.0, cap, 0.6)
		var wd := lerpf(0.017 * lerpf(1.0, AT, 0.75), 0.037 * HT * HS, smoothstep(0.05, 0.6, u)) * lerpf(1.0, cap, 0.25)
		return [th, wd, wd, lerpf(2.4, 3.4, smoothstep(0.0, 0.5, u))], Vector3(0, 0, 1), func(_t, _p): return SKIN, NA, func(t): return HAND_TW * s * smoothstep(tw * 0.55, tw, t))


func _hand_down(s: float) -> Vector3:
	return Vector3(0.07 * s, -1.0, 0.2).normalized()


func _hand(s: float) -> Array:
	var wr := Vector3((0.218 + AXO) * s, 0.865, 0.035)
	var down := _hand_down(s)
	var side := down.cross(Vector3(1, 0, 0)).normalized()   # el eni (öne-arkaya)
	var palm_n := Vector3(-s, 0, 0).rotated(down, HAND_TW * s)
	side = side.rotated(down, HAND_TW * s)
	var meshes := []
	var lens := [0.064 * HS, 0.072 * HS, 0.068 * HS, 0.054 * HS]
	if M:
		lens = lens.map(func(x): return x * 1.06)
	# gevşek el: işaretten serçeye kıvrım artar, parmaklar hafif açılır (yan yana yapışık tahta gibi değil)
	var curl := [0.3, 0.38, 0.46, 0.54]   # 2026-12-12 oyuncu: "pençe / kanca el" (0.5..0.98 idi)
	var rad := [0.0082 * HS, 0.0085 * HS, 0.008 * HS, 0.0072 * HS]
	for f in 4:
		var off := side * lerpf(0.0275, -0.0265, f / 3.0) * HT * HS
		var spread := lerpf(0.02, -0.04, f / 3.0)
		var fd := (down + side * spread).normalized()
		var b0 := wr + down * (0.066 - 0.006 * absf(f - 1.2)) * HS + off - palm_n * (0.0022 if M else 0.0002)   # kök avucun içinde: parmak avucun ucundan kesintisiz çıkar
		var fp := []
		var p0 := b0
		var dirc := fd
		var seg: float = (float(lens[f]) + 0.014) / 21.0
		fp.append(p0)
		for i in 21:
			var t := float(i) / 20.0
			# üç boğum: kıvrım boğum noktalarında toplanır (kök 0, orta 0.45, uç 0.75)
			var k := 0.0
			for kn in [0.24, 0.56, 0.8]:
				k += exp(-pow((t - kn) / 0.07, 2.0)) * (0.45 if kn < 0.3 else 1.25)
			dirc = dirc.rotated(dirc.cross(palm_n).normalized(), float(curl[f]) * 1.25 * k / 7.4)   # avuca doğru
			p0 = p0 + dirc * seg
			fp.append(p0)
		var r0: float = rad[f] * HT
		var rf := func(t: float) -> float:
			var cap := sqrt(maxf(1.0 - pow(maxf(t - 0.84, 0.0) / 0.16, 2.0), 0.0))
			var kb := 0.07 * (exp(-pow((t - 0.55) / 0.06, 2.0)) + exp(-pow((t - 0.8) / 0.05, 2.0)))
			return r0 * lerpf(1.08 if M else 1.0, 0.72, t) * (1.0 + kb) * (0.15 + 0.85 * cap)
		meshes.append(limb(fp, func(t): return [rf.call(t), float(rf.call(t)) * 0.84, float(rf.call(t)) * 0.84, 2.1], Vector3(s, 0, 0), func(_t, _p): return SKIN, 14))
		hand_paths["%d_%d" % [int(s), f]] = fp
	# başparmak: avucun işaret tarafından, bilekten başlar; öne ve aşağı uzanır, ucu işaret parmağına doğru döner
	var tp := []
	for i in 18:
		var t := float(i) / 17.0
		var bend := t * t
		tp.append(wr + (down * (0.026 + 0.054 * t) + side * (0.026 + 0.014 * t - 0.006 * bend) + palm_n * (0.004 + 0.008 * t + 0.012 * bend)) * HS)
	var rt := func(t: float) -> float:
		var cap := sqrt(maxf(1.0 - pow(maxf(t - 0.84, 0.0) / 0.16, 2.0), 0.0))
		return lerpf(0.0112, 0.0082, smoothstep(0.0, 0.5, t)) * HT * HS * (1.0 + 0.06 * exp(-pow((t - 0.62) / 0.06, 2.0))) * (0.15 + 0.85 * cap)
	hand_paths["%d_t" % int(s)] = tp
	meshes.append(limb(tp, func(t): return [rt.call(t), float(rt.call(t)) * 0.86, float(rt.call(t)) * 0.86, 2.1], Vector3(s, 0, 0), func(_t, _p): return SKIN, 14))
	return meshes


# ------------------------------------------------------------------ kafa: çeneden tepeye kesitler; yüz gölgelendiricide çizilir
func _hk() -> Array:
	# h (çeneden), yarı en, merkez z, ön, arka, üs
	# 2026-12-12 kafa BAŞTAN (oyuncu: "kafa şekilsiz, Naruto'ya benzemiyor"). Ölçüler animeden, birim E = gözden çeneye (~8.6 cm):
	#  önden (refs/ifadeler/agiz.png): yanak göz hizasından burun hizasına kadar neredeyse dik (yarı en 0.79E -> 0.7E), oradan düz bir
	#  çizgiyle dar çeneye iner (0.36E yükseklikte 0.55E, çene ucu ~0.12E) -> kalkan biçimi; alt yüz şişkin / yuvarlak değil
	#  yandan (_tmp/ref/profil Boruto + Desktop/boyle.png): çene altı çeneden geriye ~0.6E yatay gider, sonra kulak memesine çıkar
	#  (çene köşesi kulağın altında); kafa arkası kulaktan 0.6-0.7E geride; yüz önü kulaktan ~1.3E önde
	if M:
		return [[0.0, 0.012, 0.031, 0.026, 0.026, 2.2],
			[0.006, 0.018, 0.024, 0.035, 0.034, 2.2],
			[0.018, 0.032, 0.016, 0.046, 0.046, 2.3],
			[0.036, 0.05, 0.008, 0.058, 0.058, 2.35],
			[0.06, 0.064, -0.002, 0.072, 0.073, 2.4],
			[0.09, 0.072, -0.011, 0.084, 0.084, 2.35],
			[0.11, 0.076, -0.016, 0.088, 0.087, 2.35],
			[0.135, 0.079, -0.019, 0.087, 0.086, 2.3],
			[0.16, 0.077, -0.021, 0.081, 0.082, 2.2],
			[0.185, 0.068, -0.024, 0.068, 0.069, 2.1],
			[0.205, 0.049, -0.025, 0.049, 0.05, 2.0],
			[0.217, 0.022, -0.025, 0.027, 0.019, 2.0],
			[0.221, 0.004, -0.02, 0.003, 0.006, 2.0]]
	return [[0.0, 0.01, 0.032, 0.025, 0.025, 2.0],
		[0.006, 0.016, 0.025, 0.034, 0.033, 2.05],
		[0.018, 0.029, 0.017, 0.045, 0.045, 2.15],
		[0.036, 0.047, 0.009, 0.057, 0.057, 2.25],
		[0.06, 0.061, -0.001, 0.071, 0.072, 2.35],
		[0.09, 0.07, -0.01, 0.083, 0.083, 2.35],
		[0.11, 0.075, -0.015, 0.087, 0.086, 2.35],
		[0.135, 0.078, -0.018, 0.086, 0.085, 2.3],
		[0.16, 0.076, -0.02, 0.08, 0.081, 2.2],
		[0.185, 0.067, -0.023, 0.067, 0.068, 2.1],
		[0.205, 0.048, -0.024, 0.048, 0.049, 2.0],
		[0.217, 0.022, -0.024, 0.026, 0.019, 2.0],
		[0.221, 0.004, -0.019, 0.003, 0.006, 2.0]]


## Striker / anime oranı: göz hizasının altı kısa (çene kısa, alt yüz yuvarlak); göz hizasından yukarısı değişmez
const LOWK := 0.94   # 2026-12-11 oyuncu: "surat pötür pötür, anime gibi sivri yap": kısa yuvarlak alt yüz yerine V çene
static func _hy(h: float) -> float:
	return h if h >= 0.1 else 0.1 - (0.1 - h) * LOWK


func _head_pt(h: float, a: float, lift := 0.0) -> Vector3:
	var v := kv(_hk(), h)
	var q := sup(a, float(v[0]) + lift, float(v[2]) + lift, float(v[3]) + lift, v[4])
	var p := Vector3(q.x, HB + _hy(h), q.y + float(v[1]))
	if lift == 0.0 and p.z > 0.0:
		p.z += _face_relief(p.x, h)
	# çene altı (ref yan profiller): çene ucundan ~5 cm geriye yatay, oradan çene köşesine (kulak memesinin altı, ~5.5 cm) yükselir.
	# y = h + (JY - h) * k: h'ye göre tekdüze (kesitler birbirini kesmez), arka uçta hepsi çene köşesi yüksekliğinde toplanır
	if h < 0.06 and lift == 0.0:
		var jy := 0.058
		var k := smoothstep(0.012, -0.045, p.z) * 0.97
		p.y += (jy - h) * k * (1.0 - smoothstep(0.045, 0.06, h))
	return p


## Yüz kabartması (yandan bakınca profil): burun sırtı + ucu + kanatları, kaş kemiği, göz çukuru, elmacık, dudaklar,
## burun altı çukuru, çene ucu. h = çeneden yükseklik (kafa kesit uzayı), x = yana. Çizilen yüzle aynı hizada (_hy ile eşleşir).
static func _hinv(y: float) -> float:   # çizim yüksekliği -> kesit yüksekliği
	return y if y >= 0.1 else 0.1 - (0.1 - y) / LOWK


static func _g(x: float, w: float) -> float:
	return exp(-(x / w) * (x / w))


## Düz tepeli çan (anime 3B yüzlerdeki düz tabanlı göz çukuru / kemik sırtı için; gauss yuvarlak çukur yapıyordu)
static func _g4(x: float, w: float) -> float:
	var q := x / w
	return exp(-q * q * q * q)


func _face_relief(x: float, h: float) -> float:
	# 2026-12-12 SIFIRDAN (oyuncu: "burun yok, göz için boşluk yok, dümdüz çizilmiş dummy"). Ölçüler Boruto yan profilinden
	# (_tmp/ref/profil/6271213.jpg) + önden Naruto (refs/ifadeler): burun ucu dudak hizasından ~1.6 cm önde, göz çukuru kaş
	# çizgisinden ~1 cm içeride, kaş kemiği sırtı, elmacık, dudaklar, çene ucu öne.
	var ax := absf(x)
	var dz := 0.0
	var tip := _hinv(0.0615)    # burun ucu (çizilen uçla aynı)
	var base := tip - 0.0085    # burun altı
	var top := 0.1              # burun kökü (gözlerin arası)
	var mo := _hinv(0.034)      # ağız çizgisi
	var ey := _hinv(0.0925)     # göz hizası
	# göz çukuru: düz tabanlı, gözü tamamen içine alan yuva (çizilen göz yuvanın dibinde)
	dz -= 0.0085 * _g4(ax - 0.034, 0.022) * _g4(h - ey, 0.0145)
	# kaş kemiği: çukurun üst kenarında öne çıkan sırt, şakağa doğru söner
	dz += 0.0035 * _g4(h - (ey + 0.019), 0.0065) * smoothstep(0.064, 0.044, ax)
	# alın: kaş kemiğinin üstünde hafif dolgun
	dz += 0.0015 * _g4(h - (ey + 0.04), 0.02) * smoothstep(0.06, 0.02, ax)
	# burun: kökten uca doğrusal yükselen kama (kesiti üçgen: sırt keskin), uçta en dolgun, altı dik kesik
	if h > base and h < top:
		var t := clampf((top - h) / (top - tip), 0.0, 1.0)   # 0 kök .. 1 uç
		var hgt := (0.0035 + 0.0125 * pow(t, 1.3)) if h >= tip else 0.016 * smoothstep(base, tip, h) * smoothstep(base, base + 0.004, h)
		var wx := lerpf(0.0045, 0.0085, t)
		dz += hgt * maxf(1.0 - ax / wx, 0.0) * (0.75 + 0.25 * maxf(1.0 - ax / wx, 0.0))
		# burun kanatları
		dz += 0.003 * _g(ax - 0.0075, 0.003) * _g(h - (tip - 0.0035), 0.0035)
	# elmacık kemiği: gözün dış-altında öne / yana
	dz += 0.003 * _g(ax - 0.05, 0.013) * _g(h - (ey - 0.022), 0.011)
	# yanak altı hafif çökük (elmacık belirginleşir)
	dz -= 0.0015 * _g(ax - 0.045, 0.012) * _g(h - _hinv(0.045), 0.01)
	# burun altı çukuru, üst dudak, alt dudak, dudak altı çukuru, çene ucu
	dz -= 0.0015 * _g(h - (base - 0.003), 0.003) * _g(x, 0.008)
	dz += 0.0025 * _g(h - (mo + 0.0035), 0.0033) * _g(x, 0.014)
	dz += 0.0018 * _g(h - (mo - 0.0042), 0.0032) * _g(x, 0.012)
	dz -= 0.0018 * _g(h - (mo - 0.0105), 0.0035) * _g(x, 0.015)
	dz += 0.0045 * _g(h - _hinv(0.013), 0.009) * _g(x, 0.015)
	return dz


## Saç çizgisinin üstündeki kafa derisi saç renginde (tutam araları kel gibi açık ten gösteriyordu: kadında şakak / kulak üstü)
## Çizgi: alında yüksek (perçem örter), şakakta iner, kulağın önünde favori, arkada enseye kadar.
static var face_scalp_px := OS.get_environment("PB_SCALPV") == ""
func _scalp_col(p: Vector3, h: float) -> Color:
	var az := absf(rad_to_deg(atan2(p.x, p.z - 0.01)))   # 0 = yüzün ortası, 180 = ense
	var hl := 0.0
	# 2026-12-11 oyuncu: "kadında yüzün yarısı siyah", "alta saç ekleme işinin bokunu çıkarmışın": yanak / çene arkası tende kalır,
	# kadında favori yok (eskiden uzun saç varsayılıp yüzün yanı saç rengindeydi: topuz / kısa saçta yüzün yarısı siyah)
	if az < 38.0:
		hl = 0.168
	elif az < 78.0:
		hl = lerpf(0.168, 0.122, (az - 38.0) / 40.0)
	elif az < 96.0:
		hl = lerpf(0.122, 0.075 if M else 0.118, (az - 78.0) / 18.0)   # erkekte favori kulağın önünde iner
	elif az < 112.0:
		hl = lerpf(0.13, 0.066, clampf((az - 100.0) / 12.0, 0.0, 1.0))     # kulağın üstü / arkası
	else:
		hl = lerpf(0.066, 0.022, smoothstep(112.0, 165.0, az))
	var hc: Color = Color(0.2, 0.15, 0.13) if M else HAIR
	if face_scalp_px:
		return SKIN   # saç çizgisi yüz gölgelendiricisinde piksel başına çiziliyor (köşe rengi seyrek ağda merdiven gibi tırtıklıydı)
	return SKIN.lerp(hc, smoothstep(hl - 0.004, hl + 0.004, h))


func _head() -> ArrayMesh:
	var rings := []
	var cols := []
	var nr := 110
	for r in nr:
		var h := lerpf(0.0, 0.221, float(r) / (nr - 1))
		var ring := []
		var cr := []
		for i in NA * 4:   # burun / dudak için ince ağ (eskiden 80 dilim: burun tek dilime düşüp kayboluyordu)
			var a := TAU * i / (NA * 4)
			var hp := _head_pt(h, a)
			ring.append(hp)
			cr.append(_scalp_col(hp, h))
		rings.append(ring)
		cols.append(cr)
	return grid(rings, cols)


## Kafa yüzeyinin verilen (kesit) yükseklik ve z'deki yan x'i (kulak gibi yan parçaları yüzeye oturtmak için)
func _side_x(h: float, z: float) -> float:
	var best := 0.0
	var bd := 1e9
	for i in 181:
		var a := PI * float(i) / 180.0
		var q := _head_pt(h, a)
		var d := absf(q.z - z)
		if d < bd and q.x > 0.0:
			bd = d
			best = q.x
	return best


func _ear(s: float) -> ArrayMesh:
	# 2026-12-12 SIFIRDAN (oyuncu: "hayatımda gördüğüm en kötü kulak"). Anime kulağı (refs/ifadeler, Boruto yan profili):
	# yandan C: üstü yuvarlak ve geniş, arkası dolgun kıvrım, aşağı memeye daralır; kıvrımın içi çukur; üstü geride, kafadan
	# yana açık. Yer: üstü göz hizası, altı burun hizası, kafanın arka üçte biri.
	var c := Vector3(0.0, HB + 0.064, -0.042)
	c.x = _side_x(0.07, c.z) * s - 0.003 * s
	# dış hat (y yukarı, z geriye; kulak merkezine göre), kapalı döngü: önde kafaya bağlanan kısa kenar
	var OL := [Vector2(0.011, 0.004), Vector2(0.0165, -0.001), Vector2(0.0195, -0.008), Vector2(0.0185, -0.0145), Vector2(0.0135, -0.019),
		Vector2(0.006, -0.0205), Vector2(-0.002, -0.019), Vector2(-0.009, -0.0155), Vector2(-0.0145, -0.0105), Vector2(-0.0185, -0.005),
		Vector2(-0.02, 0.0005), Vector2(-0.0165, 0.004), Vector2(-0.01, 0.005), Vector2(-0.002, 0.0055), Vector2(0.005, 0.005)]
	var oc := Vector2(-0.001, -0.007)   # kulak çukurunun merkezi
	# kademeler: [merkeze ölçek, yana çıkış (m)] — arka yüz (kafaya), kenar, kıvrım tepesi, kıvrım içi, çukur, dip
	var LV := [[0.62, -0.004], [1.0, 0.0005], [1.03, 0.0035], [0.9, 0.0058], [0.76, 0.0036], [0.5, 0.0016], [0.2, 0.0012], [0.0, 0.0014]]
	var tilt := deg_to_rad(14.0)   # üstü geriye yatık
	var flare := deg_to_rad(18.0)  # arka kenar kafadan açılır
	var rings := []
	var cols := []
	for lv in LV:
		var ring := []
		var cr := []
		for i in OL.size():
			var q: Vector2 = oc + ((OL[i] as Vector2) - oc) * float(lv[0])
			var y := q.x * cos(tilt) + q.y * sin(tilt)
			var z := -q.x * sin(tilt) + q.y * cos(tilt)
			var xo := float(lv[1]) + maxf(-z, 0.0) * tan(flare) * float(lv[0])   # arkaya gittikçe kafadan uzaklaşır
			ring.append(c + Vector3(xo * s, y, z))
			var ec: Color = Color(0.89, 0.68, 0.6) if float(lv[0]) <= 0.5 else SKIN   # iç: kırmızımsı ten (koyu ten saç tonu sayılıp saç rengine boyanıyordu)
			ec.a = 0.75   # kulak işareti: kafa derisi saç boyası kulağa sürülmez
			cr.append(ec)
		rings.append(ring)
		cols.append(cr)
	if s > 0.0:   # yüzler dışa baksın (ters sarımda dış çizgi kabuğu kulağı kapkara örtüyordu)
		for r in rings.size():
			(rings[r] as Array).reverse()
			(cols[r] as Array).reverse()
	return grid(rings, cols, true, false)


# ------------------------------------------------------------------ etek: belden uyluk ortasına A kesim, pileli
func _skirt() -> ArrayMesh:
	var rings := []
	var cols := []
	var nr := 22
	var mw := 0.0
	var mf := 0.0
	var mb := 0.0
	var prof := {}
	for r in nr:
		var t := float(r) / (nr - 1)
		var y := lerpf(0.99, 0.69, t)
		var v := kv(_tkeys(), y)
		var w0 := lerpf(0.104, 0.165, pow(t, 0.8))
		mw = maxf(maxf(mw, w0), float(v[0]) + 0.02 if y > 0.8 else 0.0)
		mf = maxf(maxf(mf, lerpf(0.074, 0.1, pow(t, 0.8))), float(v[2]) + float(v[1]) + 0.014 if y > 0.8 else 0.0)
		mb = maxf(maxf(mb, lerpf(0.08, 0.125, pow(t, 0.8))), float(v[3]) + 0.016 + 0.03 * exp(-pow((y - 0.87) / 0.05, 2.0)) if y > 0.8 else 0.0)
		prof[r] = [mw + 0.012 * t, mf + 0.01 * t, mb + 0.014 * t]
	for r in nr:
		var t := 1.0 - float(r) / (nr - 1)
		var y := lerpf(0.99, 0.69, t)
		var pr: Array = prof[nr - 1 - r]
		var w: float = pr[0]
		var df: float = pr[1]
		var db: float = pr[2]
		var ring := []
		var cr := []
		for i in NA * 3:
			var a := TAU * i / (NA * 3)
			var pl := 1.0 + 0.035 * t * absf(sin(a * 12.0))
			var q := sup(a, w * pl, df * pl, db * pl, 2.8)
			ring.append(Vector3(q.x, y, q.y))
			cr.append(SKIRT.darkened(0.25 * (1.0 - absf(sin(a * 12.0))) * t + (0.35 if r == 0 else 0.0)))
		rings.append(ring)
		cols.append(cr)
	return grid(rings, cols, false, false)


# ------------------------------------------------------------------ saç: kafa kabuğu + kâkül + yan tutamlar + arkada uzun tutamlar
func _hairline(a: float) -> float:
	var f := absf(wrapf(a, -PI, PI))   # 0 ön, PI arka
	return lerpf(0.175, 0.06, smoothstep(0.5, 1.9, f))


func _hair() -> Array:
	var parts := []
	# kabuk: tepede hacim, alında ince; parlak halka (anime saç ışığı)
	var rings := []
	var cols := []
	var nr := 30
	var na := 72
	for r in nr:
		var u := float(r) / (nr - 1)
		var ring := []
		var cr := []
		for i in na:
			var a := TAU * i / na
			var h0 := _hairline(a)
			var h := minf(lerpf(h0, 0.222, pow(u, 0.9)), 0.2205)
			ring.append(_head_pt(h, a, 0.008 + 0.008 * smoothstep(0.1, 0.2, h)))
			var fr := absf(wrapf(a, -PI, PI))
			var ringl := exp(-pow((h - 0.178) / 0.008, 2.0)) * (1.0 - smoothstep(1.6, 2.4, fr))
			cr.append(HAIR.lightened(0.04 * u).lerp(Color(0.52, 0.42, 0.5), 0.55 * ringl))
		rings.append(ring)
		cols.append(cr)
	parts.append(grid(rings, cols, false, true))
	var lift_at := func(h: float) -> float: return 0.009 + 0.008 * smoothstep(0.1, 0.2, h)
	# tutam: yol noktaları; kökte dar, ortada geniş, ucu sivri; kesit mercek (keskin kenar), sırtı açık
	var clump := func(pts: Array, wid: float, th: float, hl: float) -> void:
		var n := pts.size()
		var rr := []
		var cc := []
		for i in n:
			var t := float(i) / (n - 1)
			var p: Vector3 = pts[i]
			var dir: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var c: Vector3 = p - Vector3(0, HB + 0.1, -0.01)
			var nn := Vector3(c.x, 0.25 * c.y, c.z).normalized()
			var sd := dir.cross(nn).normalized()
			nn = sd.cross(dir).normalized()
			var w := wid * (0.45 + 0.55 * sin(minf(t * 2.2, 1.0) * PI * 0.5)) * pow(maxf(1.0 - pow(t, 1.5), 0.0), 0.7) + 0.0006
			var tk := th * (1.0 - 0.7 * t) + 0.0006
			var ring := []
			var cr := []
			for j in 14:
				var a := TAU * j / 14.0
				var q := sup(a, w, tk, tk * 0.5, 1.4)
				ring.append(p + sd * q.x + nn * q.y)
				var ridge := maxf(0.0, q.y / tk) * (1.0 - absf(q.x) / maxf(w, 0.0001))
				cr.append(HAIR.lightened(hl * ridge * (1.0 - t) + 0.03 * (1.0 - t)))
			rr.append(ring)
			cc.append(cr)
		parts.append(grid(rr, cc))
	# yüzeyde akan yol: (a, h) noktaları arasında, kabuğun üstünde
	var on_head := func(ah: Array, extra: float) -> Array:
		var ctrl := []
		for e in ah:
			var h: float = e[1]
			ctrl.append(_head_pt(h, float(e[0]), float(lift_at.call(h)) + extra))
		return curve(ctrl, 18)
	# sarkan uzantı: son noktadan aşağı; gövdeye girmez (gövde ve göğüs yüzeyinden pay)
	var hang := func(pts: Array, y_end: float, flare: Vector3, n: int) -> Array:
		var pm: Vector3 = pts[pts.size() - 1]
		var pd: Vector3 = pts[pts.size() - 1] - pts[pts.size() - 2]
		var out := pts.duplicate()
		for i in range(1, n + 1):
			var t := float(i) / n
			var y := lerpf(pm.y, y_end, t)
			var p := Vector3(pm.x, y, pm.z) + flare * smoothstep(0.0, 1.0, t) + Vector3(pd.x, 0, pd.z) * 3.0 * (1.0 - t) * t
			p = _clear_body(p, 0.02)
			out.append(p)
		return out
	# kâkül: 11 tutam, sivri uçlar, farklı boy; uçlar alna doğru kıvrılır
	for k in 11:
		var u := float(k) / 10.0
		var a := lerpf(-0.75, 0.75, u)
		var tip := 0.128 + 0.012 * absf(sin(k * 2.1)) - 0.006 * (1.0 - absf(a) / 0.75)
		clump.call(on_head.call([[a * 0.8, 0.196], [a * 0.9, 0.178], [a, 0.155], [a * 1.04, tip]], 0.003), 0.024, 0.005, 0.18)
	# tepe: tepeden yanlara ve arkaya akan tutamlar (kabukta tutam ayrımı)
	# yan tutamlar: şakaktan yüzü çerçeveler, göğse iner (öne)
	for s in [1.0, -1.0]:
		for e in [[0.95, 0.2, 0.032, HB - 0.2, Vector3(0.03 * s, 0, 0.045)], [1.15, 0.2, 0.03, HB - 0.26, Vector3(0.045 * s, 0, 0.02)]]:
			var a0: float = float(e[0]) * s
			var pts: Array = on_head.call([[a0 * 0.4, 0.212], [a0 * 0.85, 0.18], [a0, 0.13], [a0 * 1.2, 0.08], [a0 * 1.32, 0.035]], 0.006)
			clump.call(hang.call(pts, float(e[3]), e[4], 14), float(e[2]), 0.007, 0.15)
	# arka: iki kat; dış kat sırtın ortasına, iç kat kısa
	for k in 18:
		var a := lerpf(1.3, TAU - 1.3, float(k) / 17.0)
		var y_end := 1.07 + 0.035 * sin(k * 2.7) - 0.02 * (1.0 - absf(a - PI) / (PI - 1.3))
		var pts: Array = on_head.call([[lerpf(a, PI, 0.6), 0.215], [a, 0.17], [a, 0.1], [a, 0.04]], 0.006)
		var fl := Vector3(sin(a), 0, cos(a)) * 0.03
		clump.call(hang.call(pts, y_end, fl, 16), 0.036, 0.008, 0.14)
	for k in 12:
		var a := lerpf(1.6, TAU - 1.6, float(k) / 11.0) + 0.12
		var pts: Array = on_head.call([[lerpf(a, PI, 0.6), 0.2], [a, 0.14], [a, 0.06]], 0.0)
		clump.call(hang.call(pts, 1.16 + 0.03 * sin(k * 1.9), Vector3(sin(a), 0, cos(a)) * 0.015, 10), 0.034, 0.007, 0.08)
	return parts


## File (ağ) deseni: çapraz koyu iplikler, aralarından ten görünür
func _net(_p: Vector3, _a: float) -> Color:
	var c := SKIN.lerp(NETD, 0.12)
	c.a = 0.0   # gölgelendirici bu köşelerde file ağını çizer
	return c


## Bu bedenin ölçüsüyle kurulan kunoichi takımı (Murasaki Kunoichi örnek): yüksek yakalı kolsuz üst, file kolluk,
## kuşak, yandan yırtmaçlı önlük etek (altında gri iç panel), diz bantları
func _tsurf(y: float, a: float, off: float) -> Vector3:
	var v := kv(_tkeys(), y)
	var q := sup(a, float(v[0]) + off, float(v[2]) + off, float(v[3]) + off, v[4])
	var p := Vector3(q.x, y, q.y + float(v[1]))
	p.z += _bust(p) * (1.0 + off * 4.0)
	p.z -= _butt(p)
	return p


func _mk_outfit() -> Array:
	var out := []
	var na := 96
	# --- üst: göğüs altından boyna, kumaş deriden 6 mm dışarıda; alt kenarda koyu şerit, önde düğme hattı
	var rings := []
	var cols := []
	var nr := 46
	for r in nr:
		var y := lerpf(1.095, 1.352, float(r) / (nr - 1))
		var ring := []
		var cr := []
		for i in na:
			var a := TAU * i / na
			var p := _tsurf(y, a, 0.006 + 0.004 * smoothstep(1.13, 1.095, y))
			ring.append(p)
			var c := PU
			if y < 1.11:
				c = PUD
			elif absf(p.x - 0.03) < 0.0045 and p.z > 0.0:
				c = PU.darkened(0.25)
			cr.append(c)
		rings.append(ring)
		cols.append(cr)
	out.append(grid(rings, cols, false, false))
	# düğmeler (yan kapama)
	for by in [1.3, 1.255, 1.21, 1.16, 1.125]:
		var a0 := asin(clampf(0.03 / maxf(float(kv(_tkeys(), by)[0]), 0.05), -1.0, 1.0))
		var bp := _tsurf(by, a0, 0.009)
		out.append(limb([bp - Vector3(0, 0, 0.002), bp + Vector3(0, 0, 0.003)], func(_t): return [0.0055, 0.0055, 0.0055, 2.0], Vector3(0, 1, 0), func(_t, _p): return LAV, 12))
	# yüksek yaka
	var cp := curve([Vector3(0, 1.335, -0.016), Vector3(0, 1.375, -0.01), Vector3(0, 1.41, -0.006)], 10)
	out.append(limb(cp, func(t): return [lerpf(0.058, 0.047, t), lerpf(0.056, 0.046, t), lerpf(0.062, 0.052, t), 2.0], Vector3(0, 0, 1), func(t, _p): return PUD if t > 0.85 else PU.darkened(0.08), 40))
	# --- kuşak
	rings = []; cols = []
	for r in 8:
		var y := lerpf(0.965, 1.035, r / 7.0)
		var ring := []
		var cr := []
		for i in na:
			var a := TAU * i / na
			ring.append(_tsurf(y, a, 0.012 + 0.004 * sin(r / 7.0 * PI)))
			cr.append(PUD if r > 0 and r < 7 else PUD.darkened(0.3))
		rings.append(ring)
		cols.append(cr)
	out.append(grid(rings, cols, false, false))
	# kuşak düğümü (sağ yanda) + sarkan iki uç
	var kn := _tsurf(1.0, 1.9, 0.02)
	out.append(limb([kn - Vector3(0, 0.015, 0), kn + Vector3(0, 0.015, 0)], func(_t): return [0.016, 0.012, 0.012, 2.2], Vector3(0, 0, 1), func(_t, _p): return PUD, 16))
	for e in [Vector3(0.006, 0, 0.01), Vector3(-0.004, 0, -0.008)]:
		var tp := curve([kn + e, kn + e + Vector3(0.006, -0.12, 0.004), kn + e + Vector3(0.012, -0.24, 0.0)], 16)
		out.append(_dyn(limb(tp, func(t): return [0.013 * (1.0 - 0.3 * t), 0.0025, 0.0025, 4.0], Vector3(1, 0, 0), func(t, _p): return PUD if t < 0.9 else LAV, 12)))
	# --- önlük etek: kuşaktan dize, A kesim, sol önde yırtmaç
	var gap0 := -0.55
	var gap1 := -0.05
	var span := TAU - (gap1 - gap0)
	rings = []; cols = []
	var nrs := 30
	for r in nrs:
		var t := float(r) / (nrs - 1)
		var y := lerpf(0.985, 0.56, t)
		var ring := []
		var cr := []
		for i in na + 1:
			var a := gap1 + span * i / na
			var p0 := _tsurf(maxf(y, 0.84), a, 0.016)
			var flare := 1.0 + 0.55 * pow(t, 1.3)
			var pl := 1.0 + 0.03 * t * absf(sin(a * 9.0))
			var p := Vector3(p0.x * flare * pl, y, (p0.z - 0.0) * flare * pl)
			# yırtmaç kenarı hafif içe kıvrılır
			var ed := minf(float(i) / na, 1.0 - float(i) / na)
			p.x *= 1.0 - 0.06 * (1.0 - smoothstep(0.0, 0.04, ed)) * t
			ring.append(p)
			var c := PU.darkened(0.18 * (1.0 - absf(sin(a * 9.0))) * t)
			if t > 0.94 or ed < 0.012:
				c = LAV
			cr.append(c)
		rings.append(ring)
		cols.append(cr)
	out.append(_dyn(_strip_grid(rings, cols)))
	# iç panel (yırtmaçtan görünen gri)
	rings = []; cols = []
	for r in nrs:
		var t := float(r) / (nrs - 1)
		var y := lerpf(0.985, 0.6, t)
		var ring := []
		var cr := []
		for i in 25:
			var a := gap0 - 0.15 + (gap1 - gap0 + 0.3) * i / 24.0
			var p0 := _tsurf(maxf(y, 0.84), a, 0.011)
			var flare := 1.0 + 0.42 * pow(t, 1.3)
			ring.append(Vector3(p0.x * flare, y, p0.z * flare))
			cr.append(Color(0.42, 0.38, 0.48) if t < 0.95 else LAV)
		rings.append(ring)
		cols.append(cr)
	out.append(_dyn(_strip_grid(rings, cols)))
	# --- file kolluk (dirsekten bileğe) + lavanta bantlar, diz bantları
	for s in [1.0, -1.0]:
		var ap := curve([Vector3(0.1 * s, 1.312, -0.012), Vector3(0.142 * s, 1.288, -0.014), Vector3(0.158 * s, 1.16, -0.024), Vector3(0.179 * s, 1.05, -0.03), Vector3(0.204 * s, 0.95, -0.002), Vector3(0.218 * s, 0.865, 0.035)], 56)
		var keys := [[0.0, 0.044, 0.044, 0.044, 2.0], [0.07, 0.051, 0.048, 0.05, 2.0], [0.14, 0.046, 0.044, 0.046, 2.0], [0.25, 0.038, 0.037, 0.038, 2.0], [0.45, 0.031, 0.031, 0.032, 2.0], [0.52, 0.029, 0.03, 0.03, 2.0],
			[0.62, 0.032, 0.03, 0.03, 2.1], [0.85, 0.024, 0.02, 0.02, 2.4], [1.0, 0.02, 0.017, 0.017, 2.4]]
		var seg := ap.slice(26, 51)
		out.append(limb(seg, func(t):
			var k: Array = kv(keys, lerpf(26.0 / 55.0, 50.0 / 55.0, t))
			var o := 0.004 + (0.003 if (t < 0.08 or t > 0.92) else 0.0)
			return [float(k[0]) + o, float(k[1]) + o, float(k[2]) + o, k[3]], Vector3(0, 0, 1), func(t, p):
				if t < 0.08 or t > 0.92:
					return LAV
				return _net(p, atan2(p.x - 0.19 * s, p.z) * 0.7), 40))
		var kc := Vector3(0.072 * s, 0.585, 0.01)
		var kr := []
		for i in 3:
			kr.append(kc + Vector3(0, 0.006 * (i - 1), 0))
		out.append(limb(kr, func(_t): return [0.052, 0.052, 0.054, 2.0], Vector3(0, 0, 1), func(_t, _p): return LAV, 32))
	return out


## Kol ve bacak yolu + yarıçapı (kıyafet katmanları bedenin kendi ölçüsünden kurulur)
func _arm_path(s: float) -> Array:
	var pts := curve([Vector3(0.1 * s, 1.312, -0.012), Vector3(0.142 * s, 1.288, -0.014), Vector3(0.158 * s, 1.16, -0.024), Vector3(0.179 * s, 1.05, -0.03), Vector3(0.204 * s, 0.95, -0.002), Vector3(0.218 * s, 0.865, 0.035)], 56)
	for i in pts.size():
		var ti := float(i) / (pts.size() - 1)
		pts[i] = pts[i] + Vector3(AXO * s * smoothstep(0.0, 0.25, ti) + (0.006 * s if M else 0.0), -0.016 * (1.0 - smoothstep(0.0, 0.35, ti)) if M else 0.0, 0)
	return pts


func _arm_rad(t: float) -> Array:
	var keys := [[0.0, 0.044, 0.044, 0.044, 2.0], [0.07, 0.051, 0.048, 0.05, 2.0], [0.14, 0.046, 0.044, 0.046, 2.0], [0.25, 0.038, 0.037, 0.038, 2.0], [0.45, 0.031, 0.031, 0.032, 2.0], [0.52, 0.029, 0.03, 0.03, 2.0],
		[0.62, 0.032, 0.03, 0.03, 2.1], [0.85, 0.024, 0.02, 0.02, 2.4], [1.0, 0.02, 0.017, 0.017, 2.4]]
	var kk: Array = kv(keys, t)
	var g: float = lerpf(AT, lerpf(1.0, AT, 0.75), smoothstep(0.4, 0.7, t)) * lerpf(0.9, 1.0, smoothstep(0.0, 0.16, t)) if M else 1.0
	return [float(kk[0]) * g, float(kk[1]) * g, float(kk[2]) * g, kk[3]]


func _leg_path(s: float) -> Array:
	return curve([Vector3((0.066 if M else 0.072) * s, 0.9, 0.0), Vector3(0.082 * s, 0.75, 0.005), Vector3(0.074 * s, 0.6, 0.01), Vector3(0.068 * s, 0.45, 0.012), Vector3(0.064 * s, 0.28, -0.003), Vector3(0.062 * s, 0.075, -0.008)], 60)


func _leg_rad(t: float) -> Array:
	var keys := [[0.0, 0.062, 0.066, 0.07, 2.2], [0.17, 0.07, 0.07, 0.074, 2.2], [0.35, 0.064, 0.064, 0.066, 2.2], [0.5, 0.05, 0.052, 0.05, 2.1],
		[0.55, 0.045, 0.05, 0.045, 2.2], [0.6, 0.045, 0.045, 0.048, 2.1], [0.7, 0.047, 0.04, 0.06, 2.0], [0.82, 0.04, 0.038, 0.046, 2.0], [0.93, 0.034, 0.034, 0.036, 2.0], [1.0, 0.032, 0.033, 0.033, 2.0]]
	var kk: Array = kv(keys, t)
	var lg := 1.02 if M else 1.0
	var g: float = lerpf(lg, 1.0, 0.3) if t < 0.35 else lg
	if M:
		g *= lerpf(0.86, 1.0, smoothstep(0.0, 0.12, t))
	return [float(kk[0]) * g, float(kk[1]) * g, float(kk[2]) * g, kk[3]]


## Gövde yüzeyinde verilen x'e en yakın nokta (önde / arkada)
func _surf_x(y: float, x: float, front: bool, off: float) -> Vector3:
	var best := Vector3.ZERO
	var bd := 1e9
	for i in 181:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 180.0) + (0.0 if front else PI)
		var q := _tsurf(y, a, off)
		if absf(q.x - x) < bd:
			bd = absf(q.x - x)
			best = q
	return best


## Sargı rengi: beyaz bez, sarmal üst üste binme çizgileri
func _wrap_col(p: Vector3, _c: Vector3) -> Color:
	# sarmal yerine eğik şeritler: halka başına renk (köşe rengi açıyla karışınca leke oluyordu)
	var u := fposmod(p.y * 62.0 + p.x * 8.0, 1.0)
	return BAND.darkened(0.22) if u < 0.16 else BAND


## Erkek ninja takımı (ortak tasarım: Shisui / Sasuke / Itachi / Minato): koyu yüksek yakalı kısa kollu üst, çapraz
## deri kayış, beli kuşaklı bol pantolon (dizin altına), baldırda beyaz sargı, sağ uylukta kunai kılıfı, sol ön kolda sargı
## Pantolonun deriden payı (paça boyunca t 0 kalça .. 1 sargı): uyluk 5 mm, dizde 8 mm (diz bükülünce gerilmesin), sargıya 3 mm
static func _pant_o(t: float) -> float:
	return 0.005 + 0.003 * exp(-pow((t - 0.62) / 0.12, 2.0)) - 0.002 * smoothstep(0.85, 1.0, t)


## ---- CHŪNİN ÜNİFORMASI (referans refs/kiyafet/i_flak/Konoha_Flak_Jacket.png, i_chunin/Iruka_full.png):
## lacivert uzun kollu gömlek (omuzda kırmızı girdap), yeşil dolgulu yelek: yüksek katlı yaka, omuz pedi + çıtçıt, orta fermuar,
## göğüste ikişer üçlü parşömen cebi, alt kenarda kalın kenar, sırtta kırmızı girdap; lacivert pantolon, uyluk kılıfı, baldır sargısı.
const BAND_H := 0.152   # alın bandının kafadaki yüksekliği (çeneden)


## Girdap (Uzumaki arması): merkezden açılan kalın sarmal + dış halka; q yerel düzlem koordinatı, r yarıçap
static func _swirl(q: Vector2, r: float) -> float:
	var d := q.length() / r
	if d > 1.0:
		return 0.0
	if d > 0.86:
		return 1.0
	var a := atan2(q.y, q.x)
	var ph := fposmod(d * 2.2 - a / TAU, 1.0)
	return 1.0 if ph < 0.42 and d > 0.12 else 0.0


func _chunin_outfit() -> Array:
	var out := []
	var na := 120
	# --- gömlek gövdesi (yeleğin altında, belde pantolona sokulu)
	var rings := []
	var cols := []
	for r in 40:
		var y := lerpf(0.95, 1.352, float(r) / 39.0)
		var ring := []
		var cr := []
		for i in 96:
			ring.append(_tsurf(y, TAU * i / 96, 0.007))
			cr.append(NAVY)
		rings.append(ring)
		cols.append(cr)
	out.append(grid(rings, cols, false, false))
	# --- uzun kollar: omuzdan bileğe, bilekte manşet; omuzun dışında kırmızı girdap
	for s in [1.0, -1.0]:
		var ap := _arm_path(s)
		var seg := ap.slice(1, 54)
		var sh_c: Vector3 = ap[8]
		out.append(limb(seg, func(t):
			var k: Array = _arm_rad(lerpf(1.0 / 55.0, 53.0 / 55.0, t))
			var o := 0.0045 + 0.004 * smoothstep(0.55, 0.9, t) - 0.003 * smoothstep(0.93, 1.0, t)
			return [float(k[0]) + o, float(k[1]) + o, float(k[2]) + o, k[3]], Vector3(0, 0, 1), func(t, p):
				if t > 0.92:
					return NAVY.darkened(0.25)
				var q := Vector2((p.z - sh_c.z) , p.y - sh_c.y)
				if absf(p.x) > absf(sh_c.x) + 0.02 and _swirl(q, 0.024) > 0.5:
					return SWIRL
				return NAVY, 40))
	# --- pantolon: bel + paçalar (lacivert), alt ucu sargıya toplanır
	rings = []; cols = []
	for r in 24:   # kalçayı da örter (eskiden yalnız bel: kalça / apış arası gri beden rengiyle külot gibi görünüyordu)
		var y := lerpf(0.84, 0.99, r / 23.0)
		var ring := []
		var cr := []
		for i in 96:
			ring.append(_tsurf(y, TAU * i / 96, lerpf(0.008, 0.016, smoothstep(0.9, 0.95, y))))
			cr.append(NAVY.darkened(0.15) if y < 0.965 else NAVY.darkened(0.28))
		rings.append(ring)
		cols.append(cr)
	out.append(grid(rings, cols, false, false))
	for s in [1.0, -1.0]:
		var lp: Array = _leg_path(s)
		# sağ uylukta iki beyaz bant: pantolon kumaşının kendi kabartması (ayrı halka iç uylukta pantolonla çakışıp leke yapıyordu)
		var bnd := func(t: float) -> float:
			if s < 0.0:
				return 0.0
			return maxf(1.0 - smoothstep(0.009, 0.012, absf(t - 0.302)), 1.0 - smoothstep(0.009, 0.012, absf(t - 0.372)))
		out.append(limb(curve(lp.slice(0, 44), 170), func(t):
			var k: Array = _leg_rad(lerpf(0.0, 43.0 / 59.0, t))
			var o: float = _pant_o(t) + 0.003 + 0.0035 * float(bnd.call(t))
			return [float(k[0]) + o, float(k[1]) + o, float(k[2]) + o, k[3]], Vector3(0, 0, 1), func(t, p): return BAND if float(bnd.call(t)) > 0.5 else NAVY.darkened(0.15 + 0.1 * absf(sin(atan2(p.x - 0.07 * s, p.z) * 5.0 + p.y * 30.0)) * smoothstep(0.6, 0.9, t)), 40))
		var seg3 := curve(lp.slice(40, 55), 90)
		out.append(limb(seg3, func(t):
			var k: Array = _leg_rad(lerpf(40.0 / 59.0, 54.0 / 59.0, t))
			return [float(k[0]) + 0.005, float(k[1]) + 0.005, float(k[2]) + 0.005, k[3]], Vector3(0, 0, 1), func(_t, p): return _wrap_col(p, Vector3(0.064 * s, 0, 0)), 40))
	# sağ uyluk kılıfı + iki beyaz bant
	var lp2: Array = _leg_path(1.0)
	var hc: Vector3 = lp2[14]
	var hd := Vector3(0.7, 0, 0.35).normalized()
	var rr: float = float(_leg_rad(14.0 / 59.0)[0]) + _pant_o(14.0 / 43.0) + 0.003
	var hb := hc + hd * (rr + 0.014)
	out.append(limb([hb + Vector3(0, 0.045, 0), hb + Vector3(0, -0.055, 0)], func(_t): return [0.015, 0.032, 0.032, 4.0], hd, func(t, _p): return NAVY.darkened(0.45) if t < 0.85 else NAVY.darkened(0.3), 20))
	# --- YELEK: gövde; kol ağzında gömleğe iner (kol deliği), önde fermuar sırtı, altta kalın kenar
	rings = []; cols = []
	var nr := 64
	for r in nr:
		var y := lerpf(0.925, 1.345, float(r) / (nr - 1))
		var ring := []
		var cr := []
		for i in na:
			var a := TAU * i / na
			var sa := absf(sin(a))
			var hole := smoothstep(0.8, 0.93, sa) * smoothstep(1.17, 1.22, y)   # kol deliği: yan üstte yelek gömleğe iner
			var off := 0.02 + 0.012 * exp(-pow((y - 0.94) / 0.018, 2.0))    # dolgu + alt kenar şişkinliği
			off += 0.006 * exp(-pow((y - 1.0) / 0.012, 2.0)) * 0.0          # (yer tutucu)
			off = lerpf(off, 0.008, hole)
			# kol deliği kenarı: kalın biye
			off += 0.006 * exp(-pow((hole - 0.5) / 0.22, 2.0)) * smoothstep(1.17, 1.2, y)
			# dikey dolgu dikişleri (kapitone): hafif oluklar
			off -= 0.0018 * pow(absf(sin(a * 9.0)), 12.0) * (1.0 - hole) * smoothstep(1.0, 0.97, y) * 0.0 + 0.0
			var p := _tsurf(y, a, off)
			var c := VEST
			if hole > 0.6:
				c = NAVY
			elif hole > 0.15:
				c = VEST.darkened(0.25)
			# fermuar: önde ortada ince açık çizgi + sırt
			var fa := absf(fposmod(a + PI, TAU) - PI)
			if fa < 0.025 and y < 1.33:
				c = Color(0.7, 0.72, 0.68)
				p.z += 0.002
			elif fa < 0.05 and y < 1.33:
				c = VEST.darkened(0.3)
			# alt kenar biyesi
			if y < 0.958:
				c = c.darkened(0.12)
			# sırtta kırmızı girdap
			if cos(a) < -0.6:
				var q := Vector2(p.x, p.y - 1.2)
				if _swirl(q, 0.05) > 0.5:
					c = SWIRL
			ring.append(p)
			cr.append(c)
		rings.append(ring)
		cols.append(cr)
	out.append(grid(rings, cols, true, false))
	# yüksek katlı yaka: boynu sarar, önde açık, arkada daha yüksek; üst kenar dışa kıvrık
	var cr2 := []
	var cc2 := []
	for r in 14:
		var u := float(r) / 13.0
		var ring := []
		var cr := []
		for i in 49:
			var a := lerpf(0.42, TAU - 0.42, float(i) / 48.0)   # önde 48° açıklık
			var back := 0.5 - 0.5 * cos(a)
			var y := lerpf(1.335, 1.395 + 0.03 * back, u)
			var rad := lerpf(0.082, 0.07 + 0.01 * (1.0 - back), u) + 0.006 * sin(u * PI)
			var c0 := Vector3(0, y, -0.012)
			ring.append(c0 + Vector3(sin(a) * rad, 0, cos(a) * rad * 0.95))
			cr.append(VEST.darkened(0.08) if u < 0.85 else VEST.lightened(0.06))
		cr2.append(ring)
		cc2.append(cr)
	out.append(grid(cr2, cc2, false, false, false))
	# yaka iç yüzü (kalınlık): biraz içerde ikinci kat
	var ci := []
	var cci := []
	for r in 14:
		var ring := []
		var cr := []
		for i in 49:
			var q: Vector3 = cr2[r][i]
			var c0 := Vector3(0, q.y, -0.012)
			ring.append(c0 + (q - c0) * 0.88)
			cr.append(NAVY.darkened(0.3))
		ring.reverse()
		ci.append(ring)
		cci.append(cr)
	out.append(grid(ci, cci, false, false, false))
	# omuz pedleri: yakadan omuz ucuna kalın yastık + çıtçıt
	for s in [1.0, -1.0]:
		var ap := _arm_path(s)
		var tip: Vector3 = ap[4]
		var pts := curve([Vector3(0.07 * s, 1.37, -0.014), Vector3(0.11 * s, 1.365, -0.016), tip + Vector3(0.006 * s, 0.035, 0)], 16)
		out.append(limb(pts, func(t): return [0.05 - 0.008 * t, 0.012, 0.012, 2.6], Vector3(0, 1, 0), func(t, _p): return VEST.darkened(0.1) if t > 0.9 else VEST, 28))
		var btn: Vector3 = pts[11] + Vector3(0, 0.013, 0.012)
		out.append(limb([btn - Vector3(0, 0.002, 0), btn + Vector3(0, 0.003, 0)], func(_t): return [0.0065, 0.0065, 0.0065, 2.0], Vector3(0, 0, 1), func(_t, _p): return STEEL.darkened(0.2), 16))
	# göğüs cepleri: her yanda üç dikey parşömen cebi + üstte kapak şeridi
	for s in [1.0, -1.0]:
		for k in 3:
			var x: float = s * (0.04 + 0.022 * k)
			var top := _surf_x(1.25, x, true, 0.032)
			var bot := _surf_x(1.12, x, true, 0.034)
			out.append(limb(curve([top, (top + bot) * 0.5 + Vector3(0, 0, 0.003), bot], 10), func(t): return [0.0095, 0.0085, 0.0085, 4.0], Vector3(0, 0, 1), func(t, _p): return VEST.darkened(0.06 + 0.12 * float(t > 0.92)), 16))
		var f0 := _surf_x(1.255, s * 0.03, true, 0.044)
		var f1 := _surf_x(1.255, s * 0.105, true, 0.044)
		out.append(limb(curve([f0, (f0 + f1) * 0.5 + Vector3(0, 0, 0.003), f1], 10), func(_t): return [0.008, 0.004, 0.004, 4.0], Vector3(0, 1, 0), func(_t, _p): return VEST.darkened(0.15), 12))
	return out


## Alın bandı (hitai-ate): kafayı saçın üstünden saran lacivert bez, önde Konoha yapraklı metal plaka, arkada düğüm ve iki uç
func _hitai() -> Array:
	var out := []
	var h := BAND_H
	var rings := []
	var cols := []
	for r in 6:
		var hh := h + lerpf(-0.011, 0.011, r / 5.0)
		var ring := []
		var cr := []
		for i in 80:
			var a := TAU * i / 80
			ring.append(_head_pt(hh, a, 0.012))
			cr.append(Color(0.12, 0.13, 0.2) if r > 0 and r < 5 else Color(0.08, 0.08, 0.13))
		rings.append(ring)
		cols.append(cr)
	out.append(grid(rings, cols, false, false))
	# metal plaka: alnın eğrisini izler, kenarları yuvarlak, yaprak arması kabartma çizgi
	var pr := []
	var pc := []
	var nu := 40
	var nv := 16
	for j in nv:
		var v := lerpf(-1.0, 1.0, j / float(nv - 1))
		var ring := []
		var cr := []
		for i in nu:
			var u := lerpf(-1.0, 1.0, i / float(nu - 1))
			var a := u * 0.62
			var hh := h + v * 0.0155
			var p := _head_pt(hh, a, 0.0165)
			var cor := pow(absf(u), 8.0) + pow(absf(v), 8.0)
			p += (p - Vector3(0, p.y, -0.01)).normalized() * 0.0015 * (1.0 - cor)
			# yaprak arması: girdap + alttaki üçgen uç (Konoha simgesi), çizgi kabartma
			var q := Vector2(u * 0.045 / 0.0155, v)
			var lf := _swirl(q * Vector2(1.0, 1.0) + Vector2(0.0, -0.08), 0.62)
			var tri := float(q.y < -0.35 and q.y > -0.95 and absf(q.x - 0.3) < (q.y + 0.95) * 0.45 and q.x > -0.25)
			var c := STEEL
			if lf > 0.5 or tri > 0.5:
				c = STEEL.darkened(0.45)
				p -= (p - Vector3(0, p.y, -0.01)).normalized() * 0.0007
			if cor > 0.55:
				c = STEEL.darkened(0.2)
			ring.append(p)
			cr.append(c)
		pr.append(ring)
		pc.append(cr)
	out.append(grid(pr, pc, false, false, false))
	# arkada düğüm + aşağı sarkan iki uç
	var kb := _head_pt(h, PI, 0.02)
	out.append(limb([kb + Vector3(0, 0, 0.004), kb + Vector3(0, 0, -0.012)], func(_t): return [0.012, 0.012, 0.012, 2.0], Vector3(0, 1, 0), func(_t, _p): return Color(0.1, 0.11, 0.18), 16))
	for s in [1.0, -1.0]:
		var tp := curve([kb + Vector3(0.004 * s, -0.004, -0.01), kb + Vector3(0.016 * s, -0.04, -0.03), kb + Vector3(0.026 * s, -0.09, -0.036)], 12)
		out.append(limb(tp, func(t): return [0.003, lerpf(0.011, 0.009, t), lerpf(0.011, 0.009, t), 4.0], Vector3(0, 0, -1), func(_t, _p): return Color(0.12, 0.13, 0.2), 12))
	return out


func _nin_outfit() -> Array:
	var out := []
	var na := 96
	# --- üst: kalçaya kadar, kumaş 6 mm dışarıda, alt etek hafif açılır
	var rings := []
	var cols := []
	var nr := 50
	for r in nr:
		var y := lerpf(0.95, 1.352, float(r) / (nr - 1))
		var ring := []
		var cr := []
		for i in na:
			var a := TAU * i / na
			ring.append(_tsurf(y, a, 0.007))   # pantolon beline sokulu
			cr.append(NAVY)
		rings.append(ring)
		cols.append(cr)
	out.append(grid(rings, cols, false, false))
	# yüksek yaka: boyna yakın, üst kenarı kalın
	var nk := 0.88 if M else 1.0
	var cp := curve([Vector3(0, 1.33, -0.016), Vector3(0, 1.375, -0.01), Vector3(0, 1.415, -0.006)], 10)
	out.append(limb(cp, func(t): return [lerpf(0.058, 0.05, t) * nk + 0.01, lerpf(0.056, 0.049, t) * nk + 0.01, lerpf(0.062, 0.055, t) * nk + 0.01, 2.0], Vector3(0, 0, 1), func(t, _p): return NAVY.darkened(0.3) if t > 0.86 else NAVY.darkened(0.08), 40))
	# kısa kollar: omuzdan pazının ortasına, ağzı hafif açık
	for s in [1.0, -1.0]:
		var ap := _arm_path(s)
		var seg := ap.slice(1, 20)
		out.append(limb(seg, func(t):
			var k: Array = _arm_rad(lerpf(1.0 / 55.0, 19.0 / 55.0, t))
			var o := 0.0035 + 0.0065 * smoothstep(0.35, 1.0, t)   # omuzda gövdeye yakın (vatka gibi kabarmaz), ağzı açık
			return [float(k[0]) + o, float(k[1]) + o, float(k[2]) + o, k[3]], Vector3(0, 0, 1), func(t, _p): return NAVY.darkened(0.25) if t > 0.9 else NAVY, 36))
	# --- pantolon beli + kuşak
	rings = []; cols = []
	for r in 12:
		var y := lerpf(0.88, 0.99, r / 11.0)
		var ring := []
		var cr := []
		for i in na:
			var a := TAU * i / na
			ring.append(_tsurf(y, a, 0.016))
			cr.append(PANT.darkened(0.4) if r > 7 else PANT)
		rings.append(ring)
		cols.append(cr)
	out.append(grid(rings, cols, false, false))
	# --- pantolon paçaları: bacağa oturur (kullanıcı: "şalvar gibi"; eskiden uylukta 2.2 cm bol tüp), dizde az pay, alt ucu sargıya toplanır
	for s in [1.0, -1.0]:
		var lp: Array = _leg_path(s)
		var seg2 := lp.slice(0, 44)
		out.append(limb(seg2, func(t):
			var k: Array = _leg_rad(lerpf(0.0, 43.0 / 59.0, t))
			var o := _pant_o(t)
			return [float(k[0]) + o, float(k[1]) + o, float(k[2]) + o, k[3]], Vector3(0, 0, 1), func(t, p):
				var c := PANT.darkened(0.12 * absf(sin(atan2(p.x - 0.07 * s, p.z) * 5.0 + p.y * 30.0)) * smoothstep(0.5, 0.9, t))
				return c, 40))
		# baldır sargısı
		var seg3 := curve(lp.slice(40, 55), 90)
		out.append(limb(seg3, func(t):
			var k: Array = _leg_rad(lerpf(40.0 / 59.0, 54.0 / 59.0, t))
			return [float(k[0]) + 0.005, float(k[1]) + 0.005, float(k[2]) + 0.005, k[3]], Vector3(0, 0, 1), func(_t, p): return _wrap_col(p, Vector3(0.064 * s, 0, 0)), 40))
	# --- çapraz kayış: sol omuzdan sağ kalçaya (önde ve arkada)
	for front in [true, false]:
		var sp := []
		for i in 30:
			var t := i / 29.0
			var y := lerpf(1.33, 0.95, t)
			var x := lerpf(-0.085, 0.1, t)
			sp.append(_surf_x(y, x, front, 0.016))
		out.append(limb(sp, func(_t): return [0.005, 0.017, 0.017, 3.0], (Vector3(0, 0, 1) if front else Vector3(0, 0, -1)), func(_t, _p): return STRAP, 12))
	# omuz üstü (önle arkayı bağlar)
	var sh0 := _surf_x(1.33, -0.085, true, 0.016)
	var sh1 := _surf_x(1.33, -0.085, false, 0.016)
	out.append(limb(curve([sh0, Vector3(-0.088, 1.36, -0.012), sh1], 10), func(_t): return [0.004, 0.014, 0.014, 3.0], Vector3(0, 1, 0), func(_t, _p): return STRAP, 12))
	# --- sağ uylukta kunai kılıfı: iki bantla sarılı, dışa-öne bakan kutu
	var lp2: Array = _leg_path(1.0)
	var hc: Vector3 = lp2[14]
	var hd := Vector3(0.7, 0, 0.35).normalized()
	var rr: float = float(_leg_rad(14.0 / 59.0)[0]) + _pant_o(14.0 / 43.0)
	var hb := hc + hd * (rr + 0.014)
	out.append(limb([hb + Vector3(0, 0.045, 0), hb + Vector3(0, -0.055, 0)], func(_t): return [0.015, 0.032, 0.032, 4.0], hd, func(t, _p): return PANT.darkened(0.55) if t < 0.85 else PANT.darkened(0.35), 20))
	for yy in [0.02, -0.03]:
		var bi: int = 14 + (int(-yy / 0.0145))
		var bc: Vector3 = lp2[clampi(bi, 0, 59)]
		var kb: Array = _leg_rad(float(bi) / 59.0)
		var ob := _pant_o(float(bi) / 43.0) + 0.004
		out.append(limb([bc + Vector3(0, 0.008, 0), bc - Vector3(0, 0.008, 0)], func(_t): return [float(kb[0]) + ob, float(kb[1]) + ob, float(kb[2]) + ob, kb[3]], Vector3(0, 0, 1), func(_t, _p): return BAND, 40))
	# --- sol ön kolda sargı (dirsekten bileğe)
	var ap2 := _arm_path(-1.0)
	out.append(limb(curve(ap2.slice(30, 54), 90), func(t):
		var k: Array = _arm_rad(lerpf(30.0 / 55.0, 53.0 / 55.0, t))
		return [float(k[0]) + 0.004, float(k[1]) + 0.004, float(k[2]) + 0.004, k[3]], Vector3(0, 0, 1), func(_t, p): return _wrap_col(p, Vector3(-0.2, 0, 0)), 40))
	return out


## Uçları açık kumaş (yırtmaçlı etek): kapak yok
func _strip_grid(rings: Array, cols: Array) -> ArrayMesh:
	return grid(rings, cols, false, false, false)


## Oyunun kıyafeti: oyunun kadın modeli seti giyer, bekleme duruşunda dondurulur; her köşe kemik ağırlığıyla
## o kemiğin bu bedendeki eklemine taşınır (kemik ekseni hizalanır, boyu ölçeklenir)
const BMAP := {"Hips": [Vector3(0, 0.9, 0), Vector3(0, 1.02, 0)], "Spine": [Vector3(0, 1.02, 0), Vector3(0, 1.14, 0)],
	"Chest": [Vector3(0, 1.14, 0), Vector3(0, 1.24, 0)], "UpperChest": [Vector3(0, 1.24, 0), Vector3(0, 1.345, -0.01)],
	"Neck": [Vector3(0, 1.345, -0.012), Vector3(0, 1.42, -0.008)], "Head": [Vector3(0, 1.42, -0.008), Vector3(0, 1.62, -0.008)],
	"UpperLeg": [Vector3(0.072, 0.9, 0), Vector3(0.07, 0.47, 0.011)], "LowerLeg": [Vector3(0.07, 0.47, 0.011), Vector3(0.062, 0.075, -0.008)],
	"Foot": [Vector3(0.062, 0.075, -0.008), Vector3(0.068, 0.022, 0.11)], "Toes": [Vector3(0.068, 0.022, 0.11), Vector3(0.07, 0.02, 0.16)],
	"Shoulder": [Vector3(0.02, 1.315, -0.012), Vector3(0.115, 1.305, -0.013)], "UpperArm": [Vector3(0.115, 1.305, -0.013), Vector3(0.186, 1.05, -0.03)],
	"LowerArm": [Vector3(0.186, 1.05, -0.03), Vector3(0.218, 0.865, 0.035)], "Hand": [Vector3(0.218, 0.865, 0.035), Vector3(0.229, 0.715, 0.065)]}
const BCHILD := {"Hips": "Spine", "Spine": "Chest", "Chest": "UpperChest", "UpperChest": "Neck", "Neck": "Head", "UpperLeg": "LowerLeg",
	"LowerLeg": "Foot", "Foot": "Toes", "Shoulder": "UpperArm", "UpperArm": "LowerArm", "LowerArm": "Hand"}


func _all_mi(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		out.append_array(_all_mi(c))
	return out


## Oyunun saç sistemi için kafa derisi ızgarası: merkezden 36 yön x 19 eğimde (10 derece) deriye uzaklık
func _head_grid(c: Vector3) -> PackedFloat32Array:
	var g := PackedFloat32Array()
	g.resize(36 * 19)
	for ip in 19:
		for iy in 36:
			var yw := deg_to_rad((iy + 0.5) * 10.0 - 180.0)
			var pt := deg_to_rad(minf((ip + 0.5) * 10.0, 179.0))
			var dd := Vector3(sin(pt) * sin(yw), cos(pt), sin(pt) * cos(yw))
			var lo := 0.0
			var hi := 0.2
			for _k in 24:
				var m := (lo + hi) * 0.5
				if _inside_head(c + dd * m):
					lo = m
				else:
					hi = m
			g[ip * 36 + iy] = lo if lo > 0.01 and (c + dd * lo).y > HB + 0.004 else 0.0
	# kulak (kafadan ~1.2 cm yana çıkar; _ear): ızgarada yoktu, kulağı örten saç (kâse, perde) kulağın içinden geçiyor, kulak saçı deliyordu
	# (ölçüm: kulağın arka kenarı saç yüzeyinin 14 mm dışında). Kulağın köşeleri hücresine ve komşularına (ara değer 4 hücreden) işlenir
	for s in ([] if OS.get_environment("PB_NOEAR") != "" else [1.0, -1.0]):
		var ev: PackedVector3Array = _ear(s).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for q in ev:
			var dq: Vector3 = q - c
			var lq := dq.length() + 0.003
			dq = dq.normalized()
			var fy := (rad_to_deg(atan2(dq.x, dq.z)) + 180.0) / 10.0 - 0.5
			var fp := rad_to_deg(acos(clampf(dq.y, -1.0, 1.0))) / 10.0 - 0.5
			for a in [-1, 0, 1, 2]:
				for b in [-1, 0, 1, 2]:
					var iy2 := posmod(int(floor(fy)) + a, 36)
					var ip2 := clampi(int(floor(fp)) + b, 0, 18)
					var ww := 1.0 if (a == 0 or a == 1) and (b == 0 or b == 1) else 0.97
					if g[ip2 * 36 + iy2] > 0.0:
						g[ip2 * 36 + iy2] = maxf(g[ip2 * 36 + iy2], lq * ww)
	return g


func _inside_head(p: Vector3) -> bool:
	var h := p.y - HB
	if h < 0.0 or h > 0.221:
		return false
	var v := kv(_hk(), h)
	var x := absf(p.x) / maxf(float(v[0]), 0.0001)
	var z := p.z - float(v[1])
	z = z / maxf(float(v[2]) if z > 0.0 else float(v[3]), 0.0001)
	var n: float = v[4]
	return pow(x, n) + pow(absf(z), n) <= 1.0


## Nokta gövdenin (göğüs dahil) içindeyse yüzeyin dışına iter
func _clear_body(p: Vector3, pad: float) -> Vector3:
	if p.y > 1.36 or p.y < 0.75:
		return p
	var v := kv(_tkeys(), p.y)
	var cz: float = v[1]
	var dx := p.x
	var dz := p.z - cz
	var a := atan2(dx, dz)
	var q := sup(a, float(v[0]), float(v[2]), float(v[3]), v[4])
	var s := Vector3(q.x, p.y, q.y + cz)
	s.z += _bust(s) - _butt(s)
	var rs := Vector2(s.x, s.z - cz).length() + pad
	var rp := Vector2(dx, dz).length()
	if rp < rs:
		var k := rs / maxf(rp, 0.001)
		return Vector3(dx * k, p.y, dz * k + cz)
	return p


# ------------------------------------------------------------------ malzeme: cel gölge + dış çizgi; yüz gözü/kaşı/ağzı çizer
func _toon_mat(face: bool, outline := 0.0022, two := false) -> ShaderMaterial:
	var sh := Shader.new()
	var code := """
shader_type spatial;
render_mode CULLM, diffuse_toon, specular_toon;
global uniform float g_shade;
uniform float HB = 1.405;
instance uniform float blink : instance_index(0) = 0.0;
instance uniform float anger : instance_index(1) = 0.0;
instance uniform float worry : instance_index(2) = 0.0;
instance uniform float mouth : instance_index(3) = 0.0;
uniform vec3 hair_col = vec3(0.16, 0.12, 0.13);
uniform float FACE_T = 0.0;
uniform float MALE = 0.0;
uniform float own_eye = 1.0;   // 0: göz oyunun göz katmanıyla çizilir (tasarım + dōjutsu), burada yalnız kaş / burun / ağız
uniform vec3 hide_box = vec3(-99.0, 0.0, 0.0);   // elle kıyafet: üst y, alt y, kolda görünen bilek üstü sınırı (bağlama uzayı) — aradaki beden çizilmez
uniform vec3 hide_keep = vec3(99.0, 0.0, 0.0);   // omuz üstü: y üstü, |x| altı çizilir (kıyafetin iç rengiyle); z: kol sayılan |x|
instance uniform vec3 keep_col : instance_index(4) = vec3(-1.0);   // kişinin seti (önbellekteki beden ortak)
instance uniform vec3 skin_mul : instance_index(5) = vec3(1.0);   // kişinin ten rengi / taban ten (önbellekteki ağ ortak)
instance uniform vec3 hair_i : instance_index(6) = vec3(-1.0);     // kişinin saç rengi (kafa derisi)
instance uniform float age_l : instance_index(7) = 0.0;   // yaşlılık çizgileri (look "lines": burun-dudak, göz altı, alın)
instance uniform vec4 brow_p : instance_index(8) = vec4(0.0);   // kaş: kalınlık, eğim (+ çatık), yükseklik, boy
instance uniform float mouth_w : instance_index(9) = 0.0;   // ağız eni (-1 küçük .. +1 geniş)
instance uniform vec2 nm_art : instance_index(10) = vec2(0.0);      // x: burun çeşidi, y: ağız çeşidi (anime yüzlerinden 4 + 4)
varying vec3 lp;
varying float armw;
instance uniform vec4 fs_a : instance_index(12) = vec4(0.0);   // yaratıcı kaydırıcıları: göz arası, göz yüksekliği, burun yeri, ağız yeri (m)
instance uniform float byak : instance_index(13) = 0.0;
instance uniform vec4 mood : instance_index(14) = vec4(0.0);   // ifade: x gülme, y diş sıkma (sinir), z üzüntü (titrek), w şaşırma   // Byakugan açık: gözden şakağa / yanağa kabaran damarlar
instance uniform vec4 face_d : instance_index(11) = vec4(0.0);   // yüz şekli (yaratıcı / NPC yüz değerleri): çene eni, elmacık, yüz boyu, sivri çene
uniform float KS = 1.0;
vec3 fdisp(vec3 q) {
	float h = q.y - HB;
	if (FACE_T >= 0.0 || h < -0.03 || h > 0.12) return vec3(0.0);
	float gj = exp(-pow((h - 0.035) / 0.025, 2.0));
	float gc = exp(-pow((h - 0.062) / 0.018, 2.0)) * smoothstep(0.02, 0.05, abs(q.x));
	float lowc = 1.0 - smoothstep(0.0, 0.04, h);
	vec3 d = vec3(0.0);
	d.x = q.x * (0.15 * face_d.x * gj + 0.1 * face_d.y * gc - 0.32 * face_d.w * lowc);
	d.z = 0.004 * face_d.w * lowc * step(0.0, q.z) + 0.002 * face_d.y * gc * step(0.0, q.z);
	d.y = -face_d.z * 0.013 * (1.0 - smoothstep(0.0, 0.1, h));
	return d * KS;
}
void vertex() {
	lp = vec3(UV.x, UV.y, UV2.x);
	armw = UV2.y;
	VERTEX += fdisp(lp);
	// kıyafet altında gizlenen beden gölge de düşürmesin (5 mm üstteki kumaşı karartıyordu): o köşeler 4 cm içeri
	bool kp = lp.y > hide_keep.x && abs(lp.x) < hide_keep.y;
	if (hide_box.x > -50.0 && lp.y < hide_box.x && lp.y > hide_box.y && !kp && !(armw > 0.5 && lp.y < hide_box.z)) VERTEX -= NORMAL * 0.04;
}   // bağlama pozundaki yer (deri yüzü ve ağ deseni kemikle birlikte gider)
float sdl(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
void fragment() {
	bool kp = lp.y > hide_keep.x && abs(lp.x) < hide_keep.y;
	if (hide_box.x > -50.0 && lp.y < hide_box.x && lp.y > hide_box.y && !kp && !(armw > 0.5 && lp.y < hide_box.z)) discard;
	vec3 base = COLOR.rgb * (FRONT_FACING ? 1.0 : 0.72);
	base = mix(base, base * skin_mul, 1.0 - smoothstep(0.06, 0.14, distance(COLOR.rgb, vec3(0.92, 0.74, 0.62))));
	// kafa derisine işlenmiş saç rengi (favori, ense, saç çizgisi) kişinin saç rengine: ağaran saçın altından eski koyu renk görünüyordu
	if (hair_i.r >= 0.0 && COLOR.a > 0.9) {
		// ten -> saç geçiş tonları da (favori kenarı): rengin ten-saç doğrusu üstündeki yeri
		vec3 sk0 = vec3(0.92, 0.74, 0.62);
		vec3 hc0 = MALE > 0.5 ? vec3(0.2, 0.15, 0.13) : vec3(0.16, 0.12, 0.13);
		vec3 dv = hc0 - sk0;
		float ht = clamp(dot(COLOR.rgb - sk0, dv) / dot(dv, dv), 0.0, 1.0);
		float on = 1.0 - smoothstep(0.02, 0.05, distance(COLOR.rgb, sk0 + dv * ht));
		vec3 tgt = mix(sk0 * skin_mul, hair_i, ht) * (FRONT_FACING ? 1.0 : 0.72);
		base = mix(base, tgt, on * step(0.04, ht));
	}
	if (hide_box.x > -50.0 && kp && (lp.y < hide_box.x || (abs(lp.x) > 0.07 && lp.y < hide_box.x + 0.05)) && keep_col.r >= 0.0) base = keep_col;   // yükseltilen trapez boyun eşiğinin üstünde kalıyordu
	if (COLOR.a < 0.5) {
		float u = (lp.x + lp.z) * 140.0;
		float v = lp.y * 140.0;
		float g = min(abs(fract(u + v) - 0.5), abs(fract(u - v) - 0.5));
		base = mix(vec3(0.07, 0.06, 0.09), base, smoothstep(0.06, 0.11, g));
	}
	vec3 col = base;
	// boynun üst ucu kafanın arkasından dışarı taşıyor (ense çıkıntısı giderilince kafa arkası içeri çekildi): kafa derisiyle aynı
	// saç çizgisinin üstünde saç renginde (oyuncu: arkadan / yandan kafa arkası kel, kafayla yaka arası çıplak boşluk)
	if (lp.y > HB && lp.z < -0.005 && abs(lp.x) < 0.075 && COLOR.a > 0.9) {
		float hln = 0.02 + 28.0 * lp.x * lp.x;
		hln += 0.011 * abs(fract(lp.x / 0.013 + 0.5) - 0.5) * 2.0;   // alt kenar aşağı sivri saç uçları (düz bulanık kenar ensede ayrı siyah leke gibi duruyordu, 2026-12-12)   // ense çizgisi yumuşak U: ortada alçak, yanlara doğru yükselir
		col = mix(col, (hair_i.r >= 0.0 ? hair_i : hair_col) * (FRONT_FACING ? 1.0 : 0.72), smoothstep(hln, hln + 0.0012, lp.y - HB));
	}
"""
	if face:
		code += """
	{
		// kafa derisi saç çizgisinin üstünde saç renginde (kısa saçın tutamları arasından ten görünmesin): ensede kulak hizası, önde alın
		float hy0 = lp.y - HB;
		float azs = degrees(atan(abs(lp.x), lp.z - 0.002));   // 0 yüz ortası, 180 ense
		float hl = azs < 100.0 ? 0.165 : (azs < 112.0 ? mix(0.13, 0.066, (azs - 100.0) / 12.0) : mix(0.066, 0.022, smoothstep(112.0, 165.0, azs)));   // ense saç çizgisi çene hizasına kadar (kulak ortasında kalınca kafa arkası kel görünüyordu)
		// şakak / favori (eskiden köşe rengiyle boyanıyordu: seyrek ağda kenar merdiven basamağı gibi tırtıklıydı, 2026-12-13) — burada piksel başına
		float hv = azs < 38.0 ? 0.168 : (azs < 78.0 ? mix(0.168, 0.122, (azs - 38.0) / 40.0) : (azs < 96.0 ? mix(0.122, mix(0.118, 0.075, MALE), (azs - 78.0) / 18.0) : (azs < 102.0 ? mix(mix(0.118, 0.075, MALE), 0.13, (azs - 96.0) / 6.0) : 1.0)));
		hl = min(hl, hv);
		float jg = smoothstep(112.0, 135.0, azs);   // ensede alt kenar sivri saç uçları, keskin kenar (alın / favori eskisi gibi)
		hl += jg * 0.011 * abs(fract(lp.x / 0.013 + 0.5) - 0.5) * 2.0;
		if (COLOR.a > 0.9) col = mix(col, hair_i.r >= 0.0 ? hair_i : hair_col, smoothstep(hl, hl + mix(0.0025, 0.0012, jg), hy0));
	}
	if (lp.z > 0.02) {
		float hy = lp.y - HB;
		float ax = abs(lp.x);
		float px = fwidth(lp.x) * 1.2;
		// referans ortak tasarımı (Ino / Kurenai / Hinata / Temari): badem göz, düz kalın üst kapak irisi keser,
		// ince yüksek kaş, burun = köprü gölgesi + uç, ağız kısa çizgi + alt dudak; allık çok hafif
		float bl = length(vec2((ax - 0.047) / 0.013, (hy - 0.071) / 0.0055));
		col = mix(col, col * vec3(1.0, 0.86, 0.85), 0.25 * (1.0 - MALE) * (1.0 - smoothstep(0.4, 1.0, bl)));
		float ew = mix(0.0205, 0.018, MALE);
		float X = (ax - mix(0.0365, 0.0355, MALE)) / ew;   // 2026-12-11 oyuncu: "göz ağız burun çok ortada, derpy" — eski yüz gibi aralıklı
		float V = (hy - 0.092) / ew;
		float pxe = px / ew;
		if (byak > 0.01) {
			// Byakugan damarları (kanon: göz çevresinden şakağa ve yanağa doğru dallanan kabarık damarlar)
			vec2 ev = vec2(ax - mix(0.0365, 0.0355, MALE), hy - 0.092);
			float er = length(ev * vec2(1.0, 1.25));
			float ea = atan(ev.y, ev.x);
			float wob = ea + 0.12 * sin(er * 300.0 + ea * 3.0);
			float br = abs(fract(wob * 7.0 / 6.2832 + 0.25) - 0.5);
			float vw = mix(0.085, 0.04, smoothstep(0.014, 0.03, er));   // 2026-12-12 oyuncu: "daha belirgin"
			float pv = fwidth(br) * 1.2 + 0.002;
			float vv = (1.0 - smoothstep(vw - pv, vw + pv, br)) * smoothstep(0.0125, 0.0155, er) * (1.0 - smoothstep(0.024, 0.031, er)) * smoothstep(0.015, 0.02, ax) * (1.0 - smoothstep(0.112, 0.118, hy));   // gözün iki yanında kısa: burun üstünde / alında birleşmez
			vv *= mix(0.5, 1.0, smoothstep(-0.4, 0.3, cos(ea))) * (1.0 - 0.7 * smoothstep(0.6, 1.0, abs(sin(ea))));   // şakak ve burun yanında; tam üst / altta seyrek
			col = mix(col, col * vec3(0.5, 0.42, 0.56), clamp(vv * 1.15, 0.0, 1.0) * byak);
		}
		float tilt = 0.1 * X;
		// üst kapak: içte alçak, ortadan dışa düzleşen kavis; alt kapak sığ
		float topc = tilt + mix(0.68, 0.38, MALE) * pow(max(1.0 - X * X, 0.0), 0.42) * (0.82 + 0.18 * X) + 0.02;
		float botc = tilt - 0.36 * pow(max(1.0 - X * X, 0.0), 0.9);
		topc = mix(topc, botc + 0.06, clamp(blink, 0.0, 1.0));   // göz kırpma / acı: üst kapak iner, kapanınca kirpik çizgisi kalır
		float inside = step(abs(X), 1.0) * smoothstep(botc - pxe, botc + pxe, V) * (1.0 - smoothstep(topc - pxe, topc + pxe, V));
		vec3 ecol = vec3(0.97, 0.97, 0.99);
		vec2 ic = vec2(0.0, 0.03);
		vec2 iq = vec2((X - ic.x) / mix(0.5, 0.44, MALE), (V - ic.y) / mix(0.6, 0.52, MALE));
		float ir = length(iq);
		vec3 iris = mix(vec3(0.14, 0.32, 0.27), vec3(0.38, 0.66, 0.48), smoothstep(0.5, -0.8, iq.y));
		iris = mix(iris, vec3(0.05, 0.1, 0.09), smoothstep(0.84, 1.0, ir));
		float pr = length(vec2(iq.x / 0.36, iq.y / 0.42));
		iris = mix(iris, vec3(0.03, 0.05, 0.04), 1.0 - smoothstep(0.9, 1.0, pr));
		ecol = mix(ecol, iris, 1.0 - smoothstep(1.0 - pxe * 2.5, 1.0, ir));
		// kapak gölgesi: irisin üstü koyu
		ecol = mix(ecol, ecol * 0.62, smoothstep(0.24, 0.0, topc - V));
		float h1 = length(vec2((X - ic.x - 0.16) / 1.0, (V - ic.y - 0.16) / 1.2));
		ecol = mix(ecol, vec3(1.0), 1.0 - smoothstep(0.1, 0.12, h1));
		float h2 = length(vec2((X - ic.x + 0.14) / 1.0, (V - ic.y + 0.2) / 1.0));
		ecol = mix(ecol, vec3(1.0), (1.0 - smoothstep(0.045, 0.06, h2)) * 0.8);   // ikinci küçük parıltı
		col = mix(col, ecol, inside * own_eye);
		// üst kapak çizgisi: kalın, dışta daha kalın ve dışa uzayan kuyruk
		float tl = (0.1 + 0.12 * smoothstep(-0.5, 1.0, X)) * mix(1.0, 0.7, MALE);
		float up = smoothstep(topc - 0.03 - pxe, topc - 0.03 + pxe, V) * (1.0 - smoothstep(topc + tl - pxe, topc + tl + pxe, V)) * step(-1.02, X) * step(X, 1.0);
		float tailc = tilt + 0.02 + 0.08 * (X - 1.0);
		float tail = step(1.0, X) * (1.0 - smoothstep(1.0, 1.22, X)) * smoothstep(tailc - 0.02 - pxe, tailc - 0.02 + pxe, V) * (1.0 - smoothstep(tailc + 0.16 * (1.22 - X) / 0.22 - pxe, tailc + 0.16 * (1.22 - X) / 0.22 + pxe, V));
		col = mix(col, vec3(0.1, 0.06, 0.07), max(up, tail * (1.0 - MALE)) * own_eye);
		// alt çizgi: yalnız dış üçte bir, ince
		float lo = (1.0 - smoothstep(0.025, 0.025 + pxe * 1.5, abs(V - botc + 0.01))) * smoothstep(0.25, 0.6, X) * step(X, 1.0);
		col = mix(col, vec3(0.32, 0.18, 0.18), lo * 0.8 * own_eye);
		// kapak kıvrımı: üstte ince çizgi
		float cr2 = (1.0 - smoothstep(0.014, 0.014 + pxe * 1.5, abs(V - topc - 0.36))) * smoothstep(-0.3, 0.1, X) * (1.0 - smoothstep(0.7, 0.98, X));
		col = mix(col, vec3(0.55, 0.38, 0.38), cr2 * 0.55 * own_eye);
		// kaş SIFIRDAN (2026-12-12, refs/yuzler; kural eye-style-refs): tek fırça darbesi, iki ucu sivri.
		// kadın: ince, gözden yüksekte, yumuşak kavis; erkek: göze yakın, iç yarısı dolgun, dışa incelip hafif iner
		float bx0 = mix(0.0165, 0.0145, MALE) + fs_a.x;
		float bx1 = mix(0.0615, 0.0595, MALE) + fs_a.x + 0.006 * brow_p.w;
		float bu = (ax - bx0) / (bx1 - bx0);
		float buc = clamp(bu, 0.0, 1.0);
		float byc = mix(mix(0.1195, 0.1175, buc) + 0.0045 * sin(3.14159 * pow(buc, 0.85)),
			mix(0.1065, 0.109, buc) + 0.0022 * sin(3.14159 * pow(buc, 0.6)), MALE);   // Naruto: kaş göze yakın, erkekte iç uç alçak
		byc += (worry + mood.z - anger - mood.y * 0.8 - brow_p.y * 0.6) * 0.0028 * (1.0 - buc) + brow_p.z * 0.0035 + fs_a.y + mood.w * 0.003 + mood.x * 0.001;   // öfke: iç uç iner, kaygı: iç uç kalkar
		float bt = mix(0.0007 * pow(sin(3.14159 * buc), 0.7) + 0.00008,
			0.0018 * smoothstep(0.0, 0.12, buc) * (1.0 - smoothstep(0.3, 1.0, buc)) + 0.00045 * (1.0 - buc) * smoothstep(0.0, 0.05, buc) + 0.0001, MALE);
		bt *= 1.0 + 0.55 * brow_p.x;
		float brow = step(0.0, bu) * step(bu, 1.0) * (1.0 - smoothstep(bt - px, bt + px, abs(hy - byc)));
		vec3 brc = mix(vec3(0.24, 0.16, 0.16), vec3(0.11, 0.08, 0.08), MALE);
		if (hair_i.r >= 0.0) brc = mix(brc, hair_i * 0.82, smoothstep(0.35, 0.6, dot(hair_i, vec3(0.3, 0.59, 0.11))));   // ağaran / açık saçta kaş da saç renginde
		col = mix(col, brc, brow);
		// burun: ışık almayan yanda köprü çizgisi (gözler arasından inen), ucun altında küçük üçgen gölge
		int nk = int(nm_art.x + 0.5);
		float hyn = hy - fs_a.z;
		// 0 küçük köprü + uç (Ino / Hinata), 1 uzun köprü (Minato / Itachi), 2 yalnız uç gölgesi (Sakura / çocuk), 3 L çizgi (Kakashi / Asuma)
		float btop = nk == 1 ? 0.085 : 0.077;
		float bridge = sdl(vec2(lp.x, hyn), vec2(-0.0038, btop), vec2(nk == 3 ? -0.0042 : -0.003, 0.0655));
		float bw = 0.00045 * smoothstep(btop, btop - 0.006, hyn) + 0.00012;
		col = mix(col, col * vec3(0.86, 0.74, 0.72), (nk == 2 ? 0.0 : 1.0) * (1.0 - smoothstep(bw - px, bw + px, bridge)));
		if (nk == 3) {
			float foot = sdl(vec2(lp.x, hyn), vec2(-0.0042, 0.0652), vec2(0.0012, 0.0638));
			col = mix(col, col * vec3(0.78, 0.62, 0.6), 1.0 - smoothstep(0.0003 - px, 0.0003 + px, foot));
		} else {
			float tipy = (hyn - 0.0615) / 0.0026;
			float tipx = lp.x / ((nk == 2 ? 0.0028 : 0.0036) * (1.0 - clamp(tipy, -1.0, 1.0) * 0.5));
			float tip = step(abs(tipx), 1.0) * step(-1.0, tipy) * step(tipy, 0.0);
			col = mix(col, col * vec3(0.84, 0.7, 0.68), tip * 0.9);
		}
		// ağız: kısa düz çizgi, köşeler hafif yukarı; altında kısa alt dudak gölgesi
		if (age_l > 0.01) {
			// yaş çizgileri: burun kanadından ağız köşesine, göz altı torbası, alında iki ince çizgi
			float nl = sdl(vec2(ax, hy), vec2(0.0135, 0.0645), vec2(0.0215, 0.0385));
			float ub = abs(length(vec2((ax - 0.039) / 0.016, (hy - 0.0845) / 0.006)) - 1.0) * 0.006 + step(0.0845, hy) * 1.0;
			float fh1 = abs(hy - 0.158 - 0.002 * ax / 0.03) + step(0.03, ax);
			float fh2 = abs(hy - 0.166 - 0.002 * ax / 0.03) + step(0.026, ax);
			float al = (1.0 - smoothstep(0.00028 - px, 0.00028 + px, nl)) * smoothstep(0.0, 0.5, age_l)
				+ (1.0 - smoothstep(0.00022 - px, 0.00022 + px, ub)) * smoothstep(0.3, 0.8, age_l)
				+ (1.0 - smoothstep(0.00022 - px, 0.00022 + px, min(fh1, fh2))) * smoothstep(0.5, 1.0, age_l);
			col = mix(col, col * vec3(0.8, 0.66, 0.64), clamp(al, 0.0, 1.0) * 0.8);
		}
		// ===== ağız SIFIRDAN (2026-12-12, refs/yuzler): üst dudak çizgisi (uçlara incelir), köşe çentikleri, alt dudak gölgesi;
		// açılınca koyu ağız içi + dil + üst dişler. İfade: gülme (köşeler kalkar, dişler), sinir (köşeler iner, dişler sıkılır),
		// üzüntü (köşeler iner, titrek), şaşırma (yuvarlak açık). Tasarımlar: 0 düz, 1 geniş sert, 2 gülümseme, 3 küçük, 4 yan gülüş,
		// 5 asık, 6 minik, 7 sırıtış (dişli), 8 küçük "o", 9 kedi ağzı
		int mk = int(nm_art.y + 0.5);
		// x: en, y: gülüş (+) / asıklık (-), z: yan çekiş, w: hep açık payı
		vec4 MT = mk == 1 ? vec4(1.25, -0.35, 0.0, 0.0) : mk == 2 ? vec4(1.0, 0.9, 0.0, 0.0) : mk == 3 ? vec4(0.72, 0.3, 0.0, 0.0)
			: mk == 4 ? vec4(0.95, 0.45, 0.6, 0.0) : mk == 5 ? vec4(0.92, -0.8, 0.0, 0.0) : mk == 6 ? vec4(0.5, 0.0, 0.0, 0.0)
			: mk == 7 ? vec4(1.15, 1.0, 0.0, 0.32) : mk == 8 ? vec4(0.55, 0.0, 0.0, 0.5) : mk == 9 ? vec4(0.85, 0.2, 0.0, 0.0) : vec4(1.0, 0.12, 0.0, 0.0);
		float smi = clamp(MT.y + mood.x * 1.6 - anger * 0.7 - worry * 0.6 - mood.z * 1.1, -1.2, 1.4);
		float opn = clamp(mouth + MT.w + mood.x * 0.35 + mood.w * 0.6, 0.0, 1.2);
		float teeth = clamp(step(6.5, float(mk)) * step(float(mk), 7.5) + mood.x + anger * step(0.3, mouth) + mood.y, 0.0, 1.0);
		float mhw = mix(0.0098, 0.0112, MALE) * MT.x * (1.0 + 0.45 * mouth_w) * (1.0 + 0.18 * mood.x - 0.25 * mood.w);
		float mx = lp.x / mhw;
		float ax2 = mx + MT.z * 0.35 * mx * mx * sign(mx);   // yan gülüş: bir köşe daha çok kalkar
		float cu = smi * 0.0026 * pow(abs(mx), 1.6) * (1.0 + MT.z * 0.8 * sign(mx));   // köşe kalkışı (+) / inişi (-)
		float tremble = mood.z * 0.00025 * sin(mx * 9.0 + TIME * 18.0);
		float my0 = 0.0335 + fs_a.w;
		float round_o = step(7.5, float(mk)) * step(float(mk), 8.5) + mood.w;   // "o" ağzı: yuvarlak
		float yU = my0 + cu + tremble + (mk == 9 ? 0.0015 * (1.0 - abs(abs(mx) * 2.0 - 1.0)) : 0.0);
		float dep = opn * mix(0.0105, 0.0085, MALE) * mix(pow(max(1.0 - mx * mx, 0.0), 0.65), sqrt(max(1.0 - mx * mx, 0.0)), clamp(round_o, 0.0, 1.0));
		float yL = my0 + cu * 0.55 - dep;
		float inm = step(abs(mx), 1.0);
		// ağız içi
		float inside_m = inm * step(0.04, opn) * smoothstep(yL - px, yL + px, hy) * (1.0 - smoothstep(yU - px, yU + px, hy));
		float dv = clamp((hy - yL) / max(yU - yL, 0.00001), 0.0, 1.0);   // 0 dip, 1 tavan
		vec3 mc = mix(vec3(0.66, 0.36, 0.36), vec3(0.2, 0.08, 0.08), smoothstep(0.12, 0.4, dv));   // dipte dil, gerisi koyu ağız içi   // dipte dil, yukarıda koyu
		float tw = teeth * smoothstep(0.6, 0.64, dv) * (1.0 - smoothstep(0.82, 0.98, abs(mx)));
		mc = mix(mc, vec3(0.97, 0.96, 0.93), tw);
		if (mood.y > 0.5) { mc = mix(mc, vec3(0.97, 0.96, 0.93), step(0.08, dv) * (1.0 - smoothstep(0.85, 0.98, abs(mx)))); mc = mix(mc, vec3(0.35, 0.22, 0.22), 1.0 - smoothstep(0.02, 0.06, abs(dv - 0.5))); }   // sıkılmış dişler: iki sıra, arada çizgi
		col = mix(col, mc, inside_m);
		// üst dudak çizgisi: ortada dolgun, uçlara incelir; açılınca ağzı çevreler
		float lt = (0.00042 + 0.00022 * MALE) * (1.0 - 0.55 * mx * mx) + 0.00012;
		float line_u = inm * (1.0 - smoothstep(lt - px, lt + px, abs(hy - yU)));
		float line_l = inm * step(0.04, opn) * (1.0 - smoothstep(lt * 0.7 - px, lt * 0.7 + px, abs(hy - yL)));
		vec3 lc = mix(vec3(0.36, 0.15, 0.16), vec3(0.3, 0.14, 0.13), MALE);
		col = mix(col, lc, max(line_u, line_l));
		// köşe çentikleri: gülünce köşede yukarı, asıkken aşağı kısa çizgi
		for (int sdi = 0; sdi < 2; sdi++) {
			float sg = sdi == 0 ? -1.0 : 1.0;
			vec2 c0 = vec2(sg * mhw, my0 + smi * 0.0026 * (1.0 + MT.z * 0.8 * sg) + (yL - yU) * 0.0);
			vec2 c1 = c0 + vec2(sg * 0.0012, sign(smi) * 0.0016) * max(smoothstep(0.3, 0.9, abs(smi)), 0.1);
			float ck = sdl(vec2(lp.x, hy), c0, c1);
			col = mix(col, lc, (1.0 - smoothstep(0.00028 - px, 0.00028 + px, ck)) * smoothstep(0.3, 0.9, abs(smi)));
		}
		// alt dudak: altta kısa gölge çizgisi (ağız açılınca aşağı iner)
		float lipy = yL - 0.0042 - 0.0008 * MALE;
		float lipl = sdl(vec2(lp.x, hy), vec2(-0.0027, lipy), vec2(0.0027, lipy));
		col = mix(col, col * vec3(0.84, 0.7, 0.7), 1.0 - smoothstep(0.00045 - px, 0.00045 + px, lipl));
	}
"""
	code += """
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
}
void light() {
	// oyunun karakter ışığıyla aynı: iki bantlı anime gölgesi, güneş / ay rengi, fenerler; yüz daha yumuşak gölgelenir
	float ndl = dot(NORMAL, LIGHT);
	float t = smoothstep(-0.03, 0.05, ndl) * 0.6 + smoothstep(0.42, 0.5, ndl) * 0.4;
	// 2026-12-11 oyuncu: "yüz pötür pötür, boyun farklı renk": yüz kabartması iki bantlı gölgede leke leke aydınlanıyordu.
	// Anime gibi yüz + boyun neredeyse düz ışık (yalnız hafif yön), ikisi aynı değerde: renk farkı kalmaz.
	float ff = FACE_T < 0.0 ? 1.0 : smoothstep(1.27, 1.33, lp.y) * step(abs(lp.x), 0.07);
	float lit = mix(t * ATTENUATION, (0.8 + 0.2 * smoothstep(-0.2, 0.5, ndl)) * mix(0.75, 1.0, ATTENUATION), 0.9 * ff);   // gövdenin aydınlık yüzüyle aynı parlaklık (yüz parlıyordu)
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 shade = mix(vec3(0.29, 0.31, 0.43) * g_shade, vec3(1.0), lit);
		// sıcak güneş açık teni sarıya çeviriyordu (kullanıcı: "sap sarı parlıyor"): ışık rengi yarı nötre, aydınlık bant %60 (gölge tarafı aynı)
		vec3 lc = mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.3333))), 0.45);
		DIFFUSE_LIGHT += lc * shade * mix(1.0, 0.6, smoothstep(0.5, 1.0, lit)) / PI;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * (0.35 + 0.65 * t) * ATTENUATION / PI;
	}
}
"""
	code = code.replace("CULLM", "cull_disabled" if two else "cull_back")
	if OS.get_environment("PB_DBG") == "1":
		code = code.replace("DIFFUSE_LIGHT += lc", "DIFFUSE_LIGHT += 0.0 * lc")
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("HB", HB)
	m.set_shader_parameter("FACE_T", -0.5 if face else 0.0)
	m.set_shader_parameter("MALE", 1.0 if M else 0.0)
	var ol := Shader.new()
	ol.code = """
shader_type spatial;
render_mode unshaded, cull_front;
uniform float w = 0.0022;
uniform vec3 hide_box = vec3(-99.0, 0.0, 0.0);
uniform vec3 hide_keep = vec3(99.0, 0.0, 0.0);
uniform float HB = 1.405;
uniform float FACE_T = 0.0;
varying vec3 lp;
varying float armw;
instance uniform float byak : instance_index(13) = 0.0;
instance uniform vec4 mood : instance_index(14) = vec4(0.0);   // ifade: x gülme, y diş sıkma (sinir), z üzüntü (titrek), w şaşırma   // Byakugan açık: gözden şakağa / yanağa kabaran damarlar
instance uniform vec4 face_d : instance_index(11) = vec4(0.0);   // yüz şekli (yaratıcı / NPC yüz değerleri): çene eni, elmacık, yüz boyu, sivri çene
uniform float KS = 1.0;
vec3 fdisp(vec3 q) {
	float h = q.y - HB;
	if (FACE_T >= 0.0 || h < -0.03 || h > 0.12) return vec3(0.0);
	float gj = exp(-pow((h - 0.035) / 0.025, 2.0));
	float gc = exp(-pow((h - 0.062) / 0.018, 2.0)) * smoothstep(0.02, 0.05, abs(q.x));
	float lowc = 1.0 - smoothstep(0.0, 0.04, h);
	vec3 d = vec3(0.0);
	d.x = q.x * (0.15 * face_d.x * gj + 0.1 * face_d.y * gc - 0.32 * face_d.w * lowc);
	d.z = 0.004 * face_d.w * lowc * step(0.0, q.z) + 0.002 * face_d.y * gc * step(0.0, q.z);
	d.y = -face_d.z * 0.013 * (1.0 - smoothstep(0.0, 0.1, h));
	return d * KS;
}
void vertex() {
	lp = vec3(UV.x, UV.y, UV2.x);
	// kafanın alt / arka kenarı boyna girdiği yerde çizgi çizmez (yandan / arkadan boynun ortasında yatay çizik vardı); çene hattı önde kalır
	float ww = w;
	if (FACE_T < 0.0) ww *= 1.0 - max(1.0 - smoothstep(-0.012, 0.012, lp.z), (1.0 - smoothstep(0.036, 0.046, abs(lp.x))) * (1.0 - smoothstep(0.03, 0.045, lp.z))) * (1.0 - smoothstep(0.05, 0.08, lp.y - HB));   // çene altı boyna girdiği yer de
	// boyun kafanın içine girdiği yerde dış çizgi kafanın altında yatay çizik yapıyordu (yandan boynun ortasında): orada çizgi yok
	if (FACE_T >= 0.0) ww *= 1.0 - smoothstep(HB - 0.035, HB - 0.01, lp.y) * step(abs(lp.x), 0.065) * step(lp.y, HB + 0.2);
	VERTEX += NORMAL * ww + fdisp(lp);
	armw = UV2.y;
}
void fragment() {
	bool kp = lp.y > hide_keep.x && abs(lp.x) < hide_keep.y;
	if (hide_box.x > -50.0 && lp.y < hide_box.x && lp.y > hide_box.y && !kp && !(armw > 0.5 && lp.y < hide_box.z)) discard;
	ALBEDO = pow(vec3(0.16, 0.1, 0.1), vec3(2.2));
}
"""
	var om := ShaderMaterial.new()
	om.shader = ol
	om.set_shader_parameter("w", 0.0 if OS.get_environment("PB_NOOL") == ("f" if face else "b") else outline)
	om.set_shader_parameter("HB", HB)
	om.set_shader_parameter("FACE_T", -0.5 if face else 0.0)
	m.next_pass = om
	return m


# ------------------------------------------------------------------ çekim: tam boy 4 açı + yüz 2 açı

# ================================================================== oyun iskeletine bağlama (deneme gövdesi)
## Test sürümünde F10: kapalı -> kadın -> erkek. Gövde, oyunun karakter iskeletine (aynı animasyonlar, pozlar, IK) derilenir:
## kemik boyları bu bedenin eklemlerine göre ayarlanır, bağlama pozu her kemiği bu bedenin uzvu boyunca hizalar.
static var hair_override := ""   # test: sıradaki modelin saçı
static var mode := int(OS.get_environment("PROTO")) if OS.has_environment("PROTO") else 0   # 2026-12-13: kafa VRoid (eski bağış yolu + VRoid kaydırıcıları); yeni çizim kafa PROTO=-1   # -1: oyuncunun cinsiyetine göre (yeni model varsayılan, 2026-12-11), 0 kapalı (eski beden), 1 kadın, 2 erkek
## Anime yüz tipleri (yaratıcıda "Yüz N", NPC'de yüz kimliğinden): [yüz şekli (çene eni, elmacık, boy, sivri çene), burun, ağız]
## Burun 0 küçük köprü + uç, 1 uzun köprü, 2 yalnız uç, 3 L çizgi; ağız 0 kısa düz, 1 geniş sert, 2 gülümseme, 3 küçük
const FACE_TYPES := [
	[Vector4(0.0, 0.0, 0.0, 0.0), 0, 0],       # standart
	[Vector4(-0.2, 0.9, -0.6, -0.7), 2, 2],    # yuvarlak, genç, güler yüz (Naruto tipi)
	[Vector4(-0.6, -0.4, 0.1, 1.0), 0, 0],     # sivri, soğuk (Sasuke tipi)
	[Vector4(-0.4, -0.3, 0.8, 0.5), 1, 0],     # uzun, zarif (Itachi / Neji tipi)
	[Vector4(1.0, -0.3, 0.3, -0.6), 3, 1],     # köşeli, sert (Asuma / Kiba tipi)
	[Vector4(0.6, 1.0, -0.3, -0.8), 2, 2],     # dolgun (Chōji tipi)
	[Vector4(-0.2, -0.6, 0.5, 0.3), 3, 0],     # olgun, dar (Kakashi tipi)
	[Vector4(-0.3, 0.4, -0.2, 0.2), 0, 3],     # yumuşak (Hinata / Ino tipi)
	[Vector4(1.0, 0.3, 0.2, -1.0), 1, 1],      # geniş kare çene (Gai tipi)
	[Vector4(-0.8, -0.8, 0.9, 0.8), 1, 3]]     # keskin, uzun, ince (Orochimaru tipi)
const FS_EG := 0.0011   # kaydırıcı adımı: göz arası (m)
const FS_EH := 0.0013   # göz yüksekliği
const CREATOR_SLIDERS := [["Göz Arası", "fs_eg"], ["Göz Yüksekliği", "fs_eh"], ["Göz Boyu", "fs_es"], ["Burun Yeri", "fs_nh"], ["Ağız Yeri", "fs_mh"], ["Çene Eni", "fs_jw"], ["Çene Ucu", "fs_ch"]]
static var _cache := {}
## 2026-12-12 oyuncu kararı: beden ESKİ beden (kıyafetler ona ayarlı), yeni modelden yalnız KAFA (boyun + yüz + kulak + saç). PB_FULL=1: tam yeni beden
static var head_only := OS.get_environment("PB_FULL") == ""
var _part := 0   # 0 hepsi, 1 saçsız beden, 2 yalnız saç
var hand_paths := {}

const CHAIN := {"Hips": "Spine", "Spine": "Chest", "Chest": "UpperChest", "UpperChest": "Neck", "Neck": "Head",
	"Shoulder": "UpperArm", "UpperArm": "LowerArm", "LowerArm": "Hand", "Hand": "MiddleProximal",
	"IndexProximal": "IndexIntermediate", "IndexIntermediate": "IndexDistal", "MiddleProximal": "MiddleIntermediate", "MiddleIntermediate": "MiddleDistal",
	"RingProximal": "RingIntermediate", "RingIntermediate": "RingDistal", "LittleProximal": "LittleIntermediate", "LittleIntermediate": "LittleDistal",
	"ThumbMetacarpal": "ThumbProximal", "ThumbProximal": "ThumbDistal", "UpperLeg": "LowerLeg", "LowerLeg": "Foot", "Foot": "Toes"}
const FINGERS := ["Index", "Middle", "Ring", "Little"]


## BEDEN TİPLERİ (Shinobi Striker "Body Types" referansı: varsayılan / kısa / kaslı / uzun; çocukluk yaşla gelir, ayrı tip değil).
## head: kafa ölçeği · sh: omuz genişliği · arm: kol boyu · torso: gövde boyu · tw: gövde / kalça eni · thick: uzuv kalınlığı · h: toplam boy
## Kalça yüksekliği sabit (animasyonun ayak basışı bozulmasın): boy farkı bütün modelin ölçeğiyle.
const BT_BASE := {"head": 1.0, "sh": 1.0, "arm": 0.93, "torso": 1.0, "tw": 1.0, "thick": 1.0, "h": 1.0, "hand": 0.87, "nl": 1.0, "lw": 1.12, "fw": 1.2, "fl": 0.94}   # hand: el+parmak boyu, nl: boyun boyu
const BODY_TYPES := {
	"m": {"varsayilan": {"head": 1.05, "sh": 1.07, "nl": 0.74, "lw": 1.14},   # anime: büyük kafa, geniş omuz; kalın uzuv / geniş kalça (Striker) yok   # 2026-12-11 oyuncu: "Striker beden tipinden önce daha güzeldi": varsayılan = asıl oranlar
		"kisa": {"head": 1.06, "sh": 1.08, "tw": 1.03, "thick": 1.14, "h": 0.93},
		"kasli": {"head": 1.04, "sh": 1.22, "tw": 1.12, "thick": 1.34, "h": 1.03},
		"uzun": {"head": 1.0, "sh": 1.13, "tw": 1.03, "thick": 1.14, "arm": 0.96, "torso": 1.03, "h": 1.07}},
	"f": {"varsayilan": {"head": 1.06, "sh": 1.03, "nl": 0.77, "arm": 0.97, "lw": 1.05, "fw": 1.15},
		"kisa": {"head": 1.06, "sh": 1.02, "tw": 1.04, "thick": 1.13, "h": 0.93, "arm": 0.97, "lw": 1.05, "fw": 1.15},
		"kasli": {"head": 1.03, "sh": 1.12, "tw": 1.08, "thick": 1.26, "h": 1.02, "arm": 0.97, "lw": 1.05, "fw": 1.15},
		"uzun": {"head": 1.0, "sh": 1.05, "tw": 1.03, "thick": 1.12, "arm": 1.0, "torso": 1.03, "h": 1.07, "lw": 1.05, "fw": 1.15}}}
var BT := BT_BASE.duplicate()
var _mph := {}   # kemik -> [j0, j1, S] (beden biçimi)
var HAIRK := ""     # saç modeli (AnimeHair anahtarı)
## Saçın arka açısı uzatılır (2026-12-13): yeni kafanın arka kafatası eskisinden aşağı iner; aynı açıdaki saç çizgisi enseye ulaşmıyor,
## kafanın arkası / kulak arkası çıplak deri (yalnız boya) kalıyordu. Laboratuvar kafasındaki ayar (0.3 / 12)
static var FACE_HAIR_TOP := float(OS.get_environment("PB_FTOP")) if OS.has_environment("PB_FTOP") else 0.135   # yüzün önündeki perçem bu yüksekliğin üstüne toplanır
static var HAIR_RY := float(OS.get_environment("PB_HRY")) if OS.has_environment("PB_HRY") else 0.0995   # saç kütlesi elipsinin dikey yarıçapı (yeni kafa derisi tepede 6.7 cm)
static var HAIR_BK := float(OS.get_environment("PB_BK")) if OS.has_environment("PB_BK") else 0.3
static var HAIR_BK2 := float(OS.get_environment("PB_BK2")) if OS.has_environment("PB_BK2") else 12.0
var OUTFIT := OS.get_environment("PB_OUTFIT")   # "" deneme kıyafeti, "chunin"
const VEST := Color(0.44, 0.5, 0.36)            # chūnin yeleği yeşili (referans: Konoha Flak Jacket)
const STEEL := Color(0.72, 0.74, 0.78)
const SWIRL := Color(0.72, 0.12, 0.1)


static func hook(cm) -> void:
	if mode == 0 or cm == null or not is_instance_valid(cm) or cm.skel == null or cm.has_meta("proto_body"):
		return
	var md := mode
	if md < 0:
		md = 1 if (cm.get("look") is Dictionary and String(cm.look.get("gender", "m")) == "f") else 2
	var pb = load("res://scripts/actors/proto_body.gd").new()
	# kıyafet: oyunun elle kıyafet sistemi (set tarifleri) bu bedenin ölçüsünden kurar
	var sid0 := OS.get_environment("PB_SET")
	if sid0 == "" and cm.get("look") is Dictionary:
		sid0 = String(cm.look.get("set_id", ""))
	if sid0 == "set_chunin":   # bu beden için baştan yapılan chūnin (set_el_bm)
		sid0 = "set_chunin_y"
	if not head_only and pb.OUTFIT == "" and sid0 != "" and load("res://scripts/actors/set_el.gd").has(sid0):
		pb.OUTFIT = "set:" + sid0
	pb.set_sex(md == 2)
	var tp := OS.get_environment("PB_TYPE")
	if tp == "":
		tp = String(cm.look.get("btype", "varsayilan")) if cm.get("look") is Dictionary else "varsayilan"
	pb.set_type(tp)
	# saç: oyunun saç modelleri (AnimeHair) yeni kafaya; karakterin seçtiği saç ya da deneme ortam değişkeni
	pb.HAIRK = hair_override if hair_override != "" else OS.get_environment("PB_HAIR")
	if pb.HAIRK == "" and cm.get("look") is Dictionary:
		var hd = cm.HAIR_DONORS.get(cm.look.get("hair_style", ""), null)
		if hd is Array and hd.size() > 2 and load("res://scripts/actors/anime_hair.gd").has(String(hd[2])):
			pb.HAIRK = String(hd[2])
		elif load("res://scripts/actors/anime_hair.gd").STYLES.has(String(cm.look.get("hair_style", ""))):
			pb.HAIRK = String(cm.look["hair_style"])
	var _pt := Time.get_ticks_usec()
	pb.apply(cm)
	if OS.get_environment("PBT") != "":
		print("PBT %s %.0f ms" % [pb.OUTFIT, (Time.get_ticks_usec() - _pt) / 1000.0])
	if not head_only:
		cm.scale = Vector3.ONE * float(pb.BT["h"]) * (float(cm.age_scale) if cm.get("age_scale") != null else 1.0)


func set_type(tp: String) -> void:
	BT = BT_BASE.duplicate()
	var d: Dictionary = BODY_TYPES["m" if M else "f"].get(tp, BODY_TYPES["m" if M else "f"]["varsayilan"])
	for kk in d:
		BT[kk] = float(d[kk])
	if OS.get_environment("PB_BT") != "":   # deneme: {"head": 1.1, ...}
		var e = JSON.parse_string(OS.get_environment("PB_BT"))
		if e is Dictionary:
			for kk in e:
				BT[kk] = float(e[kk])


## Bir kemiğin eklem -> çocuk yönünde L, dikinde t ölçek
static func _aniso(d: Vector3, L: float, t: float) -> Basis:
	if d.length() < 1e-6:
		return Basis.IDENTITY.scaled(Vector3.ONE * t)
	d = d.normalized()
	var cols := []
	for e in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		cols.append(d * d.dot(e) * L + (e - d * d.dot(e)) * t)
	return Basis(cols[0], cols[1], cols[2])


## Beden biçimi: eklemleri zincir boyunca katsayılarla taşır, her kemiğe çevresini biçimleyen ölçek verir.
## Deri her köşede kendi kemik ağırlıklarıyla bu kemik dönüşümlerinin karışımını alır (eklemde iki kemik aynı noktaya gider).
func _morph_build(sk: Skeleton3D, B: Dictionary, J: Dictionary, tip: Dictionary) -> Array:
	var J1 := {}
	var hd: float = BT["head"]; var sh: float = BT["sh"]; var al: float = BT["arm"]; var tl: float = BT["torso"]
	var tw: float = BT["tw"]; var th: float = BT["thick"]
	var order := []
	for b in sk.get_bone_count():
		order.append(sk.get_bone_name(b))
	for nm in order:
		if not J.has(nm):
			continue
		var pb := sk.get_bone_parent(B[nm])
		var pa := ""
		while pb >= 0:
			if J.has(sk.get_bone_name(pb)):
				pa = sk.get_bone_name(pb)
				break
			pb = sk.get_bone_parent(pb)
		if pa == "":
			J1[nm] = J[nm]
			continue
		var base: String = String(nm).trim_prefix("Left").trim_prefix("Right")
		var d: Vector3 = (J[nm] as Vector3) - (J[pa] as Vector3)
		match base:
			"Spine", "Chest", "UpperChest", "Neck":
				d.y *= tl
			"Head":   # boyun boyu (anime: kısa boyun; oyuncu "zürafa gibi")
				d *= tl * float(BT.get("nl", 1.0))
			"Shoulder":
				d.x *= sh
				d.y *= tl
			"UpperArm":
				d.x *= sh * sh
			"LowerArm", "Hand":
				d *= al
			"UpperLeg":
				d.x *= tw * float(BT.get("lw", 1.0))   # bacaklar kalçadan aralıklı, dümdüz iner (ref: bacak ekseni boyun %5.6'sı)
			"Toes":
				d.z *= float(BT.get("fl", 1.0))
			_:
				if pa.ends_with("Hand") or _is_finger(base):
					d *= float(BT.get("hand", 1.0))
		J1[nm] = (J1[pa] as Vector3) + d
	_mph = {}
	for nm in J:
		var bi: int = B[nm]
		var base: String = String(nm).trim_prefix("Left").trim_prefix("Right")
		var sd := String(nm).substr(0, String(nm).length() - base.length())
		var cn: String = sd + String(CHAIN.get(base, ""))
		var dir: Vector3 = ((J[cn] as Vector3) - (J[nm] as Vector3)) if CHAIN.has(base) and J.has(cn) else Vector3.ZERO
		var S := Basis.IDENTITY
		match base:
			"Head":
				S = Basis.IDENTITY.scaled(Vector3.ONE * hd)
			"Neck":
				S = Basis.IDENTITY.scaled(Vector3(lerpf(1.0, th, 0.5), tl, lerpf(1.0, th, 0.5)))
			"Hips", "Spine", "Chest", "UpperChest":
				var wx := tw * (lerpf(1.0, sh, 0.8) if base == "UpperChest" else lerpf(1.0, sh, 0.4) if base == "Chest" else 1.0)
				S = Basis.IDENTITY.scaled(Vector3(wx, tl, lerpf(1.0, tw, 0.6) * lerpf(1.0, th, 0.4)))
			"Shoulder":
				S = Basis.IDENTITY.scaled(Vector3(sh, 1.0, 1.0) * lerpf(1.0, th, 0.6))
			"UpperArm", "LowerArm":
				S = _aniso(dir, al, th)
			"UpperLeg", "LowerLeg":
				S = _aniso(dir, 1.0, lerpf(1.0, th, 0.75))
			"Hand":
				S = Basis.IDENTITY.scaled(Vector3.ONE * lerpf(1.0, th, 0.4) * float(BT.get("hand", 1.0)))
			"Foot", "Toes":   # ayak kısa ve enli (ref: taban eni boyun %6'sı; dar uzun palet değil)
				S = Basis.IDENTITY.scaled(Vector3(float(BT.get("fw", 1.0)), 1.0, float(BT.get("fl", 1.0))))
			_:
				if _is_finger(base):
					S = Basis.IDENTITY.scaled(Vector3.ONE * float(BT.get("hand", 1.0)))
		_mph[bi] = [J[nm], J1[nm], S]
	var tip1 := {}
	for nm in tip:
		var e: Array = _mph.get(B[nm], [Vector3.ZERO, Vector3.ZERO, Basis.IDENTITY])
		tip1[nm] = (e[1] as Vector3) + (e[2] as Basis) * ((tip[nm] as Vector3) - (e[0] as Vector3))
	return [J1, tip1]


static func _is_finger(base: String) -> bool:
	for f in ["Thumb", "Index", "Middle", "Ring", "Little"]:
		if base.begins_with(f):
			return true
	return false


## Göz katmanı: yüz derisinin göz çevresi üçgenleri, 0.7 mm dışarıda, aynı kemik bağıyla (oyunun göz çizimi bunun üstüne)
func _eye_card(g: Dictionary, k: float) -> ArrayMesh:
	var V: PackedVector3Array = g["v"]
	var N: PackedVector3Array = g["n"]
	var UV: PackedVector2Array = g["uv"]
	var UV2: PackedVector2Array = g["uv2"]
	var Bo: PackedInt32Array = g["b"]
	var Wt: PackedFloat32Array = g["w"]
	var I: PackedInt32Array = g["i"]
	var ok := func(vi: int) -> bool:
		var hy: float = UV[vi].y - HB
		return absf(UV[vi].x) < 0.078 and hy > 0.068 and hy < 0.132 and UV2[vi].x > 0.0
	var remap := {}
	var o := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}
	for t in range(0, I.size(), 3):
		if not (ok.call(I[t]) and ok.call(I[t + 1]) and ok.call(I[t + 2])):
			continue
		for q in 3:
			var vi: int = I[t + q]
			if not remap.has(vi):
				remap[vi] = o["v"].size()
				o["v"].append(V[vi] + N[vi] * 0.0007 * k)
				o["n"].append(N[vi])
				o["uv"].append(UV[vi])
				o["uv2"].append(UV2[vi])
				for j in 4:
					o["b"].append(Bo[vi * 4 + j])
					o["w"].append(Wt[vi * 4 + j])
			o["i"].append(remap[vi])
	var m := ArrayMesh.new()
	if o["i"].is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = o["v"]
	a[Mesh.ARRAY_NORMAL] = o["n"]
	a[Mesh.ARRAY_TEX_UV] = o["uv"]
	a[Mesh.ARRAY_TEX_UV2] = o["uv2"]
	a[Mesh.ARRAY_BONES] = o["b"]
	a[Mesh.ARRAY_WEIGHTS] = o["w"]
	a[Mesh.ARRAY_INDEX] = o["i"]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Oyunun göz malzemesi (tasarım, renk, dōjutsu, sennin / canavar gözü) bu yüze: eski yüzün malzemesi varsa kopyası (o anki durum korunur),
## yoksa kişinin görünüşünden yeni; karakterin göz işlevleri (set_dojutsu_eyes vb.) bundan sonra bu malzemeyi sürer
func _eye_mat(cm) -> ShaderMaterial:
	var old = cm.get("eye_mat")
	var em: ShaderMaterial
	if old is ShaderMaterial and old.shader != null and String(old.shader.resource_path).ends_with("anime_eye.gdshader"):
		em = old.duplicate()
	else:
		em = ShaderMaterial.new()
		em.shader = load("res://shaders/anime_eye.gdshader")
		var lk: Dictionary = cm.look if cm.get("look") is Dictionary else {}
		if lk.has("eye"):
			em.set_shader_parameter("eye_color", lk["eye"])
		em.set_shader_parameter("line_col", Color(0.07, 0.05, 0.06) if M else Color(0.2, 0.12, 0.1))
	# göz biçimi kişinin yüz değerleriyle (açıklık, eğim, kapak, iris): yaratıcıdaki Göz Ayarı / İris seçimi
	var lk2: Dictionary = cm.look if cm.get("look") is Dictionary else {}
	var fv2: Array = (cm.face_values(lk2) as Array).duplicate()
	for kk in [["esize", 1.6], ["eopen", 2.2], ["etilt", 2.0], ["iris", 1.6]]:   # oyuncu: "yüz seçenekleri neredeyse hiçbir şeyi değiştirmiyor" — göz farkı belirgin
		var ii := int(cm.FP[kk[0]])
		if ii < fv2.size():
			fv2[ii] = float(fv2[ii]) * float(kk[1])
	var ap: Dictionary = cm.eye_art_params(cm.eye_art_of(lk2), fv2, not M)
	for pk in ap:
		em.set_shader_parameter(pk, ap[pk])
	var esz := float(fv2[int(cm.FP["esize"])]) if fv2.size() > int(cm.FP["esize"]) else 0.0
	var esp := float(fv2[int(cm.FP["espace"])]) if fv2.size() > int(cm.FP["espace"]) else 0.0
	var ed := (0.0338 if M else 0.0348) * 2.0 * 1.12 * (1.0 + 0.1 * clampf(esz, -1.0, 1.0)) * (1.0 + 0.05 * float(lk2.get("fs_es", 0)))
	# göz arası İÇ KÖŞEDEN (2026-12-13, oyuncu "bazı gözler çok yakın bazıları çok uzak"): eskiden merkez sabitti, göz çizimi büyüklükle iki kez
	# büyüdüğü için iri gözde iç köşeler birbirine değiyor, küçük gözde açılıyordu; artık iç köşe aralığı sabit (rastgele ±%12), göz dışa doğru büyür
	var ia := float((ap["ey_a"] as Vector4).x) if ap.has("ey_a") else -0.235
	var ex := (0.0129 if M else 0.0142) * (1.0 + 0.12 * clampf(esp, -1.0, 1.0)) + float(lk2.get("fs_eg", 0)) * FS_EG - ia * ed
	var eh := float(lk2.get("fs_eh", 0)) * FS_EH
	em.set_shader_parameter("use_uv", 1.0)
	em.set_shader_parameter("eye_c_r", Vector3(-ex, HB + 0.0925 + eh, 0.0))
	em.set_shader_parameter("eye_c_l", Vector3(ex, HB + 0.0925 + eh, 0.0))
	em.set_shader_parameter("eye_d", ed)
	var ip = em.get_shader_parameter("iris_p")
	if ip is Vector4:
		em.set_shader_parameter("iris_r3", (ip as Vector4).x * ed)
	em.render_priority = 1
	return em


## Köşeyi kemik ağırlıklarıyla biçimle
func _mp(p: Vector3, w: Dictionary) -> Vector3:
	if _mph.is_empty():
		return p
	var o := Vector3.ZERO
	var tot := 0.0
	for bi in w:
		var e = _mph.get(int(bi))
		if e == null:
			continue
		var ww := float(w[bi])
		o += ((e[1] as Vector3) + (e[2] as Basis) * (p - (e[0] as Vector3))) * ww
		tot += ww
	return o / tot if tot > 1e-6 else p


func set_sex(male: bool) -> void:
	M = male
	MK = not male
	NIN = male
	if OUTFIT == "chunin" or OUTFIT.begins_with("set:"):   # chūnin üniforması iki cinste aynı (lacivert gömlek + pantolon üstüne yelek)
		NIN = true
		MK = false
	AXO = 0.012 if M else 0.0
	AT = 1.07 if M else 1.0
	HT = 1.05 if M else 1.0
	SC = 1.05 if M else 1.0


func _palm_n(s: float) -> Vector3:
	return Vector3(-s, 0, 0).rotated(_hand_down(s), HAND_TW * s)


## Yol üzerinde en yakın noktanın yay uzunluğu oranı (0..1)
static func _path_t(p: Vector3, path: Array) -> float:
	var total := 0.0
	var best := INF
	var bt := 0.0
	var acc := 0.0
	var lens := []
	for i in path.size() - 1:
		var l: float = ((path[i + 1] as Vector3) - (path[i] as Vector3)).length()
		lens.append(l)
		total += l
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var ab: Vector3 = (path[i + 1] as Vector3) - a
		var h := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-12), 0.0, 1.0)
		var d := (a + ab * h - p).length_squared()
		if d < best:
			best = d
			bt = acc + float(lens[i]) * h
		acc += float(lens[i])
	return bt / maxf(total, 1e-6)


## Zincir ağırlığı: knots [[kemik, başlangıç t], ...] artan; eklemde bw genişliğinde yumuşak geçiş
static func _chain_w(t: float, knots: Array, bw: float) -> Dictionary:
	var w := {}
	var n := knots.size()
	for i in n:
		var t0: float = knots[i][1]
		var a := 1.0 if i == 0 else smoothstep(t0 - bw, t0 + bw, t)
		var b := 1.0
		if i < n - 1:
			var t1: float = knots[i + 1][1]
			b = 1.0 - smoothstep(t1 - bw, t1 + bw, t)
		var v := a * b
		if v > 0.001:
			w[knots[i][0]] = float(w.get(knots[i][0], 0.0)) + v
	return w


static func _mix(w: Dictionary, bone: int, amt: float) -> Dictionary:
	if amt <= 0.001 or bone < 0:
		return w
	var o := {}
	for k in w:
		o[k] = float(w[k]) * (1.0 - amt)
	o[bone] = float(o.get(bone, 0.0)) + amt
	return o


func apply(cm) -> void:
	var _a0 := Time.get_ticks_usec()
	var sk: Skeleton3D = cm.skel
	var nb := sk.get_bone_count()
	var B := {}
	for b in nb:
		B[sk.get_bone_name(b)] = b
	var hips: int = B["Hips"]
	var vr_h := sk.get_bone_global_rest(hips).origin.y
	var k := vr_h / 0.9
	var hf_go: Transform3D = cm._grest(B["Head"])   # eski kafanın takma çerçevesi (kafalık / maske buna göre kuruldu)
	var bk_go := {}   # eski gövdenin takma çerçeveleri (sırt / bel eşyaları)
	for bn in ["Hips", "Spine", "Chest", "UpperChest"]:
		bk_go[B[bn]] = cm._grest(B[bn])
	var bk_old := Vector2(cm._grest(hips).origin.y, cm._grest(B["Neck"]).origin.y)
	var vr_n := sk.get_bone_global_rest(B["Neck"]).origin.y
	# ---- eklemler (bu bedenin uzayında)
	var J := {"Hips": Vector3(0, 0.9, 0.0), "Neck": Vector3(0, 1.335, -0.014), "Head": Vector3(0, 1.42, -0.008)}
	# omurga eklemleri bu bedenin kendi oranında: üst göğüs eklemi omuz hizasının hemen altında. İskeletin kendi oranında (bel-boyun arasının %66'sı)
	# eklem göğsün ortasına düşüyor, eğilme animasyonları (çömelik yürüyüş: üst göğüs 81°) sırtın yarısını birden devirip kambur + öne fırlamış boyun yapıyordu
	var sf := {"Spine": 0.16, "Chest": 0.47, "UpperChest": 0.8}
	if OS.get_environment("PB_SF") != "":
		var e9 = JSON.parse_string(OS.get_environment("PB_SF"))
		sf = {"Spine": e9[0], "Chest": e9[1], "UpperChest": e9[2]}
	for nm in ["Spine", "Chest", "UpperChest"]:
		J[nm] = Vector3(0, lerpf(0.9, 1.335, float(sf[nm])), -0.006)
	var tip := {}
	var paths := {}
	for s in [1.0, -1.0]:
		var sd := "Left" if s > 0 else "Right"
		var ap := _arm_path(s)
		var ie := 0
		for i in ap.size():
			if absf((ap[i] as Vector3).y - 1.05) < absf((ap[ie] as Vector3).y - 1.05):
				ie = i
		J[sd + "Shoulder"] = Vector3(0.022 * s, 1.31, -0.012)
		J[sd + "UpperArm"] = ap[4]
		J[sd + "LowerArm"] = ap[ie]
		J[sd + "Hand"] = ap[ap.size() - 1]
		var full := ap.duplicate()
		var wr: Vector3 = ap[ap.size() - 1]
		var dn := _hand_down(s)
		for i in range(1, 17):
			var t := float(i) / 16.0
			full.append(wr + dn * (0.075 * HS * t) + Vector3(-s, 0, 0) * 0.004 * sin(t * PI))
		paths[sd + "arm"] = full
		var hm := _hand(s)
		paths[sd + "hand"] = hm
		for f in 4:
			var fp: Array = hand_paths["%d_%d" % [int(s), f]]
			J[sd + FINGERS[f] + "Proximal"] = fp[6]
			J[sd + FINGERS[f] + "Intermediate"] = fp[12]
			J[sd + FINGERS[f] + "Distal"] = fp[17]
			tip[sd + FINGERS[f] + "Distal"] = fp[fp.size() - 1]
		var tp: Array = hand_paths["%d_t" % int(s)]
		J[sd + "ThumbMetacarpal"] = tp[0]
		J[sd + "ThumbProximal"] = tp[6]
		J[sd + "ThumbDistal"] = tp[12]
		tip[sd + "ThumbDistal"] = tp[tp.size() - 1]
		var lp := _leg_path(s)
		paths[sd + "leg"] = lp
		var iu := 0
		var ik := 0
		for i in lp.size():
			if absf((lp[i] as Vector3).y - 0.86) < absf((lp[iu] as Vector3).y - 0.86):
				iu = i
			if absf((lp[i] as Vector3).y - 0.47) < absf((lp[ik] as Vector3).y - 0.47):
				ik = i
		J[sd + "UpperLeg"] = lp[iu]
		J[sd + "LowerLeg"] = lp[ik]
		J[sd + "Foot"] = lp[lp.size() - 1]
		J[sd + "Toes"] = Vector3(0.068 * s, 0.022, 0.11)
		tip[sd + "Toes"] = Vector3(0.07 * s, 0.02, 0.17)
	var J0 := J.duplicate()   # deri ağırlıkları biçimsiz bedende hesaplanır
	var jt := _morph_build(sk, B, J, tip)
	J = jt[0]
	tip = jt[1]
	# ---- bağlama pozu: her kemik ebeveyninin düzeltmesini alır, sonra kendi uzvuna (çocuk eklemine) en kısa dönüşle hizalanır
	var R := {}
	var T := {}
	for b in nb:
		var nm := sk.get_bone_name(b)
		var p := sk.get_bone_parent(b)
		var G := sk.get_bone_global_rest(b)
		var Rp: Basis = R[p] if p >= 0 else Basis.IDENTITY
		var o: Vector3
		if J.has(nm):
			o = (J[nm] as Vector3) * k
		elif p >= 0:
			o = (T[p] as Transform3D) * sk.get_bone_rest(b).origin
		else:
			o = G.origin
		var base := nm.trim_prefix("Left").trim_prefix("Right")
		var sd2 := nm.substr(0, nm.length() - base.length())
		var cn: String = sd2 + String(CHAIN.get(base, "")) if CHAIN.has(base) else ""
		var tg = null
		var rd := Vector3.ZERO
		if base == "Foot" or base == "Toes":
			pass   # ayak hizalanmaz: animasyonun düz basışı bu ayağı da düz bastırır (hizalanınca burun aşağı sarkıyordu)
		elif cn != "" and J.has(cn) and B.has(cn):
			tg = (J[cn] as Vector3) * k
			rd = sk.get_bone_global_rest(B[cn]).origin - G.origin
		elif tip.has(nm) and p >= 0:
			tg = (tip[nm] as Vector3) * k
			rd = G.origin - sk.get_bone_global_rest(p).origin
		var r: Basis = Rp
		if tg != null and rd.length() > 1e-5 and ((tg as Vector3) - o).length() > 1e-5:
			var a: Vector3 = (Rp * rd).normalized()
			var bd: Vector3 = ((tg as Vector3) - o).normalized()
			if base == "Hand":
				var s3 := 1.0 if sd2 == "Left" else -1.0
				r = _frame(bd, _palm_n(s3)) * _frame(a, Rp * Vector3(0, -1, 0)).transposed() * Rp
			else:
				r = Basis(Quaternion(a, bd)) * Rp
		R[b] = r
		T[b] = Transform3D(r * G.basis, o)
	if head_only:   # iskelet eski bedenin: yeni kafa, kafa eklemi eski kafa ekleminin üstüne gelecek biçimde bağlanır
		var dl: Vector3 = (T[B["Head"]] as Transform3D).origin - sk.get_bone_global_rest(B["Head"]).origin + Vector3(0, HO_DROP * k, HO_BACK * k)   # kafa biraz aşağı: eski bedenin boynu kısa, yeni kafa küçük (çene yakaya yakın)
		for b in nb:
			var g9 := sk.get_bone_global_rest(b)
			T[b] = Transform3D(g9.basis, g9.origin + dl)
	# kemik boyları bu bedene: animasyonlar yalnız dönüş taşır (kalça yeri hariç), boylar kalıcı
	for b in (0 if head_only else nb):
		var p := sk.get_bone_parent(b)
		if p < 0:
			continue
		var L: Transform3D = (T[p] as Transform3D).affine_inverse() * (T[b] as Transform3D)
		sk.set_bone_rest(b, Transform3D(sk.get_bone_rest(b).basis, L.origin))
		sk.set_bone_pose_position(b, L.origin)
	# önbellek iki parça: beden (cins + beden tipi + kıyafet türü; set fark etmez) ve saç (+ saç modeli). NPC'lerin çoğu aynı bedeni paylaşır:
	# tek anahtarda saç / set farkı her kişide bedeni baştan kurduruyordu (kişi başı 2.3 sn)
	if OS.get_environment("PBT") != "":
		print("PBS0 %.0f" % ((Time.get_ticks_usec() - _a0) / 1000.0))
	var oc := "set" if OUTFIT.begins_with("set:") else OUTFIT
	var ck := "%s|%d|%s|%s|%.3f|%s|%.4f" % [M, nb, str(BT), oc, k, head_only]   # k: iskelet ölçüsü (erkek / kadın iskeleti farklı; ölçü karışırsa beden ile saç birbirine oturmaz)
	if not _cache.has(ck):
		_part = 1
		_cache[ck] = _build_skinned(B, J0, paths, k)
	var hk := ck + "|" + HAIRK
	if OS.get_environment("PBT") != "":
		print("PBK body=%s hair=%s %s" % [_cache.has(ck), _cache.has(hk), hk])
		print("PBG k=%.4f head=%s donor=%s" % [k, str(_mph.get(B["Head"])), str(cm.get("donor_name") if cm.get("donor_name") != null else sk.get_parent().name)])
	if not _cache.has(hk):
		# saç kurulumu kişi başı 0.5-1.1 sn (köyde dolaşırken her yeni saçta takılma): bir kez kurulur, diske yazılır, sonra diskten gelir
		var dkey := "hair|%s|%s|%s|%s|%.3f|%.2f|%.1f|%.3f|%s" % [M, str(BT), HAIRK if HAIRK != "" else ("s3" if M else "f4"), OUTFIT == "chunin", k, HAIR_BK, HAIR_BK2, FACE_HAIR_TOP, OS.get_environment("PB_NOEAR"), HAIR_RY]   # saç yalnız bunlara bağlı (kıyafet / beden anahtarı değil)
		var dp := _pb_pick(dkey)
		var dm = MeshArr.load_lean(dp) if FileAccess.file_exists(dp) else null
		if dm is ArrayMesh and dm.get_surface_count() > 0 and dm.has_meta("hair_pack"):
			_cache[hk] = {"hair": dm, "hair_pack": dm.get_meta("hair_pack")}
			if OS.get_environment("PBT") != "":
				print("PBD disk hit")
		else:
			if OS.get_environment("PBT") != "":
				print("PBM miss ", dkey, " ", dp)
			_part = 2
			_cache[hk] = _build_skinned(B, J0, paths, k)
			(_cache[hk] as Dictionary)["disk"] = dp   # sallanma zinciri de hesaplanınca birlikte diske yazılır (aşağıda)
	_part = 0
	if OS.get_environment("PBT") != "":
		print("PBS1 %.0f" % ((Time.get_ticks_usec() - _a0) / 1000.0))
	var hp: Dictionary = _cache[hk]
	var skin := Skin.new()
	skin.set_bind_count(nb)
	for b in nb:
		skin.set_bind_bone(b, b)
		skin.set_bind_pose(b, (T[b] as Transform3D).affine_inverse())
	var hf_vis := {}
	for c in sk.get_children():
		if c.has_meta("hf") or (c.has_meta("bk") and not head_only):
			for mi in ([c] if c is MeshInstance3D else c.find_children("*", "MeshInstance3D", true, false)):
				if mi.visible:
					hf_vis[mi] = true
	if head_only:   # eski beden + kıyafeti kalır; yalnız eski yüz, eski saç ve kafa eşyaları (yeni kafaya oturtulacak) gizlenir
		for mi in cm.find_children("*", "MeshInstance3D", true, false):
			if hf_vis.has(mi) or (String(mi.name) in ["VFace", "VHair", "HairDangle"] and not mi.has_meta("proto")):   # HairDangle: eski saçın sallanan tutamları yeni kafanın üstünde havada kalıyordu (yanda yüzü kapatan bloklar, arkada kuyruk)
				mi.visible = false
		var bm0 = cm.body_mesh.get_surface_override_material(0) if cm.body_mesh != null else null
		if bm0 is ShaderMaterial:
			bm0.set_shader_parameter("head_off", cm._grest(B["Head"]).origin.y + HO_CUT)
			bm0.set_shader_parameter("scalp_cut", Vector4(99, -99, 99, 0))   # eski kafanın ense boyaması (saç rengi) kalan boyunda leke yapıyordu
	else:
		for mi in cm.find_children("*", "MeshInstance3D", true, false):
			mi.visible = false
	_hf_refit(cm, sk, B["Head"], T[B["Head"]], k, hf_go, hf_vis)
	if not head_only:
		_bk_refit(cm, sk, B, T, J, k, bk_go, bk_old, hf_vis)
	var mi2 := MeshInstance3D.new()
	mi2.name = "ProtoBody"
	mi2.set_meta("proto", true)
	var pk: Dictionary = (_cache[ck] as Dictionary).duplicate()
	(pk["mesh"] as ArrayMesh).set_meta("ck", ck)
	if hp.has("hair"):
		pk["hair"] = hp["hair"]
	mi2.mesh = pk["mesh"]
	sk.add_child(mi2)
	mi2.skin = skin
	mi2.skeleton = NodePath("..")
	mi2.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.6) * k, Vector3(3.2, 3.4, 3.2) * k)   # deri animasyonla bağlama kutusundan taşar: dar açıda kırpılıp kayboluyordu
	if cm.get("look") is Dictionary:
		var lsk = cm.look.get("skin")
		if lsk is Color:
			mi2.set_instance_shader_parameter("skin_mul", Vector3(lsk.r / SKIN.r, lsk.g / SKIN.g, lsk.b / SKIN.b))
		var lhc = cm.look.get("hair")
		if lhc is Color:
			mi2.set_instance_shader_parameter("hair_i", Vector3(lhc.r, lhc.g, lhc.b))
		# burun / ağız çeşidi: seçilmişse o, yoksa yüz kimliğinden (kişiden kişiye değişir, aynı kişi hep aynı)
		var fh := absi(hash(int(cm.look.get("face_id", 0)) * 7919 + 13))
		var ft: Array = FACE_TYPES[int(cm.look.get("face_id", 0)) % FACE_TYPES.size()]
		var na := int(cm.look.get("nose_art", int(ft[1])))
		var ma := int(cm.look.get("mouth_art", int(ft[2])))
		if OS.get_environment("PB_NM") != "":
			var e := OS.get_environment("PB_NM").split(",")
			na = int(e[0])
			ma = int(e[1])
		mi2.set_instance_shader_parameter("nm_art", Vector2(na, ma))
		# yaratıcının yüz seçimleri / NPC yüz değerleri (eski bedendeki gibi): yüz şekli köşeleri kaydırır, kaş / ağız çizimi değişir
		var fv: Array = cm.face_values(cm.look)
		var FPd: Dictionary = cm.FP
		var fvv := func(kk: String) -> float: return float(fv[int(FPd[kk])]) if int(FPd[kk]) < fv.size() else 0.0
		var fb0: Vector4 = ft[0]
		var fsl := func(kk: String) -> float: return float(cm.look.get(kk, 0))   # yaratıcı kaydırıcıları (-5 .. +5)
		# yüz tipi + kişinin değeri toplanınca çene eni 2'ye, çene ucu -2'ye çıkıyordu (çene ucu %60 genişliyor: "karşıdan buldog suratı"); toplam sınırlı
		var fd4: Vector4 = fb0 + Vector4(fvv.call("jaw") + fsl.call("fs_jw") * 0.2, fvv.call("cheek"), fvv.call("flen"), fvv.call("chin") + fsl.call("fs_ch") * 0.2)
		fd4 = Vector4(clampf(fd4.x, -1.0, 0.4), clampf(fd4.y, -1.0, 0.8), clampf(fd4.z, -1.0, 1.0), clampf(fd4.w, -0.2, 1.2))
		mi2.set_instance_shader_parameter("face_d", fd4)
		mi2.set_instance_shader_parameter("fs_a", Vector4(fsl.call("fs_eg") * FS_EG, fsl.call("fs_eh") * FS_EH, fsl.call("fs_nh") * 0.0012, fsl.call("fs_mh") * 0.0012))
		mi2.set_instance_shader_parameter("brow_p", Vector4(fvv.call("bthick"), fvv.call("btilt"), fvv.call("bheight"), fvv.call("blen")))
		mi2.set_instance_shader_parameter("mouth_w", fvv.call("mouth"))
		mi2.set_instance_shader_parameter("age_l", clampf(float(cm.look.get("lines", 0.0)), 0.0, 1.0))
	if OS.get_environment("PBT") != "":
		print("PBS2 %.0f" % ((Time.get_ticks_usec() - _a0) / 1000.0))
	cm.set_meta("proto_body", mi2)   # yaşlanma (refresh_years / apply_shape) yeni bedenin saçını, kafa derisini, çizgilerini canlı günceller
	if OUTFIT.begins_with("set:"):
		var _wt := Time.get_ticks_usec()
		_wear_set(cm, mi2, OUTFIT.substr(4), T, J0)
		if OS.get_environment("PBT") != "":
			print("PBW %.0f ms" % ((Time.get_ticks_usec() - _wt) / 1000.0))
	# saç kafaya, etek kalçaya takılı sallanma zinciri (oyunun ikincil hareket sistemi: yerçekimi, savrulma, gövdeye çarpma)
	if pk.has("hair"):
		var hc := _mp(Vector3(0, HB + 0.1515, -0.008), {B["Head"]: 1.0}) * k
		if not hp.has("hair_pack"):
			hp["hair_pack"] = Dangle.sectors(pk["hair"], Transform3D.IDENTITY, hc, hc.y + 0.02 * k, {"fade": 0.09})
		if hp.has("disk"):   # saç + sallanma zinciri tek dosyada: köyde yeni saç görünce 0.5-1 sn hesap bir daha yapılmaz
			var dp2 := String(hp["disk"])
			hp.erase("disk")
			if (pk["hair"] as ArrayMesh).get_surface_count() > 0:
				(pk["hair"] as ArrayMesh).set_meta("hair_pack", hp["hair_pack"])
				DirAccess.make_dir_recursive_absolute(dp2.get_base_dir())
				MeshArr.save_lean(pk["hair"], dp2)
		var hmi := _hang(cm, sk, "Head", T[B["Head"]], hp["hair_pack"], pk["hair"])
		_hair_under_gear(cm, hmi)
		var hcl = cm.look.get("hair") if cm.get("look") is Dictionary else null
		if hcl is Color and hmi != null:
			var hm0 = (pk["hair"] as ArrayMesh).surface_get_material(0)
			if hm0 is ShaderMaterial:
				var hm1: ShaderMaterial = hm0.duplicate()
				hm1.set_shader_parameter("tint", hcl)
				hmi.material_override = hm1
				cm.set_meta("proto_hair", hm1)
		# alın koruyucu / başlık: saçın eşyanın dışına taşan kısmı eski saçtaki gibi piksel piksel kesilir (köşe itme yetmiyordu:
		# bandın önünden geçen perçem bandı örtüyordu, 2026-12-12). Maske eski kafanın model uzayında; dönüşüm _hf_m
		if hmi != null and _hf_m != null:
			var hmo = hmi.material_override
			if not (hmo is ShaderMaterial):
				var hs0 = (pk["hair"] as ArrayMesh).surface_get_material(0)
				if hs0 is ShaderMaterial:
					hmo = hs0.duplicate()
					hmi.material_override = hmo
			if hmo is ShaderMaterial:
				cm._hair_mats.append([hmo, _hf_m])
				# alında bant (anime saçlı eski düzende saç bu şeride bastırılı kurulurdu, kesme yoktu): yeni saç için bandın eğik şeridi
				var lk3: Dictionary = cm.look
				if cm.band_on_head(lk3) and not String(lk3.get("band_wear", "alin")) in cm.BAND_OVER_HAIR and cm.band_ring.size() > 1 and cm._hm_slabs.size() < 2:
					var by3: float = float(cm.band_ring[0]) + 0.01
					var rr3: PackedFloat32Array = cm._tilted_ring(by3, cm.BAND_DROP)
					var n3 := rr3.size()
					if n3 > 3:
						var at3 := func(a: float) -> float: return rr3[int(floor((a + PI) / TAU * n3)) % n3]
						var rf3: float = at3.call(PI * 0.5)
						var rb3: float = at3.call(-PI * 0.5)
						var rx3: float = minf(at3.call(0.0), at3.call(PI - 0.001)) + 0.006
						var cz3: float = cm.skull_c.z + (rf3 - rb3) * 0.5
						var rz3: float = (rf3 + rb3) * 0.5 + 0.006
						var tl3: float = cm.BAND_DROP / maxf(rf3 + rb3, 0.05)   # önde by, arkada by - drop
						var yc3: float = by3 - cm.BAND_DROP * 0.5   # merkez z'de şeridin yüksekliği
						cm.hair_mask_slab(yc3 - 0.02, yc3 + 0.021, Vector2(cm.skull_c.x, cz3), rx3, rz3, tl3)
				cm._apply_hair_mask()
				if OS.get_environment("PBT") != "":
					var hv: PackedVector3Array = (hmi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					var yy := Vector2(INF, -INF)
					for vq in hv:
						var pq: Vector3 = _hf_m * vq
						yy = Vector2(minf(yy.x, pq.y), maxf(yy.y, pq.y))
					print("PBHM slabs=%s planes=%s hairY(eski uzay)=%s mats=%d" % [str(cm._hm_slabs), str(cm._hm_planes), str(yy), cm._hair_mats.size()])
	if pk.has("skirt"):
		if not pk.has("skirt_pack"):
			var sv: PackedVector3Array = (pk["skirt"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var top := -INF
			for q in sv:
				top = maxf(top, q.y)
			var sc: Dictionary = Dangle.sector_chains([sv], Vector3(0, 0.8 * k, 0), top - 0.025 * k, {"sectors": 14, "points": 5, "min_len": 0.06, "fade": 0.03,
				"def": {"stiff": 0.5, "stiff_tip": 0.32, "damp": 0.78, "grav": 0.35, "drag": 1.2, "air": 0.1, "follow": 0.72, "col_r": 0.012, "col_from": 2}})
			pk["skirt_pack"] = {} if sc.is_empty() else Dangle.build(pk["skirt"], sc["defs"], func(i, _v, si): return (sc["assign"] as Callable).call(i, si))
		(_cache[ck] as Dictionary)["skirt_pack"] = pk["skirt_pack"]
		_hang(cm, sk, "Hips", T[hips], pk["skirt_pack"], pk["skirt"])
	var fc := FaceCtl.new()
	fc.cm = cm
	fc.mat = pk["face_mat"]
	(pk["face_mat"] as ShaderMaterial).set_shader_parameter("KS", k)
	var fom = (pk["face_mat"] as ShaderMaterial).next_pass
	if fom is ShaderMaterial:
		fom.set_shader_parameter("KS", k)
	fc.body = mi2
	if pk.has("eyecard") and (pk["eyecard"] as ArrayMesh).get_surface_count() > 0 and OS.get_environment("PB_OWNEYE") == "":
		var ec := MeshInstance3D.new()
		ec.name = "ProtoEyes"
		ec.set_meta("proto", true)
		ec.mesh = pk["eyecard"]
		ec.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sk.add_child(ec)
		ec.skin = skin
		ec.skeleton = NodePath("..")
		ec.custom_aabb = mi2.custom_aabb
		var em := _eye_mat(cm)
		ec.material_override = em
		cm.eye_mat = em
		cm.sclera_mat = em
		fc.eye = em
		(pk["face_mat"] as ShaderMaterial).set_shader_parameter("own_eye", 0.0)
	else:
		(pk["face_mat"] as ShaderMaterial).set_shader_parameter("own_eye", 1.0)
	cm.add_child(fc)
	cm.set_meta("face_ctl", fc)   # konuşma ağzı (set_mouth) yeni yüzün kendi ağzını açar
	_watch_hide(cm)


## Oyunun elle kıyafet sistemi bu bedene: sistem bedeni karakterin beden ağından ölçer, bu yüzden kurulum süresince beden ağı bu gövde
## İskeletin dinlenme duruşu T (kollar yana); bu beden kollar aşağıda bağlı: kurulum süresince iskelet bu bedenin bağlama duruşuna alınır,
## kıyafet sistemi kolu / bacağı bedenle aynı yerde ölçer (yoksa kollar T duruşunda kurulup yana açık kalıyordu)
## Kafa / yüz eşyaları eski kafanın ölçüsünde kurulu (alın koruyucu, kafalık, maske): göz hizası, tepe ve alın çevresi (ön / arka / yan)
## eşleşecek biçimde bu kafaya oturtulur. Kafa kemiğine takılı olanlar kalır; gövdeye sarılanlar (boyun, bel, kol) eski bedenin ölçüsünde -> gizli.
var _hf_m = null   # bu bedenin ağ uzayı -> eski kafanın model uzayı (başlıkların saç maskesi o uzayda kayıtlı)
static var _hsq := {}
## Başlığın altındaki saç: eski bedende maske bölgesindeki saç çizilmiyordu; burada köşeler başlığın içine bastırılır (şapkadan / banttan taşmaz).
## Kafayı tümden saran başlıkta saç hiç çizilmez.
func _hair_under_gear(cm, hmi: MeshInstance3D) -> void:
	if hmi == null or hmi.mesh == null or not (cm.get("look") is Dictionary):
		return
	var hs = cm.look.get("head_style")
	if hs != null and (String(hs) in ["kabuto", "kapuson"] or load("res://scripts/actors/head_v2.gd").hides_hair(hs)):
		hmi.visible = false
		return
	var slabs: Array = cm._hm_slabs
	var planes: Array = cm._hm_planes
	var cone: Vector4 = cm._hm_cone
	if _hf_m == null or (slabs.is_empty() and planes.is_empty() and cone.w <= 0.0):
		return
	var M: Transform3D = _hf_m
	var key := "%d|%s|%s|%s|%s|%s" % [hmi.mesh.get_instance_id(), str(slabs), str(planes), str(cone), str(cm._hm_cone_b), str(M)]
	if not _hsq.has(key):
		if _hsq.size() > 300:
			_hsq.clear()
		var Mi := M.affine_inverse()
		var src: ArrayMesh = hmi.mesh
		var out := ArrayMesh.new()
		var cb: Vector2 = cm._hm_cone_b
		for si in src.get_surface_count():
			var arr := src.surface_get_arrays(si)
			var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in V.size():
				var p := M * V[i]
				var ch := false
				for pl in planes:
					var n := Vector3(pl.x, pl.y, pl.z)
					var d: float = n.dot(p) - float(pl.w)
					if d > 0.0:
						p -= n * (d + 0.002)
						ch = true
				for sl in slabs:
					var s4: Vector4 = sl[0]
					var c2: Vector2 = sl[1]
					if p.y >= s4.x and p.y <= s4.y:
						var q := Vector2((p.x - c2.x) / s4.z, (p.z - c2.y) / s4.w)
						var ql := q.length()
						if ql > 1.0:
							p.x = c2.x + q.x / ql * s4.z * 0.985
							p.z = c2.y + q.y / ql * s4.w * 0.985
							ch = true
				if cone.w > 0.0 and p.y > cb.x:
					if p.y > cone.y - 0.004:
						p.y = cone.y - 0.004
						ch = true
					var lim := maxf((cone.y - p.y) * cone.w - cb.y - 0.002, 0.0)
					var r2 := Vector2(p.x - cone.x, p.z - cone.z)
					if r2.length() > lim:
						r2 = r2.normalized() * lim if r2.length() > 1e-5 else Vector2.ZERO
						p.x = cone.x + r2.x
						p.z = cone.z + r2.y
						ch = true
				if ch:
					V[i] = Mi * p
			arr[Mesh.ARRAY_VERTEX] = V
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, src.surface_get_format(si))
			out.surface_set_material(si, src.surface_get_material(si))
		_hsq[key] = out
	hmi.mesh = _hsq[key]


static var _bk_sec := {}
## Eski gövdenin bir yükseklikteki kesiti: [arka z, ön z, yarı en] (model uzayı, +Z ön)
static func _old_section(cm, y: float) -> Array:
	var key := "%d|%.3f" % [cm.body_mesh.mesh.get_instance_id(), y]
	if not _bk_sec.has(key):
		if _bk_sec.size() > 200:
			_bk_sec.clear()
		var lo := INF
		var hi := -INF
		var hw := 0.0
		for q in (cm._body_vs() as PackedVector3Array):
			if absf(q.y - y) < 0.015 and absf(q.x) < 0.2:
				lo = minf(lo, q.z)
				hi = maxf(hi, q.z)
				hw = maxf(hw, absf(q.x))
		_bk_sec[key] = [lo, hi, hw]
	return _bk_sec[key]


## Sırt / bel eşyaları (parşömen, kabak, kemer...) eski gövdenin ölçüsünde kurulu: bel-boyun yüksekliği, sırt / göğüs yüzeyi ve gövde eni
## eşleşecek biçimde bu gövdeye oturtulur (gövde kemiklerine takılı olanlar).
func _bk_refit(cm, sk: Skeleton3D, B: Dictionary, T: Dictionary, J: Dictionary, k: float, go_of: Dictionary, old: Vector2, vis: Dictionary) -> void:
	var fix := {}
	for c in sk.get_children():
		if not (c is BoneAttachment3D) or not c.has_meta("bk") or c.has_meta("hf_fit") or c.get_child_count() == 0:
			continue
		var b := sk.find_bone(String(c.bone_name))
		if not go_of.has(b) or cm.body_mesh == null or cm.body_mesh.mesh == null:
			continue
		if not fix.has(b):
			var go: Transform3D = go_of[b]
			var ti := (T[b] as Transform3D).affine_inverse()
			var chest: bool = b == int(B["UpperChest"]) or b == int(B["Chest"])
			var f := 0.62 if chest else 0.12
			var so := _old_section(cm, lerpf(old.x, old.y, f))
			if float(so[1]) - float(so[0]) < 0.05 or float(so[2]) < 0.05:
				continue
			var w := {(int(B["Chest"]) if chest else int(B["Spine"])): 1.0}
			var yb := lerpf(0.9, 1.335, f)
			var q := func(p: Vector3) -> Vector3: return go * (ti * (_mp(p, w) * k))
			var hn: Vector3 = go * (ti * ((J["Hips"] as Vector3) * k))
			var nn: Vector3 = go * (ti * ((J["Neck"] as Vector3) * k))
			var fr: Vector3 = q.call(_tsurf(yb, 0.0, 0.0))
			var bk: Vector3 = q.call(_tsurf(yb, PI, 0.0))
			var sd: Vector3 = q.call(_tsurf(yb, PI * 0.5, 0.0))
			var sy := (nn.y - hn.y) / maxf(old.y - old.x, 0.05)
			var sz := (fr.z - bk.z) / (float(so[1]) - float(so[0]))
			var sx := absf(sd.x - fr.x) / float(so[2])
			var Fm := Transform3D(Basis.from_scale(Vector3(sx, sy, sz)), Vector3(fr.x, hn.y - sy * old.x, bk.z - sz * float(so[0])))
			fix[b] = go.affine_inverse() * Fm * go
			if OS.get_environment("PBT") != "":
				print("PBBK %s s=(%.3f,%.3f,%.3f) t=%s eski: bel %.3f boyun %.3f arka %.3f on %.3f yan %.3f | yeni: bel %.3f boyun %.3f arka %.3f on %.3f yan %.3f" % [c.bone_name, sx, sy, sz, str(Fm.origin.snapped(Vector3.ONE * 0.001)), old.x, old.y, so[0], so[1], so[2], hn.y, nn.y, bk.z, fr.z, absf(sd.x - fr.x)])
		c.set_meta("hf_fit", true)
		var hold: Node3D = c.get_child(0)
		hold.transform = (fix[b] as Transform3D) * hold.transform
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			mi.set_meta("proto", true)
			if vis.has(mi):
				mi.visible = true


## Yüz eşyası yeni yüzün dışında kalsın (2026-12-12): eşyalar eski kafanın kabuğuna göre kurulup kutu ölçeğiyle taşınıyor; yeni yüzün
## çenesi / yanağı / burnu farklı olduğundan bez maske, peçe gibi yüze yapışan parçalar tenin içinde kalıyordu. Göz hizasının altındaki
## (çene - göz arası) köşeler yeni kafanın kendi yüzeyiyle (_head_pt) karşılaştırılır; içeride kalan, yüzeyin 3 mm dışına itilir.
## q: beden uzayı -> eşya uzayı dönüşümü (_hf_refit). Sonuç kaynak ağ + dönüşüm başına bir kez hesaplanır.
static var HO_CUT := float(OS.get_environment("PB_HOCUT")) if OS.has_environment("PB_HOCUT") else -0.07   # eski boyun yakanın içinde biter: yukarıda kalınca yeni boynun üstünde ikinci ten tonu / basamak yapıyordu (2026-12-12)
static var HO_BACK := float(OS.get_environment("PB_HOBACK")) if OS.has_environment("PB_HOBACK") else 0.045   # kafa geriye: eski boyun kafatasının arkasına değil ortasına girsin
static var HO_DROP := float(OS.get_environment("PB_HODROP")) if OS.has_environment("PB_HODROP") else 0.025
static var _hfc := {}
func _hf_conform(c: Node3D, mi: MeshInstance3D, go: Transform3D, q: Callable) -> void:
	if mi.mesh == null or not (mi.mesh is ArrayMesh) or mi.mesh.get_surface_count() == 0 or OS.get_environment("PB_NOCONF") != "":
		return
	var o: Vector3 = q.call(Vector3.ZERO)
	var Q := Transform3D(Basis((q.call(Vector3.RIGHT) as Vector3) - o, (q.call(Vector3.UP) as Vector3) - o, (q.call(Vector3.BACK) as Vector3) - o), o)
	var t: Transform3D = mi.transform
	var n: Node = mi.get_parent()
	while n != null and n != c:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	var P := Q.affine_inverse() * go * t   # ağ uzayı -> beden uzayı
	var key := "%d|%s|%s|%s" % [mi.mesh.get_instance_id(), M, str(BT), str(P.origin.snapped(Vector3.ONE * 0.0005)) + str(P.basis.get_scale().snapped(Vector3.ONE * 0.002))]
	if _hfc.has(key):
		if _hfc[key] != null:
			mi.mesh = _hfc[key]
		return
	var Pi := P.affine_inverse()
	var src: ArrayMesh = mi.mesh
	var out := ArrayMesh.new()
	var moved := 0
	var hk := _hk()
	for si in src.get_surface_count():
		var arr: Array = MeshArr.get_arrays(src, si)
		var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in V.size():
			var p := P * V[i]
			var yr := p.y - HB
			if yr < -0.004 or yr > 0.088:
				continue
			var h := _hinv(maxf(yr, 0.002))
			var cz := float(kv(hk, h)[1])
			var rp := Vector2(p.x, p.z - cz)
			var lp := rp.length()
			if lp < 0.01:
				continue
			var ang := atan2(rp.x, rp.y)
			var a := ang
			var S := _head_pt(h, a)
			for _it in 2:
				a += wrapf(ang - atan2(S.x, S.z - cz), -PI, PI)
				S = _head_pt(h, a)
			var rs := Vector2(S.x, S.z - cz).length() + 0.003
			# kenarda yumuşak geçiş: göz hizasına / çene altına yaklaşırken itme azalır (basamak olmasın)
			var wgt := smoothstep(-0.004, 0.006, yr) * (1.0 - smoothstep(0.074, 0.088, yr))
			if lp < rs:
				var nr := lerpf(lp, rs, wgt)
				p.x = rp.x / lp * nr
				p.z = cz + rp.y / lp * nr
				V[i] = Pi * p
				moved += 1
		arr[Mesh.ARRAY_VERTEX] = V
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(si, src.surface_get_material(si))
	if moved == 0:
		_hfc[key] = null
		return
	for mk in src.get_meta_list():
		if mk != "_arr":
			out.set_meta(mk, src.get_meta(mk))
	if OS.get_environment("PBT") != "":
		print("PBCONF moved=%d" % moved)
	_hfc[key] = out
	mi.mesh = out


func _hf_refit(cm, sk: Skeleton3D, hb: int, Th: Transform3D, k: float, go: Transform3D, vis: Dictionary) -> void:
	var ey_o: float = cm.eye_center_model.y
	var top_o: float = cm.head_top()
	var sc: Vector3 = cm.skull_c
	var sr: Vector3 = cm.skull_r
	var rf := sr.z
	var rb := sr.z
	var rs := sr.x
	if cm.band_ring.size() > 1:
		var rad: PackedFloat32Array = cm.band_ring[1]
		var n := rad.size()
		var at := func(a: float) -> float: return rad[int(floor((a + PI) / TAU * n)) % n]
		rf = at.call(PI * 0.5)
		rb = at.call(-PI * 0.5)
		rs = maxf(at.call(0.0), at.call(PI - 0.001))
	var w := {hb: 1.0}
	var ti := Th.affine_inverse()
	var q := func(p: Vector3) -> Vector3: return go * (ti * (_mp(p, w) * k))
	var ey_n: Vector3 = q.call(Vector3(0, HB + 0.0925, 0.0))
	var top_n: Vector3 = q.call(Vector3(0, HB + 0.221, -0.014))
	var sy := (top_n.y - ey_n.y) / maxf(top_o - ey_o, 0.02)
	var h := _hinv(0.0925 + 0.052 * sy / (k * float(BT["head"])))
	var fn: Vector3 = q.call(_head_pt(h, 0.0))
	var bn: Vector3 = q.call(_head_pt(h, PI))
	var sn: Vector3 = q.call(_head_pt(h, PI * 0.5))
	var sz := (fn.z - bn.z) / maxf(rf + rb, 0.02)
	var sx := absf(sn.x - ey_n.x) / maxf(rs, 0.02)
	var Fm := Transform3D(Basis.from_scale(Vector3(sx, sy, sz)), Vector3(ey_n.x - sx * sc.x, ey_n.y - sy * ey_o, fn.z - sz * (sc.z + rf)))
	var F := go.affine_inverse() * Fm * go
	_hf_m = Fm.affine_inverse() * go * ti
	if vis.is_empty():
		return
	if OS.get_environment("PBT") != "":
		print("PBHF s=(%.3f,%.3f,%.3f) t=%s eski: goz %.3f tepe %.3f on %.3f arka %.3f yan %.3f | yeni: goz %s tepe %.3f on %.3f arka %.3f yan %.3f" % [sx, sy, sz, str(Fm.origin.snapped(Vector3.ONE * 0.001)), ey_o, top_o, sc.z + rf, sc.z - rb, rs, str(ey_n.snapped(Vector3.ONE * 0.001)), top_n.y, fn.z, bn.z, sn.x])
	for c in sk.get_children():
		if not c.has_meta("hf") or c.has_meta("hf_fit"):
			continue
		if c is BoneAttachment3D:
			if sk.find_bone(String(c.bone_name)) != hb or c.get_child_count() == 0:
				continue
			c.set_meta("hf_fit", true)
			var hold: Node3D = c.get_child(0)
			hold.transform = F * hold.transform
			for mi in c.find_children("*", "MeshInstance3D", true, false):
				mi.set_meta("proto", true)
				if vis.has(mi):
					mi.visible = true
					_hf_conform(c, mi, go, q)
		elif c is MeshInstance3D and c.skin != null and vis.has(c):
			var s2: Skin = c.skin.duplicate()
			var any := false
			for i in s2.get_bind_count():
				var bb := s2.get_bind_bone(i)
				if bb < 0:
					bb = sk.find_bone(String(s2.get_bind_name(i)))
				if bb == hb:
					s2.set_bind_pose(i, F * s2.get_bind_pose(i))
					any = true
			if not any:
				continue
			c.set_meta("hf_fit", true)
			c.skin = s2
			c.set_meta("proto", true)
			c.visible = true


static func _wear_set(cm, mi2: MeshInstance3D, sid: String, T: Dictionary, J0: Dictionary) -> void:
	var SE = load("res://scripts/actors/set_el.gd")
	var sk: Skeleton3D = cm.skel
	var rest0 := []
	for b in sk.get_bone_count():
		rest0.append(sk.get_bone_rest(b))
	for b in sk.get_bone_count():
		var p := sk.get_bone_parent(b)
		sk.set_bone_rest(b, (T.get(b, sk.get_bone_global_rest(b)) as Transform3D) if p < 0 or not T.has(p) or not T.has(b) else (T[p] as Transform3D).affine_inverse() * (T[b] as Transform3D))
	var old = cm.body_mesh
	var before := {}
	for ch in cm.skel.get_children():
		before[ch] = true
	cm.body_mesh = mi2
	if OS.get_environment("PB_DBGSET") != "":
		for bn in ["LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftUpperLeg", "Neck"]:
			print("SETDBG ", bn, " ", cm._bp(bn))
		var vv: PackedVector3Array = mi2.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for q in vv:
			lo = lo.min(q)
			hi = hi.max(q)
		print("SETDBG body ", lo, " ", hi, " surf ", mi2.mesh.get_surface_count(), " xf ", mi2.transform, " flip ", cm.FLIP)
	SE.tag = "|proto%d" % mi2.mesh.get_instance_id()
	# kıyafet de diske: ilk giyilişte set başına 0.3-0.6 sn takılma (beden anahtarı + kıyafet kodu özeti)
	SE.tag_disk = _pb_pick("set|%s|%s|%s" % [String(mi2.mesh.get_meta("ck", "")), sid, SE._el_dir()]) if mi2.mesh.has_meta("ck") and SE._el_dir() != "dev" else ""   # geliştirmede kıyafet kodu özeti yok: eski kayıt kalmasın
	SE.build(cm, sid, {})
	SE.tag = ""
	SE.tag_disk = ""
	for b in sk.get_bone_count():
		sk.set_bone_rest(b, rest0[b])
	cm.body_mesh = old
	var kc = null
	var n_eff := -99.0
	for ch in cm.skel.get_children():
		if not before.has(ch) and ch is MeshInstance3D:
			ch.set_meta("proto", true)
			ch.visible = true
			if ch.mesh != null and ch.mesh.has_meta("keep_c"):
				kc = ch.mesh.get_meta("keep_c")
			if ch.mesh != null and ch.mesh.has_meta("n_eff"):
				n_eff = maxf(n_eff, float(ch.mesh.get_meta("n_eff")))   # düzeltilmiş boyun dibi (set_el): gizleme sınırı yakayla aynı yükseklikte
	# eski bedendeki gibi: kıyafetin altındaki beden çizilmez (boyun dibinden ayak bileğine; kolda bilek üstüne), omuz üstü kıyafet rengiyle
	var ua: Vector3 = J0["LeftUpperArm"]
	var hy := float((J0["LeftHand"] as Vector3).y)
	var box := Vector3(maxf(float((J0["Neck"] as Vector3).y), n_eff) + 0.015, float((J0["LeftFoot"] as Vector3).y) + 0.075, hy + 0.035)
	var kp := Vector3(ua.y - 0.025, absf(ua.x) + 0.02, absf(float((J0["LeftHand"] as Vector3).x)) - 0.04)   # el sayılan şerit elin iç kenarından: -0.07 kadın kalçasının dışını el sayıp kumaşın altından çizdiriyordu
	var mt: ShaderMaterial = mi2.mesh.surface_get_material(0)
	for m2 in [mt, mt.next_pass]:
		if m2 is ShaderMaterial:
			m2.set_shader_parameter("hide_box", box)
			m2.set_shader_parameter("hide_keep", kp)
	if OS.get_environment("PB_SCDBG") != "":
		print("SCDBG0 kc=", kc, " sc=", _shoulder_cloth_col(cm, before, ua), " kp=", kp, " box=", box)
	if kc is Color:
		mi2.set_instance_shader_parameter("keep_col", Vector3(kc.r, kc.g, kc.b))
	else:   # iç renk verilmemiş kıyafet: omuz üstü (yaka ile kol arası boşluk) tenle çizilip leke gibi görünüyordu -> oradaki kumaşın rengi
		var sc = _shoulder_cloth_col(cm, before, ua)
		if sc is Color:
			mi2.set_instance_shader_parameter("keep_col", Vector3(sc.r, sc.g, sc.b))
		if OS.get_environment("PB_SCDBG") != "":
			print("SCDBG ", sc, " kp=", kp, " box=", box)
	if OS.get_environment("PB_HIDEB") != "":
		mi2.visible = false
	if OS.get_environment("PB_NOSH") != "":
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if OS.get_environment("PB_FLIPN") != "":
		for ch in cm.skel.get_children():
			if ch.has_meta("proto") and ch != mi2 and ch is MeshInstance3D:
				print("SETN ", ch.name, " ", (ch.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_NORMAL][100], " ", (ch.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX][100])


## Bağlama uzayındaki parçayı kemiğe takar: sallanma paketi varsa onunla, yoksa sabit
static func _hang(cm, sk: Skeleton3D, bone: String, bind: Transform3D, pack: Dictionary, mesh: ArrayMesh) -> MeshInstance3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	sk.add_child(ba)
	var h := Node3D.new()
	ba.add_child(h)
	h.transform = bind.affine_inverse()
	var d = Dangle.make(pack) if not pack.is_empty() else null
	if d != null:
		d.mi.set_meta("proto", true)
		h.add_child(d)
		cm._dangles.append(d)
		return d.mi
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.set_meta("proto", true)
	h.add_child(mi)
	return mi


## Çizilmiş yüzün ifadesi: o anki harekete göre (vuruş öfke, darbe acı, ölüm kapalı göz, koşu nefes) + kendiliğinden göz kırpma
class FaceCtl extends Node:
	var cm
	var mat: ShaderMaterial
	var body: GeometryInstance3D   # ifade kişiye özel (ortak önbellek malzemesi yerine örnek değişkeni)
	var eye: ShaderMaterial
	var v := {"blink": 0.0, "anger": 0.0, "worry": 0.0, "mouth": 0.0}
	var talk := 0.0   # konuşma ağzı (CharacterModel.set_mouth)
	var mood := ""      # dışarıdan: "laugh" gülme, "angry" sinir, "sad" üzüntü, "surprise" şaşırma (boş: harekete göre)
	var mood_t := 0.0   # >0 ise o kadar saniye sonra kendiliğinden biter
	var mv := Vector4.ZERO
	var next_blink := 2.5
	var blink_t := -1.0

	func _process(dt: float) -> void:
		if not is_instance_valid(cm) or body == null or not is_instance_valid(body):
			return
		if not body.is_visible_in_tree():
			return
		var key := String(cm.current)
		var tg := {"blink": 0.0, "anger": 0.0, "worry": 0.0, "mouth": 0.0}
		if key in ["hit", "hit_head", "knock"]:
			tg = {"blink": 0.8, "anger": 0.0, "worry": 1.0, "mouth": 0.7}
		elif key == "death":
			tg = {"blink": 1.0, "anger": 0.0, "worry": 0.6, "mouth": 0.3}
		elif key in ["jab", "cross", "hook", "slash_a", "slash_b", "slash_c", "fin_c", "throw", "dash", "slide"]:
			tg = {"blink": 0.15, "anger": 1.0, "worry": 0.0, "mouth": 0.6}
		elif key.begins_with("cast") or key == "block" or key == "sword_idle":
			tg = {"blink": 0.2, "anger": 0.7, "worry": 0.0, "mouth": 0.0}
		elif key == "run" or key == "jump" or key == "air":
			tg = {"blink": 0.0, "anger": 0.3, "worry": 0.0, "mouth": 0.3}
		elif key == "sit" or key == "eat":
			tg = {"blink": 0.25, "anger": 0.0, "worry": 0.0, "mouth": 0.0}
		tg["mouth"] = maxf(float(tg["mouth"]), talk)
		if mood_t > 0.0:
			mood_t -= dt
			if mood_t <= 0.0:
				mood = ""
		var mt := Vector4.ZERO
		match mood:
			"laugh":
				mt = Vector4(1, 0, 0, 0)
				tg["blink"] = maxf(float(tg["blink"]), 0.22)   # gülerken gözler hafif kısılır
				tg["mouth"] = maxf(float(tg["mouth"]), 0.35 + 0.25 * absf(sin(Time.get_ticks_msec() * 0.018)))
			"angry":
				mt = Vector4(0, 1, 0, 0)
				tg["anger"] = 1.0
				tg["mouth"] = maxf(float(tg["mouth"]), 0.3)
			"sad":
				mt = Vector4(0, 0, 1, 0)
				tg["worry"] = 1.0
				tg["blink"] = maxf(float(tg["blink"]), 0.3)
			"surprise":
				mt = Vector4(0, 0, 0, 1)
		if key in ["jab", "cross", "hook", "slash_a", "slash_b", "slash_c", "fin_c", "throw"] and mood == "":
			mt = Vector4(0, 1, 0, 0)   # vururken dişler sıkılı
		mv = mv.lerp(mt, 1.0 - exp(-dt * 12.0))
		body.set_instance_shader_parameter("mood", mv)
		next_blink -= dt
		if next_blink <= 0.0 and key != "death":
			blink_t = 0.0
			next_blink = randf_range(2.0, 5.5)
		if blink_t >= 0.0:
			blink_t += dt
			tg["blink"] = maxf(float(tg["blink"]), 1.0 - absf(blink_t - 0.07) / 0.07)
			if blink_t > 0.14:
				blink_t = -1.0
		var a := 1.0 - exp(-dt * 16.0)
		var ts: int = cm.talk_shape() if cm.has_method("talk_shape") else -1   # VRoid yüz: ağzı yüzün kendi şekli açar, çizilen ağız kapalı kalır
		for kk in v:
			v[kk] = lerpf(float(v[kk]), float(tg[kk]), 1.0 if kk == "blink" and blink_t >= 0.0 else a)
			body.set_instance_shader_parameter(kk, 0.0 if kk == "mouth" and ts >= 0 else v[kk])
		if ts >= 0:
			cm.face_mi.set_blend_shape_value(ts, clampf(float(v["mouth"]), 0.0, 1.0) * 0.8)
		if eye != null:
			eye.set_shader_parameter("blink", v["blink"])


## Sallanan kumaş parçası (etek, kuşak ucu): deri bağına girmez, kalçaya takılı sallanma zincirine bağlanır
static func _dyn(m: ArrayMesh) -> ArrayMesh:
	m.set_meta("dyn", true)
	return m


static func _frame(d: Vector3, n: Vector3) -> Basis:
	var x := d.normalized()
	var y := (n - x * n.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## Kurulumdan hemen sonra eklenen gövde parçaları (birleştirilmiş katı parçalar vb.) da gizlenir; silah gibi derisiz takılar kalır
## Kıyafetin omuz üstüne en yakın kumaş köşesinin rengi (bağlama pozunda)
static func _shoulder_cloth_col(cm, before: Dictionary, ua: Vector3):
	var tgt := Vector3(absf(ua.x) * 0.6, ua.y + 0.04, 0.0)
	var best := 9.0
	var col = null
	for ch in cm.skel.get_children():
		if before.has(ch) or not (ch is MeshInstance3D) or ch.mesh == null:
			continue
		for si in ch.mesh.get_surface_count():
			var ar: Array = ch.mesh.surface_get_arrays(si)
			var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var C = ar[Mesh.ARRAY_COLOR]
			if not (C is PackedColorArray) or C.size() != V.size():
				continue
			for i in V.size():
				var p := V[i]
				var d := Vector3(absf(p.x), p.y, p.z).distance_to(tgt)
				if d < best:
					best = d
					col = C[i]
	return col if best < 0.08 else null


static func _watch_hide(cm) -> void:
	for _i in 90:
		if not is_instance_valid(cm) or not cm.is_inside_tree():
			return
		for mi in cm.find_children("*", "MeshInstance3D", true, false):
			if not mi.has_meta("proto") and mi.visible and (String(mi.name) in ["VFace", "VHair"] if head_only else (mi.skin != null or String(mi.name) in ["RigidMerge", "VFace"])):
				mi.visible = false
		await cm.get_tree().process_frame


func _build_skinned(B: Dictionary, J: Dictionary, paths: Dictionary, k: float) -> Dictionary:
	if _part == 2:
		return _build_hair_only(B, k)
	var groups := {}
	var reg_p := PackedVector3Array()
	var reg_w := []
	var reg_arm := []
	var cells := {}
	var cur_arm := [false, -1]
	var mats := {"body": _toon_mat(false), "hand": _toon_mat(false, 0.0007), "shoe": _toon_mat(false, 0.0009, true), "face": _toon_mat(true, 0.0014),   # 2026-12-12 oyuncu: "kafaların outline çok kalın" (2.2 mm -> 1.4 mm)
		"cloth": _toon_mat(false, 0.0016, true)}
	var hcol: Color = Color(0.2, 0.15, 0.13) if M else HAIR
	(mats["face"] as ShaderMaterial).set_shader_parameter("hair_col", Vector3(hcol.r, hcol.g, hcol.b))
	var arm_ids := {}
	for bn in B:
		if String(bn).contains("LowerArm") or String(bn).contains("Hand") or String(bn).contains("Thumb") or String(bn).contains("Index") or String(bn).contains("Middle") or String(bn).contains("Ring") or String(bn).contains("Little"):
			arm_ids[int(B[bn])] = true
	var add := func(gk: String, m: ArrayMesh, wf: Callable, reg: bool) -> void:
		if (_part == 1 and gk == "hair") or (_part == 2 and gk != "hair"):
			return
		if head_only and gk != "hair" and gk != "face" and m.get_surface_count() > 0 and m.get_aabb().position.y < 1.3:   # yalnız kafa: gövde / kol / bacak / el / ayak ağa girmez (boyun 1.32'den başlar)
			return
		if not groups.has(gk):
			groups[gk] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(),
				"b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}
		var g: Dictionary = groups[gk]
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var N = arr[Mesh.ARRAY_NORMAL]
			var C = arr[Mesh.ARRAY_COLOR]
			var UVs = arr[Mesh.ARRAY_TEX_UV]
			var base: int = (g["v"] as PackedVector3Array).size()
			for vi in V.size():
				var p := V[vi]
				# giysi altındaki beden 5 mm içeri: deri ve dış çizgisi ince kumaşın (uyluk 5 mm) içinden taşıp
				# kalça / apış arasında siyah çizik gibi görünüyordu
				if gk == "body" and OUTFIT == "chunin" and N != null and p.y > 0.12 and p.y < 1.34 and not (absf(p.x) > 0.15 and p.y < 0.875):
					p -= (N as PackedVector3Array)[vi] * 0.005
				var w: Dictionary = wf.call(p)
				var ks := w.keys()
				ks.sort_custom(func(x, y): return float(w[x]) > float(w[y]))
				var tot := 0.0
				for j in mini(4, ks.size()):
					tot += float(w[ks[j]])
				for j in 4:
					if j < ks.size():
						g["b"].append(int(ks[j]))
						g["w"].append(float(w[ks[j]]) / maxf(tot, 1e-6))
					else:
						g["b"].append(0)
						g["w"].append(0.0)
				g["v"].append(_mp(p, w) * k)
				g["n"].append(N[vi] if N != null and vi < (N as PackedVector3Array).size() else Vector3.UP)
				g["c"].append(C[vi] if C != null and vi < (C as PackedColorArray).size() else Color.WHITE)
				if gk == "hair":
					g["uv"].append(UVs[vi] if UVs != null and vi < (UVs as PackedVector2Array).size() else Vector2.ZERO)
					g["uv2"].append(Vector2.ZERO)
				else:
					g["uv"].append(Vector2(p.x, p.y))
					var aw := 0.0   # kola / ele bağlılık: kıyafet altında el şeridi bununla seçilir (yerle seçince kadın kalçası el sayılıyordu)
					for bk in w:
						if arm_ids.has(int(bk)):
							aw += float(w[bk])
					g["uv2"].append(Vector2(p.z, aw / maxf(tot, 1e-6)))
				if reg and not (cur_arm[0] and float(w.get(cur_arm[1], 0.0)) > 0.3):   # avuç kıyafet bağı için sayılmaz
					reg_p.append(p)
					reg_w.append(w)
					reg_arm.append(cur_arm[0])
					var c := Vector3i((p / 0.03).floor())
					if not cells.has(c):
						cells[c] = []
					cells[c].append(reg_p.size() - 1)
			var I = arr[Mesh.ARRAY_INDEX]
			if I == null:
				for vi in V.size():
					g["i"].append(base + vi)
			else:
				for ii in (I as PackedInt32Array):
					g["i"].append(base + ii)
	var head_w := func(_p: Vector3) -> Dictionary: return {B["Head"]: 1.0}
	if _part == 2:   # yalnız saç: bedenin geometrisi hiç kurulmaz
		var _q0 := Time.get_ticks_usec()
		var hg9 := _head_grid(Vector3(0, HB + 0.1515, -0.008))
		var _q1 := Time.get_ticks_usec()
		var hm9: ArrayMesh = load("res://scripts/actors/anime_hair.gd").build(HAIRK if HAIRK != "" else ("s3" if M else "f4"), Vector3(0, HB + 0.1515, -0.008), Vector3(0.0745, HAIR_RY, 0.08), OUTFIT == "chunin", HB + BAND_H if OUTFIT == "chunin" else -INF, hg9, 0.0, Vector2(HAIR_BK, HAIR_BK2))
		var _q2 := Time.get_ticks_usec()
		var hc9 := _clear_face_hair(hm9)
		var _q3 := Time.get_ticks_usec()
		add.call("hair", hc9, head_w, false)
		var pg9 := _pack_groups(groups, mats, k)
		if OS.get_environment("PBT") != "":
			print("PBQ grid %d build %d clear %d add+pack %d" % [(_q1 - _q0) / 1000, (_q2 - _q1) / 1000, (_q3 - _q2) / 1000, (Time.get_ticks_usec() - _q3) / 1000])
		return pg9
	# gövde
	var tk := [[B["Hips"], 0.88], [B["Spine"], 1.02], [B["Chest"], 1.16], [B["UpperChest"], 1.3]]   # geçişlerin ortası eklemlerde (0.97 / 1.10 / 1.25)
	add.call("body", _torso(), func(p: Vector3) -> Dictionary:
		var w := {}
		if p.y <= tk[0][1]:
			w[tk[0][0]] = 1.0
		elif p.y >= tk[3][1]:
			w[tk[3][0]] = 1.0
		else:
			for i in 3:
				if p.y >= tk[i][1] and p.y < tk[i + 1][1]:
					var f: float = smoothstep(tk[i][1], tk[i + 1][1], p.y)
					w[tk[i][0]] = 1.0 - f
					w[tk[i + 1][0]] = f
		var sd := "Left" if p.x > 0 else "Right"
		w = _mix(w, B[sd + "UpperLeg"], smoothstep(0.9, 0.78, p.y) * smoothstep(0.01, 0.06, absf(p.x)) * lerpf(0.28, 0.7, smoothstep(-0.03, 0.02, p.z)))   # arka (kalça) leğende kalır: koşuda uyluk kalkınca kalça balon gibi geriye savruluyordu
		w = _mix(w, B[sd + "Shoulder"], smoothstep(0.07, 0.13, absf(p.x)) * smoothstep(1.2, 1.3, p.y) * 0.7)
		w = _mix(w, B[sd + "UpperArm"], smoothstep(0.12, 0.16, absf(p.x)) * smoothstep(1.18, 1.26, p.y) * 0.5)
		return w, true)
	var npath := [Vector3(0, 1.32, -0.016), Vector3(0, 1.45, -0.004)]
	add.call("body", _neck(), func(p: Vector3) -> Dictionary:
		return _chain_w(_path_t(p, npath), [[B["UpperChest"], 0.0], [B["Neck"], 0.12], [B["Head"], 0.77]], 0.1), true)
	for s in [1.0, -1.0]:
		var sd := "Left" if s > 0 else "Right"
		var lp: Array = paths[sd + "leg"]
		var kn := [[B[sd + "UpperLeg"], 0.0], [B[sd + "LowerLeg"], _path_t(J[sd + "LowerLeg"], lp)], [B[sd + "Foot"], 0.995]]
		add.call("body", _leg(s), func(p: Vector3) -> Dictionary:
			var t := _path_t(p, lp)
			return _mix(_chain_w(t, kn, 0.035), B["Hips"], (1.0 - smoothstep(0.0, 0.1, t)) * 0.5), true)
		var fl := _foot(s)
		var tz: float = (J[sd + "Toes"] as Vector3).z
		var fw := func(p: Vector3) -> Dictionary:
			var w := {B[sd + "Foot"]: 1.0}
			w = _mix(w, B[sd + "Toes"], smoothstep(tz - 0.02, tz + 0.01, p.z))
			return _mix(w, B[sd + "LowerLeg"], smoothstep(0.085, 0.13, p.y))
		for fi in fl.size():
			add.call("hand" if fi < 6 else "shoe", fl[fi], fw, true)
		var ap: Array = paths[sd + "arm"]
		var ak := [[B[sd + "Shoulder"], 0.0], [B[sd + "UpperArm"], _path_t(J[sd + "UpperArm"], ap)], [B[sd + "LowerArm"], _path_t(J[sd + "LowerArm"], ap)],
			[B[sd + "Hand"], _path_t(J[sd + "Hand"], ap)]]
		cur_arm[0] = true
		cur_arm[1] = B[sd + "Hand"]
		add.call("body", _arm(s), func(p: Vector3) -> Dictionary: return _chain_w(_path_t(p, ap), ak, 0.03), true)
		cur_arm[0] = false
		var hm: Array = paths[sd + "hand"]
		for f in 4:
			var fp: Array = hand_paths["%d_%d" % [int(s), f]]
			var fk := [[B[sd + "Hand"], 0.0], [B[sd + FINGERS[f] + "Proximal"], _path_t(J[sd + FINGERS[f] + "Proximal"], fp)],
				[B[sd + FINGERS[f] + "Intermediate"], _path_t(J[sd + FINGERS[f] + "Intermediate"], fp)], [B[sd + FINGERS[f] + "Distal"], _path_t(J[sd + FINGERS[f] + "Distal"], fp)]]
			add.call("hand", hm[f], func(p: Vector3) -> Dictionary: return _chain_w(_path_t(p, fp), fk, 0.04), false)
		var tp: Array = hand_paths["%d_t" % int(s)]
		var tkk := [[B[sd + "Hand"], 0.0], [B[sd + "ThumbMetacarpal"], 0.1], [B[sd + "ThumbProximal"], _path_t(J[sd + "ThumbProximal"], tp)],
			[B[sd + "ThumbDistal"], _path_t(J[sd + "ThumbDistal"], tp)]]
		add.call("hand", hm[4], func(p: Vector3) -> Dictionary: return _chain_w(_path_t(p, tp), tkk, 0.05), false)
	# kafa, kulak, saç
	add.call("face", _head(), head_w, false)
	for s in [1.0, -1.0]:
		add.call("body", _ear(s), head_w, false)   # kadında da kulak (topuz / kısa saçta kulaksız yan yüz)
	var hs := HAIRK if HAIRK != "" else ("s3" if M else "f4")
	var band := OUTFIT == "chunin"
	var _ht := Time.get_ticks_usec()
	var hm2: ArrayMesh = ArrayMesh.new() if _part == 1 else load("res://scripts/actors/anime_hair.gd").build(hs, Vector3(0, HB + 0.1515, -0.008), Vector3(0.0745, HAIR_RY, 0.08), band, HB + BAND_H if band else -INF, _head_grid(Vector3(0, HB + 0.1515, -0.008)), 0.0, Vector2(HAIR_BK, HAIR_BK2))
	add.call("hair", _clear_face_hair(hm2), head_w, false)
	if OS.get_environment("PBT") != "":
		print("PBH %s %.0f ms" % [hs, (Time.get_ticks_usec() - _ht) / 1000.0])
	if band:
		for hm3 in _hitai():
			add.call("body", hm3, head_w, false)
	# kıyafet: en yakın beden noktasının ağırlığını alır
	var piece_arm := [0]   # 0: karar yok (sayım), 1: parça kola, 2: parça gövdeye
	var near_w := func(p: Vector3) -> Dictionary:
		var c := Vector3i((p / 0.03).floor())
		# kol / gövde ayrı aranır: kola ancak çok yakınsa (kolluk, sargı) bağlanır; etek yanında sarkan ele / kola yapışmaz
		var best := INF
		var bi := -1
		var best_a := INF
		var bi_a := -1
		for r in [1, 2, 3]:
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					for dz in range(-r, r + 1):
						var cc := c + Vector3i(dx, dy, dz)
						if cells.has(cc):
							for vi in cells[cc]:
								var d := (reg_p[vi] - p).length_squared()
								if reg_arm[vi]:
									if d < best_a:
										best_a = d
										bi_a = vi
								elif d < best:
									best = d
									bi = vi
			if bi >= 0:
				break
		if piece_arm[0] == 0:
			return {"arm": bi_a >= 0 and best_a < best}
		if piece_arm[0] == 1 and bi_a >= 0:
			return reg_w[bi_a]
		return (reg_w[bi] as Dictionary) if bi >= 0 else ((reg_w[bi_a] as Dictionary) if bi_a >= 0 else {B["Hips"]: 1.0})
	# her kıyafet parçası bütün olarak ya kola (kolluk, sargı) ya gövdeye bağlanır: parça içinde karışık bağ uçlarda sivrilik yapar
	for om in ([] if NAKED or head_only or OUTFIT.begins_with("set:") else _chunin_outfit() if OUTFIT == "chunin" else _nin_outfit() if NIN else _mk_outfit()):
		if (om as ArrayMesh).has_meta("dyn"):
			add.call("skirt", om, head_w, false)
			continue
		var na2 := 0
		var nt := 0
		for si in (om as ArrayMesh).get_surface_count():
			for p in ((om as ArrayMesh).surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				piece_arm[0] = 0
				if bool((near_w.call(p) as Dictionary)["arm"]):
					na2 += 1
				nt += 1
		piece_arm[0] = 1 if na2 * 10 > nt * 7 else 2
		if (om as ArrayMesh).has_meta("core"):   # uzvu saran halka (uyluk bandı): ağırlık kendi uzvunun içinden aranır, iç yüz öbür bacağa bağlanıp üçgen gibi çekiliyordu
			var cc: Vector3 = (om as ArrayMesh).get_meta("core")
			add.call("cloth", om, func(p: Vector3) -> Dictionary: return near_w.call(cc + (p - cc) * 0.35), false)
			continue
		add.call("skirt" if (om as ArrayMesh).has_meta("dyn") else "cloth", om, near_w, false)
	# birleştir: saç ve etek deri bağına girmez (sallanma zinciri kendi iskeletiyle sürer)
	return _pack_groups(groups, mats, k)


## Yalnız saç (köyde her yeni saç modelinde çağrılır): saç tek kemiğe (kafa) bağlı, beden ağırlık hesabına gerek yok.
## Eskiden genel yoldan geçip kişi başı ~0.5 sn tutuyordu (kafa ızgarası 100 ms + nokta başı ağırlık sıralaması 180 ms)
static var _grid_cache := {}
func _build_hair_only(B: Dictionary, k: float) -> Dictionary:
	var hc := Vector3(0, HB + 0.1515, -0.008)
	var gk := "%s|%s|%.5f" % [M, str(BT), HB]
	if not _grid_cache.has(gk):
		_grid_cache[gk] = _head_grid(hc)
	var band := OUTFIT == "chunin"
	var hm: ArrayMesh = _clear_face_hair(load("res://scripts/actors/anime_hair.gd").build(HAIRK if HAIRK != "" else ("s3" if M else "f4"), hc, Vector3(0.0745, HAIR_RY, 0.08), band, HB + BAND_H if band else -INF, _grid_cache[gk], 0.0, Vector2(HAIR_BK, HAIR_BK2)))
	var e = _mph.get(int(B["Head"]))
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var UV := PackedVector2Array()
	var I := PackedInt32Array()
	for si in hm.get_surface_count():
		var arr := hm.surface_get_arrays(si)
		var v0: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var base := V.size()
		var n0 = arr[Mesh.ARRAY_NORMAL]
		var c0 = arr[Mesh.ARRAY_COLOR]
		var u0 = arr[Mesh.ARRAY_TEX_UV]
		for vi in v0.size():
			var p := v0[vi]
			V.append(((e[1] as Vector3) + (e[2] as Basis) * (p - (e[0] as Vector3))) * k if e != null else p * k)
		if n0 is PackedVector3Array and (n0 as PackedVector3Array).size() == v0.size():
			N.append_array(n0)
		else:
			for vi in v0.size():
				N.append(Vector3.UP)
		if c0 is PackedColorArray and (c0 as PackedColorArray).size() == v0.size():
			C.append_array(c0)
		else:
			for vi in v0.size():
				C.append(Color.WHITE)
		if u0 is PackedVector2Array and (u0 as PackedVector2Array).size() == v0.size():
			UV.append_array(u0)
		else:
			UV.resize(V.size())
		var i0 = arr[Mesh.ARRAY_INDEX]
		if i0 == null:
			for vi in v0.size():
				I.append(base + vi)
		else:
			for ii in (i0 as PackedInt32Array):
				I.append(base + ii)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_TEX_UV] = UV
	var uv2 := PackedVector2Array()
	uv2.resize(V.size())
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = I
	var out := ArrayMesh.new()
	if V.size() > 0:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var gm := ShaderMaterial.new()
		gm.shader = load("res://shaders/toon.gdshader")
		gm.set_shader_parameter("tint", Color(0.2, 0.15, 0.13) if M else HAIR)
		gm.set_shader_parameter("rim_amount", 0.45)
		out.surface_set_material(0, gm)
	return {"hair": out}


## Saç disk önbelleğinin yolu: köy önbelleğinin klasörü (geliştirmede _tmp/bake_dev, oyunda user://bake) + kod / sürüm anahtarı
static var _hkey := ""
## Disk kaydının yolu: pakette pişmiş (exe derlenirken; build.py data/pbhair) varsa o, yoksa oyuncunun diskindeki.
## Derleme pişirmesinde (EL_PREBAKE) paket okunmaz, user://pb_prebake'e yazılır.
static func _pb_pick(key: String) -> String:
	if OS.get_environment("EL_PREBAKE") != "":
		return "user://pb_prebake/%s.res" % key.md5_text()
	var pk := "res://data/pbhair/%s.res" % key.md5_text()
	if FileAccess.file_exists(pk):
		return pk
	return _hair_disk(key)


static func _hair_disk(hk: String) -> String:
	if _hkey == "":
		var bj = JSON.parse_string(FileAccess.get_file_as_string("res://data/build.json"))
		if bj is Dictionary and String(bj.get("pb", "")) != "":
			_hkey = String(bj["pb"])
		else:
			_hkey = FileAccess.get_md5("res://scripts/actors/proto_body.gd") + FileAccess.get_md5("res://scripts/actors/anime_hair.gd")
		_hkey = _hkey.md5_text().substr(0, 10)
	return load("res://scripts/world/village_bake.gd")._dir().path_join("hair/%s_%s.res" % [_hkey, hk.md5_text()])


## Yüzün önüne sarkan perçem / tutam göz hizasının üstüne toplanır (oyuncu: "uzun saçların bazıları yüzü komple kapatıyor");
## yanlarda yüzü çerçeveleyen saç ve arka saç değişmez
func _clear_face_hair(m: ArrayMesh) -> ArrayMesh:
	if m == null or m.get_surface_count() == 0:
		return m
	var top := HB + FACE_HAIR_TOP   # kaş hizası (0.118 iken kadının iri gözünde kâkül üst kapağı örtüyordu)
	var out := ArrayMesh.new()
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		var V: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		for i in V.size():
			var p := V[i]
			if p.y < top and p.y > HB - 0.05 and p.z > 0.015:
				var w := (1.0 - smoothstep(0.042, 0.062, absf(p.x))) * smoothstep(0.015, 0.035, p.z)
				if w > 0.0:
					V[i].y = lerpf(p.y, top - (top - p.y) * 0.12, w)
		arr[Mesh.ARRAY_VERTEX] = V
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(si, m.surface_get_material(si))
	return out


func _pack_groups(groups: Dictionary, mats: Dictionary, k: float) -> Dictionary:
	var am := ArrayMesh.new()
	var out := {"mesh": am, "face_mat": mats["face"]}
	if groups.has("face"):
		out["eyecard"] = _eye_card(groups["face"], k)
	for gk in groups:
		var g: Dictionary = groups[gk]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = g["v"]
		a[Mesh.ARRAY_NORMAL] = g["n"]
		a[Mesh.ARRAY_COLOR] = g["c"]
		a[Mesh.ARRAY_TEX_UV] = g["uv"]
		a[Mesh.ARRAY_TEX_UV2] = g["uv2"]
		a[Mesh.ARRAY_INDEX] = g["i"]
		var dst := am
		if gk == "hair" or gk == "skirt":
			dst = ArrayMesh.new()
			out[gk] = dst
		else:
			a[Mesh.ARRAY_BONES] = g["b"]
			a[Mesh.ARRAY_WEIGHTS] = g["w"]
		dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mat: Material
		if gk == "hair":
			var gm := ShaderMaterial.new()
			gm.shader = load("res://shaders/toon.gdshader")
			gm.set_shader_parameter("tint", Color(0.2, 0.15, 0.13) if M else HAIR)
			gm.set_shader_parameter("rim_amount", 0.45)
			mat = gm
		else:
			mat = mats["cloth"] if gk == "skirt" else mats[gk]
		dst.surface_set_material(dst.get_surface_count() - 1, mat)
	# uzaklık kademeleri (2026-12-12): beden ağı ~98 bin üçgen (kafa tek başına 70 bin: burun / dudak için ince ağ). Yakında aynı ağ,
	# uzakta motor kendiliğinden seyrek dizini çizer (ekranda 1 pikselin altındaki fark); kalabalıkta kare başına üçgen ~3 kat azalır
	if am.get_surface_count() > 0 and OS.get_environment("PB_NOLOD") == "":
		var im := ImporterMesh.new()
		for si in am.get_surface_count():
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(si), [], {}, am.surface_get_material(si))
		im.generate_lods(60.0, 25.0, [])
		var lm := im.get_mesh()
		if lm != null and lm.get_surface_count() == am.get_surface_count():
			out["mesh"] = lm
	return out
