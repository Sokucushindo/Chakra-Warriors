class_name BijuJubiFX
extends RefCounted
## On Kuyruk (Jūbi) ve Raijū tekniklerinin KENDİ görselleri: Tenpenchii doğal afetleri (yıldırım, hortum, deprem),
## dev Bijūdama'nın düştüğü yer. Ortak şimşek / hortum / çatlak / moloz yok.
## Kaynak (anime, Tenpenchii): gök kararır, yere zikzak beyaz-mavi yıldırımlar iner (inmeden önce zeminde mavi kıvılcım titrer),
## gri hortumlar dönerek gezer, yer yarılıp kayalar kalkar.

## Yıldırım: kırık çizgi şerit, ortası beyaz, kenarı açık mavi
const _BOLT := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float a = 1.0;
void fragment() {
	float d = abs(UV.x * 2.0 - 1.0);
	ALBEDO = mix(vec3(0.6, 0.78, 1.0), vec3(1.0), 1.0 - smoothstep(0.0, 0.35, d));
	ALPHA = (1.0 - smoothstep(0.5, 1.0, d)) * a;
}
"""

## Hortum hunisi: dönen gri-beyaz şeritler, tepe geniş, dip dar
const _FUNNEL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float a = 0.8;
void fragment() {
	float s = 0.5 + 0.5 * sin(UV.x * 6.28318 * 5.0 + UV.y * 14.0 - TIME * 14.0);
	float band = smoothstep(0.35, 0.75, s);
	ALBEDO = mix(vec3(0.6, 0.63, 0.7), vec3(0.93, 0.95, 1.0), band);
	ALPHA = (0.35 + band * 0.55) * a * smoothstep(0.0, 0.15, UV.y) * (1.0 - smoothstep(0.9, 1.0, UV.y));
}
"""

## Deprem yarığı: geniş, koyu, dallanan kırık
const _QUAKE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float t = 0.0;
uniform float seed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float n = 9.0;
	float sec = floor((a + 3.14159) / 6.28318 * n);
	float off = fract(sin(sec * 2.71 + seed) * 371.9);
	float ca = (sec + 0.5 + (off - 0.5) * 0.7) / n * 6.28318 - 3.14159;
	float d = abs(sin(a - ca - 0.15 * sin(r * 7.0 + off * 4.0))) * r;
	float line = (1.0 - smoothstep(0.02, 0.09 * (1.2 - r), d)) * (1.0 - smoothstep(mix(0.55, 1.0, off) * 0.85, mix(0.55, 1.0, off), r));
	ALBEDO = vec3(0.08, 0.06, 0.05);
	ALPHA = max(line, (1.0 - smoothstep(0.12, 0.26, r)) * 0.9) * (1.0 - smoothstep(0.8, 1.0, t));
}
"""

static var _c := {}


static func _rock() -> Mesh:
	if not _c.has("rock"):
		var m := PrismMesh.new()
		m.size = Vector3(1.0, 1.2, 0.8)
		m.left_to_right = 0.3
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.4, 0.35, 0.3)
		mt.roughness = 1.0
		m.material = mt
		_c["rock"] = m
	return _c["rock"]


static func _spark() -> Mesh:
	if not _c.has("spark"):
		var m := BoxMesh.new()
		m.size = Vector3(0.08, 0.6, 0.08)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color(0.75, 0.88, 1.0)
		m.material = mt
		_c["spark"] = m
	return _c["spark"]


## Yere iniş öncesi: zeminde titreyen mavi kıvılcımlar
static func pre_strike(at: Vector3, s: float) -> void:
	BeastFX._parts(at, _spark(), 10, 0.45, 0.5, 2.0, Vector3.UP, 180.0, Vector3.ZERO, 0.5 * s, 1.0 * s, 1.6 * s, true)


## Yıldırım: gökten zikzak şerit (kameraya dönük her parça), kısa ışık + taş sıçraması
static func bolt(from: Vector3, to: Vector3, w: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var pts := []
	for i in n + 1:
		var u := float(i) / n
		var p := from.lerp(to, u)
		if i > 0 and i < n:
			p += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (from - to).length() * 0.05
		pts.append(p)
	var cam := BeastFX._tree().root.get_viewport().get_camera_3d()
	var vdir := (cam.global_position - to).normalized() if cam else Vector3.BACK
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var sd := (b - a).cross(vdir).normalized() * w
		for v in [[a - sd, 0.0], [a + sd, 1.0], [b + sd, 1.0], [a - sd, 0.0], [b + sd, 1.0], [b - sd, 0.0]]:
			st.set_uv(Vector2(v[1], 0))
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = BeastFX._shader("jubi_bolt", _BOLT)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not BeastFX._add(mi, Vector3.ZERO):
		return
	mi.global_position = Vector3.ZERO
	var tw := mi.create_tween()
	tw.tween_method(func(x: float): m.set_shader_parameter("a", x), 1.0, 0.0, 0.3)
	tw.tween_callback(mi.queue_free)
	BeastFX._light(to + Vector3.UP * 3.0, Color(0.7, 0.85, 1.0), 10.0, 25.0, 0.3)
	BeastFX._parts(to, _rock(), 5, 1.0, 6.0, 12.0, Vector3.UP, 40.0, Vector3(0, -26, 0), 0.25, 0.5, 0.6, false, [[0.0, 1.0], [0.85, 1.0], [1.0, 0.0]])


## Hortum (life sn boyunca kendi yerinde döner; çağıran konumu taşır)
static func tornado(tp: Vector3, r: float, h: float, life: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 0.25
	cm.height = 1.0
	cm.radial_segments = 20
	cm.rings = 6
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	var m := ShaderMaterial.new()
	m.shader = BeastFX._shader("jubi_funnel", _FUNNEL)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not BeastFX._add(mi, tp + Vector3.UP * h * 0.5):
		return
	mi.scale = Vector3(r, h, r)
	var tw := mi.create_tween()
	tw.tween_method(func(x: float): m.set_shader_parameter("a", x), 0.8, 0.0, life)
	tw.tween_callback(mi.queue_free)


## Deprem yarığı + kalkan kayalar
static func quake(qp: Vector3, s: float) -> void:
	GroundFX.add(qp, "cracked", 3.0 * s, 4.0)
	BeastFX._card("jubi_quake", _QUAKE, BeastFX._ground(qp), 6.0 * s, Vector3.UP, 4.0, {}, false)
	BeastFX._parts(qp, _rock(), 10, 1.2, 6.0, 14.0, Vector3.UP, 35.0, Vector3(0, -26, 0), 0.35 * s, 0.7 * s, 2.0 * s, false, [[0.0, 1.0], [0.85, 1.0], [1.0, 0.0]])


## Dev Bijūdama'nın düştüğü yer: geniş yarık + büyük kaya savruluşu
static func crater(g: Vector3, R: float) -> void:
	GroundFX.add(g, "cracked", R * 0.5, 5.0)
	BeastFX._card("jubi_quake", _QUAKE, BeastFX._ground(g), R * 1.8, Vector3.UP, 8.0, {}, false)
	BeastFX._parts(g + Vector3.UP, _rock(), 26, 1.6, 12.0, 22.0, Vector3.UP, 45.0, Vector3(0, -24, 0), 0.6, 1.4, R * 0.4, false, [[0.0, 1.0], [0.85, 1.0], [1.0, 0.0]])


## Raijū şimşek pençesi: kısa mavi kıvılcım çubukları
static func shock(pt: Vector3, s: float) -> void:
	BeastFX._parts(pt, _spark(), 14, 0.35, 4.0 * s, 9.0 * s, Vector3.UP, 180.0, Vector3.ZERO, 0.6 * s, 1.2 * s, 0.4 * s, true)
	BeastFX._light(pt, Color(0.6, 0.8, 1.0), 6.0, 8.0 * s, 0.25)


# ------------------------------------------------------------------ Shinju no Ne + Jūbi Gōwan (2026-12-08)
## Shinju kökü (kanon: Shinju'nun kökleri müttefik ordusunu sarıp chakrasını emer): soluk gri-kahve kabuk, boyuna lif çizgileri,
## yerden fışkırıp hedefe doğru yay çizerek büyür (grow 0..1 = kökün ne kadarı görünür), sonra kuruyup çöker
const _ROOT := """
shader_type spatial;
render_mode cull_disabled;
uniform float grow = 0.0;
uniform float wither = 0.0;
void fragment() {
	if (UV.y > grow) discard;
	float fib = 0.5 + 0.5 * sin(UV.x * 6.28318 * 7.0 + sin(UV.y * 40.0) * 0.6);
	vec3 bark = mix(vec3(0.26, 0.2, 0.15), vec3(0.38, 0.31, 0.24), smoothstep(0.2, 0.9, fib)) * (0.85 + 0.3 * fract(sin(floor(UV.y * 60.0) * 12.9898) * 43758.5));
	bark = mix(bark, vec3(0.2, 0.17, 0.15), wither);
	ALBEDO = bark;
	ROUGHNESS = 0.95;
}
"""


static func _tube(pts: Array, r0: float, r1: float, ring := 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var rows := []
	for i in n:
		var t := float(i) / float(n - 1)
		var a: Vector3 = pts[maxi(0, i - 1)]
		var b: Vector3 = pts[mini(n - 1, i + 1)]
		var tg := (b - a).normalized()
		var nn := tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT).normalized()
		var bb := tg.cross(nn).normalized()
		var r := (lerpf(r0, r1, t) + 0.01) * (1.0 + 0.22 * sin(t * 37.0 + r0 * 11.0) * sin(t * 13.0))   # boğumlu
		var row := []
		for k in ring + 1:
			var an := TAU * float(k) / ring
			var d: Vector3 = nn * cos(an) + bb * sin(an)
			row.append([pts[i] + d * r, d, Vector2(float(k) / ring, t)])
		rows.append(row)
	for i in n - 1:
		for k in ring:
			var q = [rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[idx][1])
				st.set_uv(q[idx][2])
				st.add_vertex(q[idx][0])
	return st.commit()


## from (yer) -> to (hedefin beli) arası kök: yerden kalkar, yay çizer, sonunda hedefin çevresine iki tur sarılır.
## grow_t sn'de büyür, hold sn durur, sonra kurur. Döner: kök düğümü
static func root(from: Vector3, to: Vector3, r: float, grow_t: float, hold: float) -> MeshInstance3D:
	var pts := []
	var mid := from.lerp(to, 0.5) + Vector3.UP * (from.distance_to(to) * 0.18 + 1.0)
	var side := (to - from).cross(Vector3.UP).normalized()
	for i in 17:
		var u := float(i) / 16.0
		var p := from.lerp(mid, u).lerp(mid.lerp(to, u), u)
		p += side * sin(u * PI * 2.0) * 0.6
		pts.append(p)
	for i in 1 + 30:   # sarılma: hedef çevresinde aşağıdan yukarı iki tur
		var u := float(i) / 30.0
		var an := u * TAU * 2.0
		pts.append(to + Vector3(cos(an) * 0.55, -0.6 + u * 1.3, sin(an) * 0.55))
	var mi := MeshInstance3D.new()
	mi.mesh = _tube(pts, r, r * 0.3, 10)
	var m := ShaderMaterial.new()
	m.shader = BeastFX._shader("jubi_root", _ROOT)
	mi.material_override = m
	if not BeastFX._add(mi, Vector3.ZERO):
		return null
	mi.global_position = Vector3.ZERO
	var tw := mi.create_tween()
	tw.tween_method(func(x: float): m.set_shader_parameter("grow", x), 0.0, 1.0, grow_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_method(func(x: float): m.set_shader_parameter("wither", x), 0.0, 1.0, 0.4)
	tw.tween_method(func(x: float): m.set_shader_parameter("grow", x), 1.0, 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
	# kökün çıktığı yerde toprak kalkar
	BeastFX._parts(from, _rock(), 4, 0.8, 3.0, 6.0, Vector3.UP, 50.0, Vector3(0, -22, 0), 0.15, 0.3, 0.4, false, [[0.0, 1.0], [0.85, 1.0], [1.0, 0.0]])
	return mi


## On Kuyruk kolu (kanon: dev, soluk gri-mor, kalın ön kol, üç kalın pençe): gökten iner, yumruk yere çakılır
static func arm(at: Vector3, s: float, fall_t: float, hold: float) -> void:
	var L := 11.0 * s
	var pts := []
	for i in 9:
		var u := float(i) / 8.0
		pts.append(Vector3(sin(u * 1.3) * 0.6 * s, L * (1.0 - u), cos(u * 2.0) * 0.4 * s))
	var root_n := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.6, 0.68)
	mat.roughness = 0.9
	var fore := MeshInstance3D.new()
	fore.mesh = _tube(pts, 1.6 * s, 1.0 * s, 12)
	fore.material_override = mat
	root_n.add_child(fore)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.18, 0.16, 0.2)
	for k in 3:   # pençeler: yumruğun altından yere doğru kıvrılan kalın tırnaklar
		var an := (k - 1) * 0.55
		var c0 := Vector3(sin(an) * 0.9 * s, 0.3 * s, cos(an) * 0.9 * s)
		var cp := [c0, c0 + Vector3(sin(an), -0.4, cos(an)) * 0.9 * s, c0 + Vector3(sin(an) * 1.2, -1.4, cos(an) * 1.2) * s]
		var cl := MeshInstance3D.new()
		cl.mesh = _tube(cp, 0.45 * s, 0.05 * s, 8)
		cl.material_override = dark
		root_n.add_child(cl)
	# koyu damar çizgileri (On Kuyruk derisinin sırtlarındaki kabarık damarlar)
	for k in 4:
		var an2 := TAU * k / 4.0 + 0.4
		var vp := []
		for i in 7:
			var u := float(i) / 6.0
			vp.append(Vector3(cos(an2 + u * 0.8) * 1.45 * s, L * 0.9 * (1.0 - u) + 0.6 * s, sin(an2 + u * 0.8) * 1.45 * s))
		var vn := MeshInstance3D.new()
		vn.mesh = _tube(vp, 0.16 * s, 0.1 * s, 6)
		vn.material_override = dark
		root_n.add_child(vn)
	if not BeastFX._add(root_n, at + Vector3.UP * L * 1.6):
		return
	root_n.rotation = Vector3(randf_range(-0.45, -0.3), randf() * TAU, 0.0)   # eğik iner (gökten çapraz yumruk)
	var tw := root_n.create_tween()
	tw.tween_property(root_n, "global_position", at, fall_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_interval(hold)
	tw.tween_property(root_n, "global_position", at + Vector3.DOWN * L * 0.9, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(root_n.queue_free)
