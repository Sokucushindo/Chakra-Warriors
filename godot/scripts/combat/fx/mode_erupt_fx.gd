class_name ModeEruptFX
extends RefCounted
## Mod / pelerin kademesi açılış patlaması — SIFIRDAN (2026-12-08; önceki dil kartlı sürüm reddedildi: "2d ateş").
## Kaynak: Naruto Shippuden, Dört Kuyruk / Orochimaru (Tenchi köprüsü), _tmp/vs/kubbe_*, cukur_*:
##   0:11.8  yer çevresinde patlar, koyu benekli kaya topakları halka hâlinde yukarı fırlar
##   0:12-14 yerde beden boyunda iki tonlu, keskin kenarlı bej toz öbekleri dışa yuvarlanır (~2 sn), kuyruklar üstünden çıkar
##   0:26.75 tozun içinden koyu kızıl, lifli dokulu (ışınsal kıl çizgileri), ince parlak kenarlı yoğun chakra kubbesi fırlar
##   altta krater: çöken, yarılan zemin
## Hepsi bu dosyanın kendi örgüsü ve gölgelendiricisi; ortak efekt yok, alev / duman kartı yok, 2B kart yok.

const DUST_SH := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 base_col = vec3(0.66, 0.56, 0.42);
uniform vec3 shade_col = vec3(0.47, 0.38, 0.28);
uniform float cut = 0.0;      // 0 = tam, 1 = tamamen dağılmış (kenarlardan içe)
uniform float seed = 0.0;
varying vec3 wn;
varying vec3 lp;
float h(vec3 p){ return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719)) + seed) * 43758.5453); }
float n3(vec3 p){ vec3 i = floor(p); vec3 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(mix(h(i), h(i+vec3(1,0,0)), f.x), mix(h(i+vec3(0,1,0)), h(i+vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i+vec3(0,0,1)), h(i+vec3(1,0,1)), f.x), mix(h(i+vec3(0,1,1)), h(i+vec3(1,1,1)), f.x), f.y), f.z); }
void vertex(){ wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); lp = VERTEX; }
void fragment(){
	// iki ton: yukarı-yana bakan yüz açık, alt-arka gölge (anime toz bulutu boyası)
	float l = dot(wn, normalize(vec3(0.35, 0.85, 0.4)));
	vec3 c = l > 0.05 ? base_col : shade_col;
	// dağılma: gürültü eşiği yükseldikçe öbek delik delik erir (kenar keskin kalır)
	float d = n3(lp * 3.1) * 0.7 + n3(lp * 7.3) * 0.3;
	if (d < cut) discard;
	ALBEDO = c;
}
"""

const OUTLINE_SH := """
shader_type spatial;
render_mode unshaded, cull_front;
uniform vec3 line_col = vec3(0.25, 0.18, 0.12);
uniform float grow = 0.06;
uniform float cut = 0.0;
uniform float seed = 0.0;
varying vec3 lp;
float h(vec3 p){ return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719)) + seed) * 43758.5453); }
float n3(vec3 p){ vec3 i = floor(p); vec3 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(mix(h(i), h(i+vec3(1,0,0)), f.x), mix(h(i+vec3(0,1,0)), h(i+vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i+vec3(0,0,1)), h(i+vec3(1,0,1)), f.x), mix(h(i+vec3(0,1,1)), h(i+vec3(1,1,1)), f.x), f.y), f.z); }
void vertex(){ lp = VERTEX; VERTEX += NORMAL * grow; }
void fragment(){
	float d = n3(lp * 3.1) * 0.7 + n3(lp * 7.3) * 0.3;
	if (d < cut) discard;
	ALBEDO = line_col;
}
"""

const DOME_SH := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 core_col = vec3(0.45, 0.02, 0.02);
uniform vec3 fur_col = vec3(0.12, 0.0, 0.0);
uniform vec3 rim_col = vec3(1.0, 0.35, 0.12);
uniform float t = 0.0;
uniform float cut = 0.0;
varying vec3 lp;
varying vec3 wn;
varying vec3 vd;
float h(vec3 p){ return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p){ vec3 i = floor(p); vec3 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(mix(h(i), h(i+vec3(1,0,0)), f.x), mix(h(i+vec3(0,1,0)), h(i+vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i+vec3(0,0,1)), h(i+vec3(1,0,1)), f.x), mix(h(i+vec3(0,1,1)), h(i+vec3(1,1,1)), f.x), f.y), f.z); }
void vertex(){
	lp = normalize(VERTEX);
	// kaynayan yüzey: kabarcık kabarıklıkları zamanla oynar
	float b = n3(lp * 4.0 + vec3(0.0, t * 2.3, 0.0)) * 0.6 + n3(lp * 9.0 - vec3(t * 3.1)) * 0.4;
	VERTEX += NORMAL * (b - 0.5) * 0.16;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vd = normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
}
void fragment(){
	// ışınsal kıl çizgileri: tepeden dışa uzanan ince koyu lifler (kaynaktaki yoğun chakra dokusu)
	float az = atan(lp.z, lp.x);
	float el = acos(clamp(lp.y, -1.0, 1.0));
	float sw = az + sin(el * 5.0 + az * 3.0) * 0.08;   // lifler hafif kıvrılır
	float fib = n3(vec3(sw * 55.0, el * 3.0, 0.0)) * 0.55 + n3(vec3(sw * 130.0, el * 6.0, 3.0)) * 0.45;
	vec3 c = mix(core_col, fur_col, smoothstep(0.4, 0.62, fib));
	// ince parlak kenar
	float fr = 1.0 - abs(dot(wn, -vd));
	c = mix(c, rim_col, smoothstep(0.78, 0.92, fr));
	float d = n3(lp * 5.0) * 0.7 + n3(lp * 13.0) * 0.3;
	if (d < cut) discard;
	ALBEDO = c;
}
"""

const CRATER_SH := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform vec3 dirt = vec3(0.42, 0.3, 0.19);
uniform vec3 crack = vec3(0.16, 0.1, 0.06);
uniform float fade = 1.0;
uniform float seed = 0.0;
varying vec2 uv;
vec2 h2(vec2 p){ p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p + seed) * 43758.5453); }
void vertex(){ uv = VERTEX.xz; }
void fragment(){
	float r = length(uv);
	// Voronoi kenarları = ışınsal yarıklar (merkeze yakın sık, dışa doğru seyrek)
	vec2 g = uv * mix(7.0, 3.0, r);
	vec2 i = floor(g); vec2 f = fract(g);
	float d1 = 9.0; float d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y)); vec2 p = o + h2(i + o) - f; float d = dot(p, p);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	float edge = sqrt(d2) - sqrt(d1);
	float ang = atan(uv.y, uv.x);
	float rag = 0.82 + 0.12 * sin(ang * 7.0 + seed) + 0.06 * sin(ang * 19.0 + seed * 2.0);   // yırtık kenar
	float a = (1.0 - smoothstep(rag - 0.05, rag, r)) * fade;
	vec3 c = mix(crack, dirt, smoothstep(0.02, 0.08, edge));
	c = mix(c, dirt * 0.7, 1.0 - smoothstep(0.0, 0.35, r));   // çukur dibi koyu
	if (a < 0.5) discard;
	ALBEDO = c;
}
"""

static var _sh := {}
static var _mesh := {}


static func _shader(key: String, code: String) -> Shader:
	if not _sh.has(key):
		var s := Shader.new()
		s.code = code
		_sh[key] = s
	return _sh[key]


static func _mat(key: String, code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(key, code)
	return m


static func _scene() -> Node:
	return Engine.get_main_loop().current_scene


static func _gy(p: Vector3) -> Vector3:
	return Jutsu._ground(p)


## Toz öbeği örgüsü: 6-8 birbirine geçmiş küre (her biri kendi boyunda), tek örgüde
static func _cluster_mesh(k: int) -> ArrayMesh:
	var key := "cl%d" % k
	if _mesh.has(key):
		return _mesh[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (k + 3)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rng.randi_range(6, 8)
	for i in n:
		var r := rng.randf_range(0.38, 0.62) * (1.0 if i > 0 else 1.25)
		var c := Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(0.0, 0.45) * (0.4 if i == 0 else 1.0), rng.randf_range(-0.4, 0.4))
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 14
		sm.rings = 7
		var arr: Array = sm.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for j in ix:
			st.set_normal(ns[j])
			st.add_vertex(vs[j] + c)
	var m := st.commit()
	_mesh[key] = m
	return m


## Kaya topağı: kırık yüzeyli düzensiz çokyüzlü (köşeler gürültüyle itilmiş, düz gölgeli)
static func _rock_mesh(k: int) -> ArrayMesh:
	var key := "rk%d" % k
	if _mesh.has(key):
		return _mesh[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 104729 * (k + 1)
	var sm := SphereMesh.new()
	sm.radial_segments = 7
	sm.rings = 4
	var arr: Array = sm.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var disp := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pv := PackedVector3Array()
	for v in vs:
		var kq := Vector3i(roundi(v.x * 100.0), roundi(v.y * 100.0), roundi(v.z * 100.0))
		if not disp.has(kq):
			disp[kq] = rng.randf_range(0.7, 1.25)
		pv.append(Vector3(v.x * 1.2, v.y * 0.8, v.z) * float(disp[kq]))
	for t in range(0, ix.size(), 3):
		var a := pv[ix[t]]
		var b := pv[ix[t + 1]]
		var c := pv[ix[t + 2]]
		var nrm := (c - a).cross(b - a).normalized()
		for p in [a, b, c]:
			st.set_normal(nrm)
			st.add_vertex(p)
	var m := st.commit()
	_mesh[key] = m
	return m


## R: patlama yarıçapı (m), col: chakra rengi, dome: yoğun chakra kubbesi fırlasın mı (4. kuyruk ve üstü / canavar modları)
static func burst(owner: Node3D, R: float, col: Color, dome: bool) -> void:
	if owner == null or not is_instance_valid(owner):
		return
	var host := _scene()
	if host == null:
		return
	var g: Vector3 = _gy(owner.global_position)
	_crater(host, g, R * (0.55 if dome else 0.35))
	_rocks(host, g, R)
	_dust(host, g, R)
	if dome:
		_dome(host, owner, g, R, col)


static func _crater(host: Node, g: Vector3, r: float) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := _mat("crater", CRATER_SH)
	m.set_shader_parameter("seed", randf() * 100.0)
	mi.material_override = m
	host.add_child(mi)
	mi.global_position = g + Vector3.UP * 0.04
	mi.scale = Vector3(r, 1, r)
	var tw := mi.create_tween()
	tw.tween_interval(9.0)
	tw.tween_method(func(x: float): m.set_shader_parameter("fade", 1.0 - x), 0.0, 1.0, 2.0)
	tw.tween_callback(mi.queue_free)


## Yerden halka hâlinde fırlayan kaya topakları (balistik yay, döner, yere düşünce küçülüp kaybolur)
static func _rocks(host: Node, g: Vector3, R: float) -> void:
	var n := int(clampf(R * 1.6, 8, 40))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.36, 0.27)
	mat.roughness = 1.0
	for i in n:
		var a := TAU * float(i) / float(n) + randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), 0, sin(a))
		var mi := MeshInstance3D.new()
		mi.mesh = _rock_mesh(i % 6)
		mi.material_override = mat
		var s := randf_range(0.18, 0.35) * clampf(R / 8.0, 0.7, 2.2)
		mi.scale = Vector3.ONE * s
		host.add_child(mi)
		var p0 := g + dir * R * randf_range(0.12, 0.3) + Vector3.UP * 0.2
		mi.global_position = p0
		var v := dir * R * randf_range(0.5, 1.1) + Vector3.UP * randf_range(6.0, 9.0 + R * 0.35)
		var spin := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		var life := randf_range(1.3, 1.9)
		var tw := mi.create_tween()
		tw.tween_method(func(t: float):
			if is_instance_valid(mi):
				var p: Vector3 = p0 + v * t + Vector3(0, -16.0, 0) * 0.5 * t * t
				p.y = maxf(p.y, g.y + s * 0.3)
				mi.global_position = p
				mi.rotation = spin * t, 0.0, life, life)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.35)
		tw.tween_callback(mi.queue_free)


## İki tonlu, dış hatlı toz öbekleri: patlama noktasından halka hâlinde dışa yuvarlanır, büyür, sonra delik delik dağılır
static func _dust(host: Node, g: Vector3, R: float) -> void:
	var n := int(clampf(8.0 + R * 1.4, 10, 40))
	for i in n:
		var a := TAU * float(i) / float(n) + randf_range(-0.15, 0.15)
		var dir := Vector3(cos(a), 0, sin(a))
		var root := Node3D.new()
		host.add_child(root)
		var body := MeshInstance3D.new()
		body.mesh = _cluster_mesh(i % 5)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mb := _mat("dust", DUST_SH)
		var sd := randf() * 50.0
		mb.set_shader_parameter("seed", sd)
		body.material_override = mb
		root.add_child(body)
		var ln := MeshInstance3D.new()
		ln.mesh = body.mesh
		ln.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ml := _mat("dust_line", OUTLINE_SH)
		ml.set_shader_parameter("seed", sd)
		ln.material_override = ml
		root.add_child(ln)
		var size := clampf(R * 0.2, 1.2, 5.5) * randf_range(0.85, 1.25)
		root.global_position = g + dir * R * 0.12
		root.rotation.y = -a + randf_range(-0.5, 0.5)
		root.scale = Vector3.ONE * size * 0.3
		var end := g + dir * R * randf_range(0.45, 0.75)
		var life := 2.2 + R * 0.03
		var tw := root.create_tween().set_parallel(true)
		tw.tween_property(root, "global_position", end, life * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "scale", Vector3(1.0, 0.8, 1.0) * size, life * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().tween_method(func(x: float):
			mb.set_shader_parameter("cut", x)
			ml.set_shader_parameter("cut", x), 0.0, 1.0, life * 0.45).set_delay(life * 0.1)
		tw.chain().tween_callback(root.queue_free)


## Yoğun chakra kubbesi: bedenin etrafında kaynayarak fırlar (0.22 sn), tutar, sonra bedenin içine çekilip dağılır
static func _dome(host: Node, owner: Node3D, g: Vector3, R: float, col: Color) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 48
	sm.rings = 24
	sm.is_hemisphere = true
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := _mat("dome", DOME_SH)
	# chakra rengi: koyu öz + daha koyu lif + parlak kenar (Kurama kızılı / canavarın rengi / Baryon kızılı)
	# kaynak: yoğun chakra kütlesi koyu ve doygun (Kurama turuncusu -> kan kızılı), lifler neredeyse kara, kenar parlak
	var hh := col.h
	if col.s < 0.2:
		hh = 0.0
	var core := Color.from_hsv(hh if not (hh > 0.02 and hh < 0.12) else 0.005, 0.95, 0.38)
	var fur := Color.from_hsv(core.h, 1.0, 0.12)
	var rim := Color.from_hsv(fposmod(core.h + 0.03, 1.0), 0.85, 1.0)
	m.set_shader_parameter("core_col", Vector3(core.r, core.g, core.b))
	m.set_shader_parameter("fur_col", Vector3(fur.r, fur.g, fur.b))
	m.set_shader_parameter("rim_col", Vector3(rim.r, rim.g, rim.b))
	mi.material_override = m
	host.add_child(mi)
	mi.global_position = g
	var Rd := clampf(R * 0.3, 2.5, 9.0)
	mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween()
	tw.tween_method(func(x: float):
		if is_instance_valid(mi):
			m.set_shader_parameter("t", x * 2.0)
			var e := 1.0 - pow(1.0 - x, 3.0)
			mi.scale = Vector3(Rd, Rd * 0.62, Rd) * maxf(0.08, e), 0.0, 1.0, 0.22)
	tw.tween_method(func(x: float): m.set_shader_parameter("t", 2.0 + x * 1.5), 0.0, 1.0, 0.35)
	tw.tween_method(func(x: float):
		if is_instance_valid(mi):
			m.set_shader_parameter("t", 3.5 + x)
			m.set_shader_parameter("cut", x * 0.9)
			if is_instance_valid(owner):
				mi.global_position = mi.global_position.lerp(_gy(owner.global_position), 0.15)
			mi.scale = Vector3(Rd, Rd * 0.62, Rd) * lerpf(1.0, 0.25, x * x), 0.0, 1.0, 0.5)
	tw.tween_callback(mi.queue_free)
