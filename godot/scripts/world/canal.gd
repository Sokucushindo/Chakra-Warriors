class_name Canal
extends RefCounted
## Köy içinden geçen taş kanal / dere (Konoha'da Naka Nehri): akan su şeridi, iki yanda taş set + kenar taşı,
## caddelerin kesiştiği yerlerde korkuluklu taş köprü, kıyıda söğüt / fener / basamak.
## Arazi kazılamadığı için set kenarları zeminden yükselir, su yüzeyi zeminin biraz üstündedir (kanal gibi okunur).
## Yol kesişimi dışında set boyunca çarpışma vardır; evler / ağaçlar kanalın üstüne konmaz (add_solid).

const STONE := Color(0.62, 0.6, 0.56)
const STONE_D := Color(0.45, 0.44, 0.41)
const CAP := Color(0.74, 0.72, 0.67)
const WOOD := Color(0.5, 0.33, 0.2)
const RAIL := Color(0.72, 0.2, 0.16)

static var _mat: ShaderMaterial


## pts: yerel (x, n) noktalar; width: su genişliği; road_fn(x, n) -> bool: o nokta cadde üstünde mi
static func build(b: Builder, pts: Array, width: float, road_fn: Callable, rng: RandomNumberGenerator) -> void:
	# düzgün aralıklı örnekler
	var smp: Array = []
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var n = maxi(1, int(a.distance_to(c) / 3.0))
		for k in n:
			smp.append(a.lerp(c, float(k) / n))
	smp.append(pts[pts.size() - 1])
	var gy = func(p: Vector2) -> float:
		var wp = b.w(Vector3(p.x, 0, p.y))
		return Game.terrain_height(wp.x, wp.z) - b.origin.y
	var half = width * 0.5
	var on_road: Array = []
	for p in smp:
		on_road.append(bool(road_fn.call(p.x, p.y)))
	# yola paralel uzun koşu köprü değildir (kanal boyunca yürüyen yol): yalnız kesişim (<= 8 örnek, ~24 m)
	var ri = 0
	while ri < on_road.size():
		if not on_road[ri]:
			ri += 1
			continue
		var rj = ri
		while rj + 1 < on_road.size() and on_road[rj + 1]:
			rj += 1
		if rj - ri + 1 > 8:
			for k in range(ri, rj + 1):
				on_road[k] = false
		ri = rj + 1
	# köprü bölgeleri: yola değen örneklerin iki yanına 2 örnek pay
	var bridge: Array = on_road.duplicate()
	for i in smp.size():
		if on_road[i]:
			for d in range(-2, 3):
				if i + d >= 0 and i + d < smp.size():
					bridge[i + d] = true
	# su şeridi (tek mesh)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stf = SurfaceTool.new()
	stf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var segs: Array = []   # su üstü yürüme kaydı: [merkez, boyut, yaw, y]
	# eklemlerde ortak (gönyeli) kenar: her örneğin yanal yönü iki komşu parçanın ortalaması, genişlik açıya göre büyür
	# (2026-12-02 kullanıcı: "su yolunda boşluklar var": her parça kendi dik yönünü kullanınca kıvrımda su şeridi kama kama açılıyordu)
	var mit: Array = []
	for i in smp.size():
		var da: Vector2 = ((smp[i] as Vector2) - (smp[maxi(0, i - 1)] as Vector2)).normalized() if i > 0 else ((smp[1] as Vector2) - (smp[0] as Vector2)).normalized()
		var db: Vector2 = ((smp[mini(smp.size() - 1, i + 1)] as Vector2) - (smp[i] as Vector2)).normalized() if i < smp.size() - 1 else da
		var avg: Vector2 = (da + db).normalized()
		if avg.length() < 0.5:
			avg = db
		var mn := Vector2(-avg.y, avg.x)
		var cs: float = maxf(0.5, Vector2(-db.y, db.x).dot(mn))
		mit.append(mn / cs)
	for i in smp.size() - 1:
		var p0: Vector2 = smp[i]
		var p1: Vector2 = smp[i + 1]
		var dir = (p1 - p0).normalized()
		var nr = Vector2(-dir.y, dir.x)
		var y0 = gy.call(p0) + 0.35
		var y1 = gy.call(p1) + 0.35
		var L = p0.distance_to(p1)
		var n0: Vector2 = mit[i]
		var n1: Vector2 = mit[i + 1]
		var q = [[p0 - n0 * half, y0, 0.0, along], [p0 + n0 * half, y0, 1.0, along], [p1 + n1 * half, y1, 1.0, along + L],
			[p0 - n0 * half, y0, 0.0, along], [p1 + n1 * half, y1, 1.0, along + L], [p1 - n1 * half, y1, 0.0, along + L]]
		for v in q:
			st.set_uv(Vector2(v[2], v[3] / width))
			st.set_normal(Vector3.UP)
			var pp: Vector2 = v[0]
			st.add_vertex(b.w(Vector3(pp.x, v[1], pp.y)))   # kök düğüm dünya merkezinde
		along += L
		var w0 = b.w(Vector3(p0.x, y0, p0.y))
		var w1 = b.w(Vector3(p1.x, y1, p1.y))
		segs.append([Vector2(w0.x + w1.x, w0.z + w1.z) * 0.5, Vector2(width, L + 0.4), atan2(w1.x - w0.x, w1.z - w0.z), (w0.y + w1.y) * 0.5])
		# kanal tabanı (koyu taş, suyun altında)
		var m = (p0 + p1) * 0.5
		var yaw = rad_to_deg(atan2(dir.x, dir.y))
		# taban: su şeridiyle aynı gönyeli tek parça şerit (parça kutuların kenar çizgileri saydam suyun içinden görünüyordu)
		var fh: float = half + 0.1
		for v2 in [[p0 - n0 * fh, y0], [p0 + n0 * fh, y0], [p1 + n1 * fh, y1], [p0 - n0 * fh, y0], [p1 + n1 * fh, y1], [p1 - n1 * fh, y1]]:
			stf.set_normal(Vector3.UP)
			var pf: Vector2 = v2[0]
			stf.add_vertex(b.w(Vector3(pf.x, float(v2[1]) - 0.2, pf.y)))
		b._grass_clear(b.w(Vector3(m.x, (y0 + y1) * 0.5 - 0.3, m.y)), Vector3(width + 0.2, 0.2, L + 0.6), yaw)   # kanal yatağında çimen bitmesin (eski taban kutuları bunu yapıyordu)
		# setler: köprü olmayan yerlerde iki yanda taş duvar + kenar taşı; köprüde taş tabliye + korkuluk
		if not bridge[i]:
			for sd in [-1.0, 1.0]:
				var e = m + nr * (half + 0.45) * sd
				var gyy = gy.call(e)
				b.box(Vector3(e.x, gyy + 0.45, e.y), Vector3(0.9, 0.9 + 0.6, L + 0.12), STONE if i % 3 else STONE.darkened(0.05), yaw, true)
				b.box(Vector3(e.x, gyy + 1.25, e.y), Vector3(1.1, 0.14, L + 0.14), CAP, yaw, false)
			b.add_solid(b.w(Vector3(m.x, 0, m.y)), half + 0.9, L * 0.5 + 0.2, deg_to_rad(-yaw))
			# eklem taşı (2026-12-02 kullanıcı: "su yolunda boşluklar var"): kanal kıvrılınca iki düz duvar parçasının arasında dış
			# kenarda kama biçimli boşluk açılıyordu; önceki parçayla birleştiği noktaya, iki parçanın ortalama yönünde, kıvrım açısı
			# kadar uzun bir duvar bloğu + kenar taşı (iki parçanın yükseklik farkını da örter)
			if i > 0 and not bridge[i - 1]:
				var pd: Vector2 = (p0 - (smp[i - 1] as Vector2)).normalized()
				var turn: float = absf(pd.angle_to(dir))
				var jd: Vector2 = (pd + dir).normalized()
				var jn := Vector2(-jd.y, jd.x)
				var jyaw: float = rad_to_deg(atan2(jd.x, jd.y))
				var jl: float = 1.0 + (half + 0.9) * tan(minf(turn, 1.2) * 0.5) * 2.0
				for sd in [-1.0, 1.0]:
					var je: Vector2 = p0 + jn * (half + 0.45) * sd
					var jy: float = maxf(gy.call(je), maxf(gy.call(je - pd * 1.5), gy.call(je + dir * 1.5)))
					var dy: float = jy - float(gy.call(je))
					b.box(Vector3(je.x, jy + 0.45 - dy * 0.5, je.y), Vector3(0.9, 1.5 + dy, jl), STONE, jyaw, true)   # üstü komşu setle aynı (jy+1.2), altı toprağa iner
					b.box(Vector3(je.x, jy + 1.25, je.y), Vector3(1.1, 0.14, jl + 0.02), CAP, jyaw, false)
		else:
			b.box(Vector3(m.x, (y0 + y1) * 0.5 + 0.15, m.y), Vector3(width + 2.4, 0.35, L + 0.1), CAP.darkened(0.08), yaw, true)
			# köprü bölgesinde kıyı seti duvarı YOK (2026-11-25, kullanıcı: "yol kapalı köprüye çıkış yok": set duvarları tabliyenin
			# girişini kesiyordu); kıyıdan tabliyeye rampa _rails yanında kurulur
	# köprü korkulukları: her köprü bölgesinin (yol kesişimi) iki ucunda kırmızı lake korkuluk
	var i0 = -1
	for i in smp.size():
		var inb = i < smp.size() - 1 and on_road[i]
		if inb and i0 < 0:
			i0 = i
		elif not inb and i0 >= 0:
			_rails(b, smp, i0, i, half, gy)
			_ramps(b, smp, i0, i, half, gy)
			i0 = -1
	var fm := StandardMaterial3D.new()
	fm.albedo_color = STONE_D.darkened(0.25)
	fm.roughness = 1.0
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fi = MeshInstance3D.new()
	fi.mesh = stf.commit()
	fi.material_override = fm
	fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fi.visibility_range_end = 0.0   # 2026-12-07: tek parça uzun şerit; AABB merkezi uzak sayılıp su / taban kayboluyordu (YARRAK.png)
	b.root.add_child(fi)
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _water()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 0.0
	b.root.add_child(mi)
	for sg in segs:
		Game.add_water(mi, sg[0], sg[1], sg[2], sg[3])
	# kıyı süsleri: söğüt, fener, suya inen basamak (köprülerden uzak)
	for i in range(6, smp.size() - 6, 9):
		if bridge[i] or bridge[maxi(0, i - 4)] or bridge[mini(smp.size() - 1, i + 4)]:
			continue
		var p: Vector2 = smp[i]
		var dir2 = ((smp[i + 1] as Vector2) - p).normalized()
		var nr2 = Vector2(-dir2.y, dir2.x)
		var sd = 1.0 if (i / 9) % 2 == 0 else -1.0
		var bank = p + nr2 * (half + 3.2) * sd
		var wb = b.w(Vector3(bank.x, 0, bank.y))
		if not b.area_free(Vector2(wb.x, wb.z), 2.0):
			continue
		match (i / 9) % 4:
			0, 2:
				b.tree(bank.x, bank.y, rng.randf_range(0.9, 1.2), rng, gy.call(bank))
			1:
				b.lantern(bank.x, bank.y, 3.2 + gy.call(bank))
			3:
				var yaw2 = rad_to_deg(atan2(dir2.x, dir2.y))
				for k in 3:
					var sp = p + nr2 * (half + 0.4 - k * 0.5) * sd
					b.box(Vector3(sp.x, gy.call(sp) + 1.1 - k * 0.35, sp.y), Vector3(0.6, 0.18, 2.2), CAP.darkened(0.05 * k), yaw2, false)


static func _rails(b: Builder, smp: Array, i0: int, i1: int, half: float, gy: Callable) -> void:
	var a: Vector2 = smp[maxi(0, i0 - 2)]
	var c: Vector2 = smp[mini(smp.size() - 1, i1 + 1)]
	var dir = (c - a).normalized()
	var nr = Vector2(-dir.y, dir.x)
	var yaw = rad_to_deg(atan2(nr.x, nr.y))
	# korkuluk kanala dik, köprü bölgesinin iki ucunda: kıyıdan kıyıya direkler + üst / alt kiriş, tabliye yüksekliğinde
	# (2026-11-25, kullanıcı: "köprüde taşmış kırmızı çizgiler" — ikinci kiriş yanlış eksende kanal boyunca suya uzanıyordu)
	var ryaw = rad_to_deg(atan2(nr.x, nr.y))   # kutunun z ekseni nr boyunca
	for end in [a, c]:
		var e: Vector2 = end
		var p0 = e - nr * (half + 0.6)
		var p1 = e + nr * (half + 0.6)
		var m = (p0 + p1) * 0.5
		var dy = gy.call(m) + 0.67   # tabliye üstü
		for k in 4:
			var pp = p0.lerp(p1, k / 3.0)
			b.box(Vector3(pp.x, dy + 0.5, pp.y), Vector3(0.22, 1.0, 0.22), RAIL.darkened(0.15), ryaw, true)
			b.box(Vector3(pp.x, dy + 1.06, pp.y), Vector3(0.3, 0.1, 0.3), RAIL.darkened(0.3), ryaw, false)   # direk başlığı
		b.box(Vector3(m.x, dy + 0.95, m.y), Vector3(0.16, 0.12, half * 2.0 + 1.4), RAIL, ryaw, false)
		b.box(Vector3(m.x, dy + 0.45, m.y), Vector3(0.1, 0.08, half * 2.0 + 1.2), RAIL.darkened(0.08), ryaw, false)

## Köprü rampaları: kanal suyu zeminden yüksekte, tabliye üstü ~0.67 m -> iki kıyıda tabliyeden zemine inen taş rampa
## (eğim ~15°, köprü bölgesi boyunca geniş), oyuncu ve köylüler basamaksız çıkar
static func _ramps(b: Builder, smp: Array, i0: int, i1: int, half: float, gy: Callable) -> void:
	var a: Vector2 = smp[maxi(0, i0 - 2)]
	var c: Vector2 = smp[mini(smp.size() - 1, i1 + 1)]
	var dir = (c - a).normalized()
	var nr = Vector2(-dir.y, dir.x)
	var m = (a + c) * 0.5
	var span = a.distance_to(c) + 0.5
	var yaw = rad_to_deg(atan2(dir.x, dir.y))
	for sd in [-1.0, 1.0]:
		var edge = m + nr * sd * (half + 1.2)           # tabliyenin kıyı kenarı
		var top = gy.call(m) + 0.67
		var g_out = gy.call(edge + nr * sd * 3.0)
		var rise = maxf(0.05, top - g_out)
		var run = clampf(rise / 0.27, 1.2, 4.0)          # ~15°
		var ln = sqrt(run * run + rise * rise)
		var ang = rad_to_deg(atan2(rise, run))
		var cpos = edge + nr * sd * run * 0.5
		var cy = (top + g_out) * 0.5 - 0.12
		b.box(Vector3(cpos.x, cy, cpos.y), Vector3(ln, 0.3, span), CAP.darkened(0.08), yaw, true, Vector3(0, 0, ang * sd))



static func _water() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		var sh = Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// kanal suyu: akış yönünde kayan dalga çizgileri, kenarlarda açık köpük, hafif saydam
#include "res://shaders/water_ripples.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y); }
void fragment() {
	vec2 uv = UV;
	// dalga çizgileri dünya ölçüsünde (metre): eskiden parça UV'sinde hesaplanıyordu; uzun parçada gürültü hücreleri metrelerce
	// büyüyüp suda köşeli soluk lekeler yapıyor, parça ekinde desen kırılıp çizgi çıkıyordu
	vec2 q = wpos.xz;
	vec2 q1 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q * 0.55 + vec2(TIME * 0.11, -TIME * 0.07);
	vec2 q2 = mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * q * 1.3 + vec2(-TIME * 0.09, TIME * 0.13);
	float n = vn(q1) * 0.6 + vn(q2) * 0.4;
	// ince anime dalga çizgisi: gürültünün eş yükselti eğrisi (dolu leke değil), kenarı ekran çözünürlüğüne göre yumuşak
	float w = fwidth(n) * 1.5 + 0.012;
	float streak = (1.0 - smoothstep(0.0, w, abs(n - 0.62))) * smoothstep(0.25, 0.6, vn(q * 0.21 + 7.3));
	float edge = smoothstep(0.12, 0.0, uv.x) + smoothstep(0.88, 1.0, uv.x);
	vec3 deep = vec3(0.05, 0.2, 0.27);
	vec3 shallow = vec3(0.13, 0.36, 0.42);
	vec3 c = mix(deep, shallow, n * 0.6 + edge * 0.4);
	c = mix(c, vec3(0.8, 0.92, 0.98), streak * 0.22 + edge * 0.18);
	vec4 rf = ripple_field(wpos.xz);   // jutsu / adım dalgaları (WaterWaves)
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(-rf.y, 0.0, -rf.z, 0.0)).xyz);
	c = mix(c, vec3(0.92, 0.98, 1.0), rf.w * 0.8);
	ALBEDO = c;
	ROUGHNESS = 0.42;   // 0.08: gök yansıması (düşük çözünürlüklü bulutlar) suda köşeli gri lekeler olarak görünüyordu
	METALLIC = 0.0;
	SPECULAR = 0.35;
	ALPHA = 0.88;
}
"""
		_mat.shader = sh
	return _mat
