extends RefCounted
## Kendi kurduğumuz anime gövdesi (deneme): kesit kesit beden, el, kafa, çizilmiş yüz, kıyafet; oyunun iskeletine derilenir.
## Kaynak: _tmp/kadin/k.gd (çekim deneme betiği) — orada değişen biçim buraya aynen taşınır.

const NA := 40
const SKIN := Color(0.98, 0.84, 0.74)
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
static func limb(pts: Array, prof: Callable, fwd: Vector3, colf: Callable, na := NA, twist := Callable()) -> ArrayMesh:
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
	return grid(rings, cols)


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
			[0.85, 0.128, -0.004, 0.064, 0.074, 2.4],
			[0.90, 0.127, -0.004, 0.066, 0.074, 2.4],
			[0.97, 0.108, 0.0, 0.064, 0.066, 2.25],
			[1.04, 0.102, 0.004, 0.064, 0.064, 2.2],
			[1.10, 0.108, 0.005, 0.068, 0.067, 2.25],
			[1.17, 0.12, 0.003, 0.074, 0.073, 2.35],
			[1.24, 0.13, 0.0, 0.077, 0.077, 2.5],
			[1.285, 0.142, -0.006, 0.072, 0.074, 2.45],
			[1.312, 0.14, -0.01, 0.06, 0.064, 2.45],
			[1.332, 0.134, -0.012, 0.053, 0.058, 2.6],
			[1.347, 0.104, -0.014, 0.047, 0.053, 2.5],
			[1.36, 0.05, -0.015, 0.04, 0.046, 2.0]]
	return [
		[0.765, 0.035, 0.0, 0.03, 0.03, 2.0],
		[0.80, 0.115, 0.0, 0.06, 0.075, 2.3],
		[0.85, 0.142, -0.005, 0.068, 0.092, 2.5],
		[0.90, 0.138, -0.005, 0.07, 0.09, 2.5],
		[0.97, 0.115, 0.0, 0.068, 0.075, 2.3],
		[1.04, 0.094, 0.005, 0.064, 0.066, 2.2],
		[1.10, 0.1, 0.005, 0.068, 0.07, 2.25],
		[1.17, 0.113, 0.0, 0.075, 0.076, 2.4],
		[1.24, 0.122, -0.005, 0.08, 0.08, 2.55],
		[1.29, 0.134, -0.01, 0.075, 0.075, 2.4],
		[1.315, 0.13, -0.012, 0.062, 0.066, 2.4],
		[1.333, 0.127, -0.013, 0.054, 0.058, 2.6],
		[1.347, 0.098, -0.014, 0.048, 0.053, 2.5],
		[1.355, 0.045, -0.015, 0.04, 0.045, 2.0]]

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
	return (0.014 if M else 0.028) * exp(-ty * ty) * l * smoothstep(0.0, -0.05, p.z)


func _body_col(p: Vector3) -> Color:
	if NIN:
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


func _neck() -> ArrayMesh:
	var pts := curve([Vector3(0, 1.32, -0.016), Vector3(0, 1.39, -0.008), Vector3(0, 1.45, -0.004)], 14)
	var nk := 0.88 if M else 1.0
	return limb(pts, func(t): return [lerpf(0.046, 0.037, t) * nk, lerpf(0.044, 0.036, t) * nk, lerpf(0.05, 0.042, t) * nk, 2.0], Vector3(0, 0, 1), func(_t, p): return SKIN * Color(0.82, 0.7, 0.72) if (p.y > 1.375 and p.z > -0.01) else SKIN)


# ------------------------------------------------------------------ bacak + ayak
func _leg(s: float) -> ArrayMesh:
	var pts := curve([Vector3((0.066 if M else 0.072) * s, 0.9, 0.0), Vector3(0.082 * s, 0.75, 0.005), Vector3(0.074 * s, 0.6, 0.01), Vector3(0.068 * s, 0.45, 0.012), Vector3(0.064 * s, 0.28, -0.003), Vector3(0.062 * s, 0.075, -0.008)], 60)
	var keys := [[0.0, 0.062, 0.066, 0.07, 2.2], [0.17, 0.07, 0.07, 0.074, 2.2], [0.35, 0.064, 0.064, 0.066, 2.2], [0.5, 0.05, 0.052, 0.05, 2.1],
		[0.55, 0.045, 0.05, 0.045, 2.2], [0.6, 0.045, 0.045, 0.048, 2.1], [0.7, 0.047, 0.04, 0.06, 2.0], [0.82, 0.037, 0.035, 0.044, 2.0], [0.93, 0.028, 0.029, 0.03, 2.0], [1.0, 0.026, 0.028, 0.028, 2.0]]
	var lg := 1.02 if M else 1.0
	return limb(pts, func(t):
		var kk: Array = kv(keys, t)
		var g: float = lerpf(lg, 1.0, 0.3) if t < 0.35 else lg   # erkek: baldır / diz kalın, uyluk az
		if M:
			g *= lerpf(0.86, 1.0, smoothstep(0.0, 0.12, t))   # bacak kökü kalçanın içinde kalır (yanda basamak yapmaz)
		return [float(kk[0]) * g, float(kk[1]) * g, float(kk[2]) * g, kk[3]], Vector3(0, 0, 1), func(_t, p): return SHOE if p.y < 0.115 else ((_net(p, atan2(p.x - 0.072 * s, p.z) * 0.5) if p.y > 0.585 else SKIN) if MK else ((PANT if p.y > 0.3 else BAND) if NIN else (SHORTS if p.y > (0.13 if M else 0.79) else SKIN))))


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
		cuff.append(Vector3(0.062 * s, 0.05 + 0.014 * i, -0.008 + 0.002 * i))
	out.append(limb(cuff, func(t): return [0.03 - 0.004 * t, 0.031 - 0.004 * t, 0.034 - 0.006 * t, 2.0], Vector3(0, 0, 1), func(t, _p): return SHOE.lightened(0.25) if t > 0.85 else SHOE, 32))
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
		var th := lerpf(0.019 * lerpf(1.0, AT, 0.75), 0.0066 * HT * HS, smoothstep(0.0, 0.6, u)) * lerpf(1.0, cap, 0.6)
		var wd := lerpf(0.017 * lerpf(1.0, AT, 0.75), 0.028 * HT * HS, smoothstep(0.05, 0.6, u)) * lerpf(1.0, cap, 0.25)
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
	var curl := [0.5, 0.68, 0.82, 0.98]
	var rad := [0.0058 * HS, 0.006 * HS, 0.0057 * HS, 0.005 * HS]
	for f in 4:
		var off := side * lerpf(0.0215, -0.0205, f / 3.0) * HT * HS
		var spread := lerpf(0.035, -0.075, f / 3.0)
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
		tp.append(wr + (down * (0.026 + 0.054 * t) + side * (0.019 + 0.012 * t - 0.006 * bend) + palm_n * (0.004 + 0.008 * t + 0.012 * bend)) * HS)
	var rt := func(t: float) -> float:
		var cap := sqrt(maxf(1.0 - pow(maxf(t - 0.84, 0.0) / 0.16, 2.0), 0.0))
		return lerpf(0.0086, 0.0056, smoothstep(0.0, 0.5, t)) * HT * HS * (1.0 + 0.06 * exp(-pow((t - 0.62) / 0.06, 2.0))) * (0.15 + 0.85 * cap)
	hand_paths["%d_t" % int(s)] = tp
	meshes.append(limb(tp, func(t): return [rt.call(t), float(rt.call(t)) * 0.86, float(rt.call(t)) * 0.86, 2.1], Vector3(s, 0, 0), func(_t, _p): return SKIN, 14))
	return meshes


# ------------------------------------------------------------------ kafa: çeneden tepeye kesitler; yüz gölgelendiricide çizilir
func _hk() -> Array:
	# h (çeneden), yarı en, merkez z, ön, arka, üs
	if M:
		# erkek: çene geniş ve köşeli (üs büyük), çene ucu düz
		return [[0.0, 0.01, 0.05, 0.008, 0.011, 2.0],
			[0.006, 0.02, 0.046, 0.015, 0.023, 2.05],
			[0.018, 0.033, 0.038, 0.027, 0.037, 2.15],
			[0.036, 0.047, 0.026, 0.043, 0.055, 2.25],
			[0.06, 0.062, 0.013, 0.06, 0.071, 2.3],
			[0.09, 0.069, 0.005, 0.07, 0.083, 2.3],
			[0.11, 0.077, 0.0, 0.072, 0.089, 2.35],
			[0.135, 0.079, -0.003, 0.071, 0.093, 2.3],
			[0.16, 0.077, -0.006, 0.066, 0.093, 2.2],
			[0.185, 0.068, -0.01, 0.054, 0.083, 2.1],
			[0.205, 0.049, -0.012, 0.036, 0.063, 2.0],
			[0.217, 0.022, -0.014, 0.016, 0.03, 2.0],
			[0.221, 0.004, -0.014, 0.003, 0.006, 2.0]]
	return [[0.0, 0.009, 0.05, 0.007, 0.01, 2.0],
		[0.006, 0.019, 0.046, 0.014, 0.022, 2.0],
		[0.018, 0.031, 0.038, 0.026, 0.036, 2.05],
		[0.036, 0.045, 0.026, 0.042, 0.054, 2.15],
		[0.06, 0.061, 0.013, 0.06, 0.07, 2.3],
		[0.09, 0.068, 0.005, 0.07, 0.082, 2.3],
		[0.11, 0.076, 0.0, 0.072, 0.088, 2.35],
		[0.135, 0.078, -0.003, 0.071, 0.092, 2.3],
		[0.16, 0.076, -0.006, 0.066, 0.092, 2.2],
		[0.185, 0.067, -0.01, 0.054, 0.082, 2.1],
		[0.205, 0.048, -0.012, 0.036, 0.062, 2.0],
		[0.217, 0.022, -0.014, 0.016, 0.03, 2.0],
		[0.221, 0.004, -0.014, 0.003, 0.006, 2.0]]


func _head_pt(h: float, a: float, lift := 0.0) -> Vector3:
	var v := kv(_hk(), h)
	var q := sup(a, float(v[0]) + lift, float(v[2]) + lift, float(v[3]) + lift, v[4])
	var p := Vector3(q.x, HB + h, q.y + float(v[1]))
	if lift == 0.0:
		# burun: ufak sivri çıkıntı
		var nx := p.x / 0.006
		var ny := (h - 0.072) / 0.016
		if p.z > 0.0:
			p.z += 0.0075 * exp(-nx * nx - ny * ny) * smoothstep(-1.2, 0.6, -ny)
			# köprü: gözler arasından uca inen ince sırt
			var bx2 := p.x / 0.0055
			p.z += 0.0032 * exp(-bx2 * bx2) * smoothstep(0.098, 0.08, h) * smoothstep(0.064, 0.072, h)
	return p


func _head() -> ArrayMesh:
	var rings := []
	var cols := []
	var nr := 60
	for r in nr:
		var h := lerpf(0.0, 0.221, float(r) / (nr - 1))
		var ring := []
		var cr := []
		for i in NA * 2:
			var a := TAU * i / (NA * 2)
			ring.append(_head_pt(h, a))
			cr.append(SKIN)
		rings.append(ring)
		cols.append(cr)
	return grid(rings, cols)


func _ear(s: float) -> ArrayMesh:
	var c := Vector3(0.074 * s, HB + 0.1, -0.012)
	var pts := []
	for i in 10:
		var t := float(i) / 9.0
		pts.append(c + Vector3(0.004 * s * sin(t * PI), lerpf(0.018, -0.016, t), -0.004 * sin(t * PI)))
	return limb(pts, func(t): return [0.004, lerpf(0.009, 0.007, t) * (0.4 + 0.6 * sin(t * PI)), lerpf(0.009, 0.007, t) * (0.4 + 0.6 * sin(t * PI)), 2.0], Vector3(s, 0, 0), func(_t, _p): return SKIN, 16)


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
		[0.55, 0.045, 0.05, 0.045, 2.2], [0.6, 0.045, 0.045, 0.048, 2.1], [0.7, 0.047, 0.04, 0.06, 2.0], [0.82, 0.037, 0.035, 0.044, 2.0], [0.93, 0.028, 0.029, 0.03, 2.0], [1.0, 0.026, 0.028, 0.028, 2.0]]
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
	# --- bol pantolon paçaları: kalçadan dizin altına, alt ucu sargıya toplanır
	for s in [1.0, -1.0]:
		var lp: Array = _leg_path(s)
		var seg2 := lp.slice(0, 44)
		out.append(limb(seg2, func(t):
			var k: Array = _leg_rad(lerpf(0.0, 43.0 / 59.0, t))
			var o := 0.012 + 0.01 * sin(t * PI) - 0.006 * smoothstep(0.85, 1.0, t)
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
	var rr: float = float(_leg_rad(14.0 / 59.0)[0]) + 0.012 + 0.01 * sin(14.0 / 43.0 * PI)
	var hb := hc + hd * (rr + 0.014)
	out.append(limb([hb + Vector3(0, 0.045, 0), hb + Vector3(0, -0.055, 0)], func(_t): return [0.015, 0.032, 0.032, 4.0], hd, func(t, _p): return PANT.darkened(0.55) if t < 0.85 else PANT.darkened(0.35), 20))
	for yy in [0.02, -0.03]:
		var bi: int = 14 + (int(-yy / 0.0145))
		var bc: Vector3 = lp2[clampi(bi, 0, 59)]
		var kb: Array = _leg_rad(float(bi) / 59.0)
		var ob := 0.012 + 0.01 * sin(float(bi) / 43.0 * PI) + 0.004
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
uniform float blink = 0.0;
uniform float anger = 0.0;
uniform float worry = 0.0;
uniform float mouth = 0.0;
uniform vec3 hair_col = vec3(0.16, 0.12, 0.13);
uniform float FACE_T = 0.0;
uniform float MALE = 0.0;
varying vec3 lp;
void vertex() { lp = vec3(UV.x, UV.y, UV2.x); }   // bağlama pozundaki yer (deri yüzü ve ağ deseni kemikle birlikte gider)
float sdl(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
void fragment() {
	vec3 base = COLOR.rgb * (FRONT_FACING ? 1.0 : 0.72);
	if (COLOR.a < 0.5) {
		float u = (lp.x + lp.z) * 140.0;
		float v = lp.y * 140.0;
		float g = min(abs(fract(u + v) - 0.5), abs(fract(u - v) - 0.5));
		base = mix(vec3(0.07, 0.06, 0.09), base, smoothstep(0.06, 0.11, g));
	}
	vec3 col = base;
"""
	if face:
		code += """
	{
		// kafa derisi saç çizgisinin üstünde saç renginde (kısa saçın tutamları arasından ten görünmesin): ensede kulak hizası, önde alın
		float hy0 = lp.y - HB;
		float hl = mix(0.165, 0.052, smoothstep(0.02, -0.06, lp.z));
		col = mix(col, hair_col, smoothstep(hl, hl + 0.006, hy0));
	}
	if (lp.z > 0.02) {
		float hy = lp.y - HB;
		float ax = abs(lp.x);
		float px = fwidth(lp.x) * 1.2;
		// referans ortak tasarımı (Ino / Kurenai / Hinata / Temari): badem göz, düz kalın üst kapak irisi keser,
		// ince yüksek kaş, burun = köprü gölgesi + uç, ağız kısa çizgi + alt dudak; allık çok hafif
		float bl = length(vec2((ax - 0.044) / 0.012, (hy - 0.072) / 0.005));
		col = mix(col, col * vec3(1.0, 0.86, 0.85), 0.25 * (1.0 - MALE) * (1.0 - smoothstep(0.4, 1.0, bl)));
		float ew = mix(0.0175, 0.0168, MALE);
		float X = (ax - 0.0325) / ew;
		float V = (hy - 0.1) / ew;
		float pxe = px / ew;
		float tilt = 0.1 * X;
		// üst kapak: içte alçak, ortadan dışa düzleşen kavis; alt kapak sığ
		float topc = tilt + mix(0.58, 0.44, MALE) * pow(max(1.0 - X * X, 0.0), 0.42) * (0.82 + 0.18 * X) + 0.02;
		float botc = tilt - 0.36 * pow(max(1.0 - X * X, 0.0), 0.9);
		topc = mix(topc, botc + 0.06, clamp(blink, 0.0, 1.0));   // göz kırpma / acı: üst kapak iner, kapanınca kirpik çizgisi kalır
		float inside = step(abs(X), 1.0) * smoothstep(botc - pxe, botc + pxe, V) * (1.0 - smoothstep(topc - pxe, topc + pxe, V));
		vec3 ecol = vec3(0.97, 0.97, 0.99);
		vec2 ic = vec2(0.0, 0.03);
		vec2 iq = vec2((X - ic.x) / 0.45, (V - ic.y) / 0.52);
		float ir = length(iq);
		vec3 iris = mix(vec3(0.14, 0.32, 0.27), vec3(0.38, 0.66, 0.48), smoothstep(0.5, -0.8, iq.y));
		iris = mix(iris, vec3(0.05, 0.1, 0.09), smoothstep(0.84, 1.0, ir));
		float pr = length(vec2(iq.x / 0.36, iq.y / 0.42));
		iris = mix(iris, vec3(0.03, 0.05, 0.04), 1.0 - smoothstep(0.9, 1.0, pr));
		ecol = mix(ecol, iris, 1.0 - smoothstep(1.0 - pxe * 2.5, 1.0, ir));
		// kapak gölgesi: irisin üstü koyu
		ecol = mix(ecol, ecol * 0.62, smoothstep(0.24, 0.0, topc - V));
		float h1 = length(vec2((X - ic.x - 0.16) / 1.0, (V - ic.y - 0.16) / 1.2));
		ecol = mix(ecol, vec3(1.0), 1.0 - smoothstep(0.08, 0.1, h1));
		col = mix(col, ecol, inside);
		// üst kapak çizgisi: kalın, dışta daha kalın ve dışa uzayan kuyruk
		float tl = (0.1 + 0.12 * smoothstep(-0.5, 1.0, X)) * mix(1.0, 0.7, MALE);
		float up = smoothstep(topc - 0.03 - pxe, topc - 0.03 + pxe, V) * (1.0 - smoothstep(topc + tl - pxe, topc + tl + pxe, V)) * step(-1.02, X) * step(X, 1.0);
		float tailc = tilt + 0.02 + 0.08 * (X - 1.0);
		float tail = step(1.0, X) * (1.0 - smoothstep(1.0, 1.22, X)) * smoothstep(tailc - 0.02 - pxe, tailc - 0.02 + pxe, V) * (1.0 - smoothstep(tailc + 0.16 * (1.22 - X) / 0.22 - pxe, tailc + 0.16 * (1.22 - X) / 0.22 + pxe, V));
		col = mix(col, vec3(0.1, 0.06, 0.07), max(up, tail * (1.0 - MALE)));
		// alt çizgi: yalnız dış üçte bir, ince
		float lo = (1.0 - smoothstep(0.025, 0.025 + pxe * 1.5, abs(V - botc + 0.01))) * smoothstep(0.25, 0.6, X) * step(X, 1.0);
		col = mix(col, vec3(0.32, 0.18, 0.18), lo * 0.8);
		// kapak kıvrımı: üstte ince çizgi
		float cr2 = (1.0 - smoothstep(0.014, 0.014 + pxe * 1.5, abs(V - topc - 0.36))) * smoothstep(-0.3, 0.1, X) * (1.0 - smoothstep(0.7, 0.98, X));
		col = mix(col, vec3(0.55, 0.38, 0.38), cr2 * 0.55);
		// kaş: ince, yüksek, iç uçtan dışa hafif kavis, dışta incelir
		float bx = (ax - 0.036) / 0.024;
		float byc = mix(0.1355 + 0.0035 * (1.0 - bx * bx) + 0.0012 * bx, 0.1285 + 0.002 * (1.0 - bx * bx) + 0.0028 * bx, MALE);
		byc += (worry - anger) * 0.0055 * (1.0 - bx) * 0.5;   // öfke: iç uç iner, acı / kaygı: iç uç kalkar
		float bt = mix(0.0012 * (1.0 - smoothstep(0.1, 1.0, bx)) + 0.00045, 0.0014 * (1.0 - smoothstep(0.3, 1.0, bx)) + 0.0006, MALE);
		float brow = step(-0.95, bx) * step(bx, 1.0) * (1.0 - smoothstep(bt - px, bt + px, abs(hy - byc)));
		col = mix(col, vec3(0.24, 0.16, 0.16), brow);
		// burun: ışık almayan yanda köprü çizgisi (gözler arasından inen), ucun altında küçük üçgen gölge
		float bridge = sdl(vec2(lp.x, hy), vec2(-0.0042, 0.083), vec2(-0.0032, 0.07));
		float bw = 0.0005 * smoothstep(0.083, 0.074, hy) + 0.00015;
		col = mix(col, col * vec3(0.86, 0.74, 0.72), 1.0 - smoothstep(bw - px, bw + px, bridge));
		float tipy = (hy - 0.0655) / 0.0032;
		float tipx = lp.x / (0.0045 * (1.0 - clamp(tipy, -1.0, 1.0) * 0.5));
		float tip = step(abs(tipx), 1.0) * step(-1.0, tipy) * step(tipy, 0.0);
		col = mix(col, col * vec3(0.84, 0.7, 0.68), tip * 0.9);
		// ağız: kısa düz çizgi, köşeler hafif yukarı; altında kısa alt dudak gölgesi
		float mx = lp.x / mix(0.0088, 0.0098, MALE);
		float my = 0.0435 + 0.0016 * mx * mx;
		float mt = 0.0006 * (1.0 - 0.6 * mx * mx) + 0.00022;
		float mo = step(abs(mx), 1.0) * (1.0 - smoothstep(mt - px, mt + px, abs(hy - my)));
		col = mix(col, vec3(0.42, 0.2, 0.2), mo);
		// açık ağız (bağırış, acı, nefes): çizginin altında koyu ağız içi, dipte dil
		float mh = mouth * 0.0078;
		float mq = length(vec2(mx / 0.78, (hy - (my - mh * 0.5)) / max(mh * 0.5, 0.00001)));
		float mopen = (1.0 - smoothstep(0.85, 1.0, mq)) * step(0.03, mouth) * step(abs(mx), 1.0);
		col = mix(col, mix(vec3(0.3, 0.08, 0.1), vec3(0.62, 0.3, 0.32), smoothstep(-0.2, -0.8, (hy - (my - mh * 0.5)) / max(mh * 0.5, 0.00001))), mopen);
		float lipl = sdl(vec2(lp.x, hy), vec2(-0.0032, 0.0372), vec2(0.0032, 0.0372));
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
	t = mix(t, 1.0, FACE_T < 0.0 ? 0.55 : 0.0);
	float lit = t * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 shade = mix(vec3(0.29, 0.31, 0.43) * g_shade, vec3(1.0), lit);
		DIFFUSE_LIGHT += LIGHT_COLOR * shade / PI;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * (0.35 + 0.65 * t) * ATTENUATION / PI;
	}
}
"""
	code = code.replace("CULLM", "cull_disabled" if two else "cull_back")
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
void vertex() { VERTEX += NORMAL * w; }
void fragment() { ALBEDO = pow(vec3(0.16, 0.1, 0.1), vec3(2.2)); }
"""
	var om := ShaderMaterial.new()
	om.shader = ol
	om.set_shader_parameter("w", outline)
	m.next_pass = om
	return m


# ------------------------------------------------------------------ çekim: tam boy 4 açı + yüz 2 açı

# ================================================================== oyun iskeletine bağlama (deneme gövdesi)
## Test sürümünde F10: kapalı -> kadın -> erkek. Gövde, oyunun karakter iskeletine (aynı animasyonlar, pozlar, IK) derilenir:
## kemik boyları bu bedenin eklemlerine göre ayarlanır, bağlama pozu her kemiği bu bedenin uzvu boyunca hizalar.
static var mode := int(OS.get_environment("PROTO")) if OS.has_environment("PROTO") else 0
static var _cache := {}
var hand_paths := {}

const CHAIN := {"Hips": "Spine", "Spine": "Chest", "Chest": "UpperChest", "UpperChest": "Neck", "Neck": "Head",
	"Shoulder": "UpperArm", "UpperArm": "LowerArm", "LowerArm": "Hand", "Hand": "MiddleProximal",
	"IndexProximal": "IndexIntermediate", "IndexIntermediate": "IndexDistal", "MiddleProximal": "MiddleIntermediate", "MiddleIntermediate": "MiddleDistal",
	"RingProximal": "RingIntermediate", "RingIntermediate": "RingDistal", "LittleProximal": "LittleIntermediate", "LittleIntermediate": "LittleDistal",
	"ThumbMetacarpal": "ThumbProximal", "ThumbProximal": "ThumbDistal", "UpperLeg": "LowerLeg", "LowerLeg": "Foot", "Foot": "Toes"}
const FINGERS := ["Index", "Middle", "Ring", "Little"]


static func hook(cm) -> void:
	if mode == 0 or cm == null or cm.skel == null:
		return
	var pb = load("res://scripts/actors/proto_body.gd").new()
	pb.set_sex(mode == 2)
	pb.apply(cm)


func set_sex(male: bool) -> void:
	M = male
	MK = not male
	NIN = male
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
	var sk: Skeleton3D = cm.skel
	var nb := sk.get_bone_count()
	var B := {}
	for b in nb:
		B[sk.get_bone_name(b)] = b
	var hips: int = B["Hips"]
	var vr_h := sk.get_bone_global_rest(hips).origin.y
	var k := vr_h / 0.9
	var vr_n := sk.get_bone_global_rest(B["Neck"]).origin.y
	# ---- eklemler (bu bedenin uzayında)
	var J := {"Hips": Vector3(0, 0.9, 0.0), "Neck": Vector3(0, 1.335, -0.014), "Head": Vector3(0, 1.42, -0.008)}
	for nm in ["Spine", "Chest", "UpperChest"]:
		var f := (sk.get_bone_global_rest(B[nm]).origin.y - vr_h) / (vr_n - vr_h)
		J[nm] = Vector3(0, lerpf(0.9, 1.335, f), -0.006)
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
	# kemik boyları bu bedene: animasyonlar yalnız dönüş taşır (kalça yeri hariç), boylar kalıcı
	for b in nb:
		var p := sk.get_bone_parent(b)
		if p < 0:
			continue
		var L: Transform3D = (T[p] as Transform3D).affine_inverse() * (T[b] as Transform3D)
		sk.set_bone_rest(b, Transform3D(sk.get_bone_rest(b).basis, L.origin))
		sk.set_bone_pose_position(b, L.origin)
	var ck := "%s|%d" % [M, nb]
	if not _cache.has(ck):
		_cache[ck] = _build_skinned(B, J, paths, k)
	var skin := Skin.new()
	skin.set_bind_count(nb)
	for b in nb:
		skin.set_bind_bone(b, b)
		skin.set_bind_pose(b, (T[b] as Transform3D).affine_inverse())
	for mi in cm.find_children("*", "MeshInstance3D", true, false):
		mi.visible = false
	var mi2 := MeshInstance3D.new()
	mi2.name = "ProtoBody"
	mi2.set_meta("proto", true)
	var pk: Dictionary = _cache[ck]
	mi2.mesh = pk["mesh"]
	sk.add_child(mi2)
	mi2.skin = skin
	mi2.skeleton = NodePath("..")
	# saç kafaya, etek kalçaya takılı sallanma zinciri (oyunun ikincil hareket sistemi: yerçekimi, savrulma, gövdeye çarpma)
	if pk.has("hair"):
		var hc := Vector3(0, HB + 0.1515, -0.008) * k
		if not pk.has("hair_pack"):
			pk["hair_pack"] = Dangle.sectors(pk["hair"], Transform3D.IDENTITY, hc, hc.y + 0.02 * k, {"fade": 0.09})
		_hang(cm, sk, "Head", T[B["Head"]], pk["hair_pack"], pk["hair"])
	if pk.has("skirt"):
		if not pk.has("skirt_pack"):
			var sv: PackedVector3Array = (pk["skirt"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var top := -INF
			for q in sv:
				top = maxf(top, q.y)
			var sc: Dictionary = Dangle.sector_chains([sv], Vector3(0, 0.8 * k, 0), top - 0.025 * k, {"sectors": 14, "points": 5, "min_len": 0.06, "fade": 0.03,
				"def": {"stiff": 0.5, "stiff_tip": 0.32, "damp": 0.78, "grav": 0.35, "drag": 1.2, "air": 0.1, "follow": 0.72, "col_r": 0.012, "col_from": 2}})
			pk["skirt_pack"] = {} if sc.is_empty() else Dangle.build(pk["skirt"], sc["defs"], func(i, _v, si): return (sc["assign"] as Callable).call(i, si))
		_hang(cm, sk, "Hips", T[hips], pk["skirt_pack"], pk["skirt"])
	var fc := FaceCtl.new()
	fc.cm = cm
	fc.mat = pk["face_mat"]
	cm.add_child(fc)
	_watch_hide(cm)


## Bağlama uzayındaki parçayı kemiğe takar: sallanma paketi varsa onunla, yoksa sabit
static func _hang(cm, sk: Skeleton3D, bone: String, bind: Transform3D, pack: Dictionary, mesh: ArrayMesh) -> void:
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
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.set_meta("proto", true)
		h.add_child(mi)


## Çizilmiş yüzün ifadesi: o anki harekete göre (vuruş öfke, darbe acı, ölüm kapalı göz, koşu nefes) + kendiliğinden göz kırpma
class FaceCtl extends Node:
	var cm
	var mat: ShaderMaterial
	var v := {"blink": 0.0, "anger": 0.0, "worry": 0.0, "mouth": 0.0}
	var next_blink := 2.5
	var blink_t := -1.0

	func _process(dt: float) -> void:
		if not is_instance_valid(cm) or mat == null:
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
		for kk in v:
			v[kk] = lerpf(float(v[kk]), float(tg[kk]), 1.0 if kk == "blink" and blink_t >= 0.0 else a)
			mat.set_shader_parameter(kk, v[kk])


## Sallanan kumaş parçası (etek, kuşak ucu): deri bağına girmez, kalçaya takılı sallanma zincirine bağlanır
static func _dyn(m: ArrayMesh) -> ArrayMesh:
	m.set_meta("dyn", true)
	return m


static func _frame(d: Vector3, n: Vector3) -> Basis:
	var x := d.normalized()
	var y := (n - x * n.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## Kurulumdan hemen sonra eklenen gövde parçaları (birleştirilmiş katı parçalar vb.) da gizlenir; silah gibi derisiz takılar kalır
static func _watch_hide(cm) -> void:
	for _i in 90:
		if not is_instance_valid(cm) or not cm.is_inside_tree():
			return
		for mi in cm.find_children("*", "MeshInstance3D", true, false):
			if not mi.has_meta("proto") and mi.visible and (mi.skin != null or String(mi.name) in ["RigidMerge", "VFace"]):
				mi.visible = false
		await cm.get_tree().process_frame


func _build_skinned(B: Dictionary, J: Dictionary, paths: Dictionary, k: float) -> Dictionary:
	var groups := {}
	var reg_p := PackedVector3Array()
	var reg_w := []
	var reg_arm := []
	var cells := {}
	var cur_arm := [false, -1]
	var mats := {"body": _toon_mat(false), "hand": _toon_mat(false, 0.0007), "shoe": _toon_mat(false, 0.0009, true), "face": _toon_mat(true),
		"cloth": _toon_mat(false, 0.0016, true)}
	var hcol: Color = Color(0.2, 0.15, 0.13) if M else HAIR
	(mats["face"] as ShaderMaterial).set_shader_parameter("hair_col", Vector3(hcol.r, hcol.g, hcol.b))
	var add := func(gk: String, m: ArrayMesh, wf: Callable, reg: bool) -> void:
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
				g["v"].append(p * k)
				g["n"].append(N[vi] if N != null and vi < (N as PackedVector3Array).size() else Vector3.UP)
				g["c"].append(C[vi] if C != null and vi < (C as PackedColorArray).size() else Color.WHITE)
				if gk == "hair":
					g["uv"].append(UVs[vi] if UVs != null and vi < (UVs as PackedVector2Array).size() else Vector2.ZERO)
					g["uv2"].append(Vector2.ZERO)
				else:
					g["uv"].append(Vector2(p.x, p.y))
					g["uv2"].append(Vector2(p.z, 0))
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
	# gövde
	var tk := [[B["Hips"], 0.88], [B["Spine"], 1.0], [B["Chest"], 1.12], [B["UpperChest"], 1.24]]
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
		w = _mix(w, B[sd + "UpperLeg"], smoothstep(0.9, 0.78, p.y) * smoothstep(0.01, 0.06, absf(p.x)) * 0.7)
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
		add.call("body", _ear(s), head_w, false)
	var hs := "s3" if M else "f4"
	var hm2: ArrayMesh = load("res://scripts/actors/anime_hair.gd").build(hs, Vector3(0, HB + 0.1515, -0.008), Vector3(0.0745, 0.0995, 0.08), false, -INF, _head_grid(Vector3(0, HB + 0.1515, -0.008)))
	add.call("hair", hm2, head_w, false)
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
	for om in (_nin_outfit() if NIN else _mk_outfit()):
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
		add.call("skirt" if (om as ArrayMesh).has_meta("dyn") else "cloth", om, near_w, false)
	# birleştir: saç ve etek deri bağına girmez (sallanma zinciri kendi iskeletiyle sürer)
	var am := ArrayMesh.new()
	var out := {"mesh": am, "face_mat": mats["face"]}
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
	return out
