class_name SuienFX
extends RefCounted
## Suien klanı (水淵一族, Takigakure): köyün kutsal yeşil suyunu (Kahraman Suyu'nun kaynağı) yöneten soy.
## Kaynak: kullanıcının klan sayfası (Desktop/image.png, 2026-12-14): yeşim yeşili su, kontrol + savunma + destek, 10 teknik.
## Görsellerin HEPSİ bu dosyada sıfırdan: kendi gölgelendiricileri (akan yeşim su, girdap, yağmur, damla), kendi geometrisi
## (dalga sırtı, huni, hilal, sütun, kubbe, sarmal şerit, nilüfer yaprağı). Ortak FX / VFX / su yardımcısı yok.
## Mekanik oyunun gerçek sistemleriyle: Combat.hit_sphere, Projectile (mermi engelleme), durumlar (wet / stun), Enemy.lose_target.
## Hasar indirimi YOK (Shugo Izumi yalnız küçük mermileri durdurur). AI eşitliği: her işlev c = oyuncu ya da NPC.

const JADE_DEEP := Color(0.03, 0.42, 0.3)
const JADE := Color(0.18, 0.86, 0.55)
const JADE_LIGHT := Color(0.72, 1.0, 0.84)

static var _mats := {}
static var _meshes := {}

## Akan yeşim su (dalga, sütun, kubbe, şerit, yaprak): iki katman akış gürültüsü, sert geçişli Storm tonları, köpük sırtı, kenar parlaması
const WATER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
instance uniform float i_t = 0.0;
instance uniform float i_a = 1.0;
instance uniform float i_flow = 1.0;
varying vec3 vn;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
// köşeli ızgara izi kalmasın: her katman döndürülmüş, kaydırılmış düzlemde
float fbm(vec2 p) {
	float a = n2(p) * 0.55;
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(5.2, 1.3);
	a += n2(p) * 0.3;
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.01 + vec2(1.7, 9.2);
	return a + n2(p) * 0.15;
}
float band(float x, float t) { float w = max(fwidth(x) * 1.2, 0.015); return smoothstep(t - w, t + w, x); }
void vertex() { vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	float tm = TIME * i_flow;
	float fl = fbm(vec2(UV.x * 6.0, UV.y * 3.0 - tm * 2.4)) * 1.1 - 0.05;
	// akış çizgileri: akış yönünde uzanan ince, kıvrılan beyaz su çizgileri (anime su vurgusu)
	float lx = UV.x * 13.0 + (n2(vec2(UV.y * 2.2 - tm * 0.8, UV.x * 4.0)) - 0.5) * 1.6;
	float ld = abs(fract(lx) - 0.5) * 2.0;
	float lw = max(fwidth(lx) * 1.5, 0.04);
	float line = smoothstep(0.86 - lw, 0.96, ld);
	float gate = smoothstep(0.5, 0.72, n2(vec2(floor(lx) * 1.73, UV.y * 2.4 - tm * 3.2)));
	float streak = line * gate;
	float fres = pow(1.0 - clamp(abs(dot(normalize(vn), normalize(-VERTEX))), 0.0, 1.0), 2.0);
	// Kutsal su (kaynak: klan sayfası): kendi ışığıyla yanan neon yeşim. İç yarı saydam, kenar ve akış çizgileri parlar
	// (ışıma eşiğinin üstünde -> hale), su içinde yükselen ışık kıvılcımları. Koyu ton / mat cel yok.
	vec3 body = mix(vec3(0.0, 0.26, 0.08), vec3(0.0, 0.72, 0.22), smoothstep(0.25, 0.8, fl));
	vec3 glow = vec3(0.02, 1.35, 0.38);
	vec3 hot = vec3(0.35, 1.7, 0.6);
	float rim = smoothstep(0.35, 0.95, fres);
	vec3 col = mix(body, glow, rim * 0.85);
	col = mix(col, hot, streak * 0.9);
	float foam = smoothstep(0.7, 0.9, fl + UV.y * 0.25);
	col = mix(col, glow, foam * 0.5);
	// kıvılcımlar: hücre başına tek, yanıp sönen ışık noktası (yumuşak, köşesiz)
	vec2 sp = vec2(UV.x * 26.0, UV.y * 12.0 - tm * 1.5);
	vec2 sc = floor(sp);
	vec2 so = vec2(h1(sc), h1(sc + 17.3)) * 0.6 + 0.2;
	float sd = length(fract(sp) - so);
	float tw = 0.5 + 0.5 * sin(TIME * 7.0 + h1(sc + 4.1) * 30.0);
	float spark = smoothstep(0.1, 0.0, sd) * step(0.72, h1(sc + 9.7)) * tw;
	col += hot * spark * 1.2;
	ALBEDO = col;
	float edge = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float a = (0.55 + fl * 0.2 + rim * 0.45 + streak * 0.5 + foam * 0.2 + spark) * edge * i_a;
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - smoothstep(0.78, 1.0, i_t));
}
"""

## Düz halka / disk (UV.x açı 0..1, UV.y yarıçap 0..1): kollu girdap (i_arms > 0) ya da yayılan halka dalgaları (i_arms = 0)
const RING := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
instance uniform float i_t = 0.0;
instance uniform float i_a = 1.0;
instance uniform float i_arms = 3.0;
instance uniform float i_spin = 1.0;
void fragment() {
	float a = UV.x; float r = UV.y;
	float arm = fract(a * i_arms + r * 1.8 * i_spin - TIME * 1.1 * i_spin);
	float arms = smoothstep(0.0, 0.18, arm) * smoothstep(0.62, 0.3, arm);
	float rip = smoothstep(0.45, 0.65, 0.5 + 0.5 * sin(r * 34.0 - TIME * 5.5));
	float pat = i_arms > 0.0 ? arms : rip * 0.55 + 0.25;
	vec3 col = mix(vec3(0.0, 0.3, 0.1), vec3(0.02, 1.3, 0.38), pat);
	col = mix(col, vec3(0.35, 1.7, 0.6), smoothstep(0.8, 0.92, arm) * step(0.5, i_arms) * 0.7);
	ALBEDO = col;
	float fade_r = smoothstep(0.0, 0.12, r) * smoothstep(1.0, 0.82, r);
	if (i_arms <= 0.0) { fade_r = smoothstep(1.0, 0.8, r); }
	ALPHA = clamp((0.5 + pat * 0.45) * fade_r * i_a, 0.0, 1.0) * (1.0 - smoothstep(0.8, 1.0, i_t));
}
"""

## Yayılan tek halka (yükselen pınar uyarısı, kubbeye çarpan damla): ince parlak çember, içi saydam
const PULSE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
instance uniform float i_t = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float rr = 0.15 + i_t * 0.8;
	float ring = smoothstep(0.07, 0.0, abs(r - rr)) + smoothstep(0.05, 0.0, abs(r - rr * 0.6)) * 0.5;
	ALBEDO = mix(vec3(0.02, 1.0, 0.3), vec3(0.35, 1.7, 0.6), ring);
	ALPHA = clamp(ring, 0.0, 1.0) * (1.0 - i_t) * 0.9;
}
"""

## Yeşil yağmur zemini: hücre hücre rastgele zamanda açılan küçük damla halkaları
const RAINPOOL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
instance uniform float i_t = 0.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 13758.5453); }
void fragment() {
	vec2 p = (UV * 2.0 - 1.0);
	float R = length(p);
	vec2 g = UV * 26.0;
	vec2 id = floor(g); vec2 f = fract(g) - 0.5;
	float ph = fract(TIME * 1.3 + h1(id));
	float ring = smoothstep(0.06, 0.0, abs(length(f) - ph * 0.45)) * (1.0 - ph);
	vec3 col = mix(vec3(0.0, 0.4, 0.12), vec3(0.3, 1.6, 0.55), ring);
	ALBEDO = col;
	ALPHA = (0.22 + ring * 0.7) * smoothstep(1.0, 0.85, R) * (1.0 - smoothstep(0.85, 1.0, i_t)) * smoothstep(0.0, 0.08, i_t);
}
"""

## Yağmur çizgisi: Y ekseninde kameraya dönen ince dikey çizgi (MultiMesh, renk alfası örnek başına)
const STREAK := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
void vertex() {
	vec3 cam = (INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz);
	cam.y = 0.0;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), cam + vec3(0.0001)));
	vec4 c3 = MODEL_MATRIX[3];
	vec3 wp = c3.xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	ALBEDO = mix(vec3(0.02, 1.0, 0.3), vec3(0.35, 1.7, 0.6), UV.y);
	ALPHA = (1.0 - x) * smoothstep(0.0, 0.4, UV.y) * COLOR.a * 0.75;
}
"""

## Damla: yeşim, kenarı parlak; örnek başına alfa (COLOR)
const DROP := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, blend_mix;
varying vec3 vn;
void vertex() { vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(normalize(vn), normalize(-VERTEX))), 0.0, 1.0), 1.6);
	ALBEDO = mix(vec3(0.0, 0.85, 0.26), vec3(0.35, 1.7, 0.6), fres);
	ALPHA = (0.55 + fres * 0.45) * COLOR.a;
}
"""

## Yeşil yağmur altında kalan oyuncunun görüşü: kenarlardan sızan, akan yeşil perde (ekran)
const VEIL := """
shader_type canvas_item;
uniform float k = 0.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float col_id = floor(uv.x * 90.0);
	float streak = smoothstep(0.78, 0.86, fract(uv.y * 3.0 + TIME * (1.6 + h1(vec2(col_id, 1.0)) * 1.4) + h1(vec2(col_id, 7.0))));
	float vig = smoothstep(0.25, 0.75, length(uv - 0.5) * 1.3);
	float a = (vig * 0.55 + streak * 0.12 + 0.18) * k;
	COLOR = vec4(0.08, 0.45, 0.3, a);
}
"""


static func _mat(key: String) -> ShaderMaterial:
	if _mats.has(key):
		return _mats[key]
	var sh := Shader.new()
	sh.code = {"water": WATER, "ring": RING, "pulse": PULSE, "rainpool": RAINPOOL, "streak": STREAK, "drop": DROP}[key]
	var m := ShaderMaterial.new()
	m.shader = sh
	_mats[key] = m
	return m


## Parametrik yüzey: fn(u, v) -> nokta; UV = (u, v). Önbellekli.
static func _surf(key: String, nu: int, nv: int, fn: Callable) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			st.set_uv(Vector2(u, v))
			st.add_vertex(fn.call(u, v))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var b := a + 1
			var c := a + nu + 1
			var d := c + 1
			st.add_index(a); st.add_index(c); st.add_index(b)
			st.add_index(b); st.add_index(c); st.add_index(d)
	st.generate_normals()
	var m := st.commit()
	_meshes[key] = m
	return m


## Kare kare değil: aralıklı güncellenen değeri bir sonraki adıma kadar akıcı kaydır
static func _glide(n: Node, prop: String, to, dt: float) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	n.create_tween().tween_property(n, prop, to, dt)


## Kişiyi her karede izleyen parça (kubbe, sarmal): kişiye bağlı uzaktan dönüşüm, döndürme / ölçek parçanın kendinde kalır
static func _follow(pj: PathJutsu, c: Node3D, n: Node3D, off: Vector3, dur: float) -> void:
	var rt := RemoteTransform3D.new()
	rt.update_rotation = false
	rt.update_scale = false
	rt.position = off
	c.add_child(rt)
	rt.remote_path = rt.get_path_to(n)
	pj.after(dur, func():
		if is_instance_valid(rt):
			rt.queue_free())


static func _mi(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _host(c: Node) -> Node:
	return c.get_tree().current_scene


static func _sp(n: Node, p: String, v) -> void:
	if is_instance_valid(n):
		n.set_instance_shader_parameter(p, v)


## Klan çarpanı: ustalık × Suiton yatkınlığı × Chakra Junkan (açıkken Suien teknikleri %30 güçlü)
static func _mult(c: Node3D) -> float:
	var k: float = Jutsu._mult(c) * Jutsu._elem_bonus(c, "suiton")
	if Game.now() < float(c.get_meta("suien_junkan_until", 0.0)):
		k *= 1.3
	return k


static func _face(c: Node3D, p: Vector3) -> void:
	if c.has_method("face_to"):
		c.face_to(p)


## Hedef noktası: hedef varsa ayağı, yoksa önde d metre (zemine oturtulmuş)
static func _spot(pj: PathJutsu, c: Node3D, tt: Node3D, d: float) -> Vector3:
	if tt != null and pj.live(tt):
		return pj.gp(tt.global_position)
	return pj.gp(c.global_position + pj.fwd(c, tt) * d)


# ------------------------------------------------------------------ geometri
## Dalga sırtı: arkadan yükselen yamaç, önde öne kıvrılan baş (-Z ileri); uçlara doğru alçalır
static func _wave_mesh() -> ArrayMesh:
	return _surf("wave", 18, 14, func(u: float, v: float) -> Vector3:
		var W := 6.4
		var H := 2.8
		var L := 3.2
		var R := 1.15
		var y := 0.0
		var z := 0.0
		if v <= 0.68:
			var s := v / 0.68
			z = L * (1.0 - s)
			y = H * sin(s * PI * 0.5)
		else:
			var ang := (v - 0.68) / 0.32 * PI * 0.85
			z = -R * sin(ang)
			y = H - R * (1.0 - cos(ang))
		var side := absf(u - 0.5) * 2.0
		y *= 1.0 - pow(side, 2.6) * 0.75
		y *= 1.0 + 0.1 * sin(u * 19.0)
		z -= (1.0 - side * side) * 0.6   # orta öne taşar
		return Vector3((u - 0.5) * W, y, z))


## Huni (girdap): dış kenar zeminde, içe doğru çöker
static func _funnel_mesh() -> ArrayMesh:
	return _surf("funnel", 48, 10, func(u: float, v: float) -> Vector3:
		var ang := u * TAU
		var r := lerpf(0.35, 1.0, v)
		var y := -0.55 * pow(1.0 - v, 1.6)
		return Vector3(cos(ang) * r, y, sin(ang) * r))


## Girdap duvarı: tabanda geniş, yukarı doğru içe kıvrılan, burgulu su tüpü (UV.y yükseklik: su yukarı akar)
static func _vortex_mesh() -> ArrayMesh:
	return _surf("vortex", 40, 10, func(u: float, v: float) -> Vector3:
		var ang := u * TAU + v * 1.6
		var r := 1.0 - 0.35 * v + 0.05 * sin(u * TAU * 6.0 + v * 4.0)
		return Vector3(cos(ang) * r, v, sin(ang) * r))


## Su ejderi başı (-Z ileri): boyundan başa genişleyen, burna incelen gövde; alt yarı (çene) uca doğru aşağı açılır -> açık ağız
static func _dragon_mesh() -> ArrayMesh:
	return _surf("dragon", 28, 18, func(u: float, v: float) -> Vector3:
		var ang := u * TAU
		var r := 1.0
		if v < 0.45:
			r = lerpf(0.85, 1.25, v / 0.45)
		else:
			r = lerpf(1.25, 0.32, pow((v - 0.45) / 0.55, 0.8))
		var y := sin(ang) * r * 0.78
		var x := cos(ang) * r
		var z := -v * 4.2
		if v > 0.42:
			var open := (v - 0.42) / 0.58
			if sin(ang) < 0.0:
				y -= open * 1.1          # alt çene aşağı açılır
				z += open * 0.5          # çene üst çeneden kısa
			else:
				y += open * 0.25 + sin(ang * 3.0) * 0.06 * open   # üst çenede dalgalı dudak
		y += sin(v * PI) * 0.25          # alın kemeri
		return Vector3(x, y, z))


## Ejder boynuzu / yelesi: geriye kıvrılan sivri koni
static func _horn_mesh() -> ArrayMesh:
	return _surf("horn", 8, 8, func(u: float, v: float) -> Vector3:
		var ang := u * TAU
		var r := 0.32 * (1.0 - v)
		return Vector3(cos(ang) * r, v * 2.2 + pow(v, 2.0) * 0.4, sin(ang) * r + pow(v, 1.6) * 1.6))


## Düz disk (halka gölgelendiricisi için UV: açı, yarıçap)
static func _disc_mesh() -> ArrayMesh:
	return _surf("disc", 48, 6, func(u: float, v: float) -> Vector3:
		var ang := u * TAU
		return Vector3(cos(ang) * v, 0.0, sin(ang) * v))


## Hilal bıçak: yatay, öne bombeli, uçları incelen
static func _crescent_mesh() -> ArrayMesh:
	return _surf("crescent", 20, 3, func(u: float, v: float) -> Vector3:
		var R := 3.4
		var ang := lerpf(-1.2, 1.2, u)
		var th := 1.1 * (1.0 - pow(absf(u * 2.0 - 1.0), 1.7))
		var r := R - v * th
		return Vector3(sin(ang) * r, (v - 0.5) * th * 0.25, -cos(ang) * r + R * 0.75))


## Pınar sütunu: dalgalı, yukarı incelen, tepesi taşan su
static func _column_mesh() -> ArrayMesh:
	return _surf("column", 20, 12, func(u: float, v: float) -> Vector3:
		var ang := u * TAU
		var r := 0.75 * (1.0 - 0.38 * v) * (1.0 + 0.14 * sin(ang * 5.0 + v * 9.0))
		if v > 0.86:
			r *= 1.0 + (v - 0.86) / 0.14 * 0.9   # taşan taç
		return Vector3(cos(ang) * r, v * 5.6 - (0.5 if v > 0.95 else 0.0), sin(ang) * r))


## Kubbe: yarım küre, dipte hafif içe kıvrık
static func _dome_mesh() -> ArrayMesh:
	return _surf("dome", 36, 12, func(u: float, v: float) -> Vector3:
		var ang := u * TAU
		var el := v * PI * 0.5
		var r := cos(el) * (1.0 + 0.04 * sin(ang * 6.0 + v * 5.0))
		return Vector3(cos(ang) * r, sin(el), sin(ang) * r))


## Sarmal şerit (Chakra Junkan): gövdeyi iki tur saran, 1.9 m yükselen ince su şeridi
static func _helix_mesh() -> ArrayMesh:
	return _surf("helix", 60, 2, func(u: float, v: float) -> Vector3:
		var ang := u * TAU * 2.0
		var rr := 0.62 + 0.08 * sin(u * 17.0)
		return Vector3(cos(ang) * rr, u * 1.9 + (v - 0.5) * 0.14, sin(ang) * rr))


## Nilüfer yaprağı: -Z boyunca uzanan, ortası çukur (yukarı kase), uçta sivri
static func _petal_mesh() -> ArrayMesh:
	return _surf("petal", 12, 20, func(u: float, v: float) -> Vector3:
		var L := 3.3
		var w := 1.35 * pow(sin(PI * clampf(v * 0.95 + 0.03, 0.0, 1.0)), 0.75)
		var x := (u - 0.5) * w
		var y := pow(v, 2.0) * 0.55 + pow((u - 0.5) * 2.0, 2.0) * w * 0.32
		return Vector3(x, y, -v * L))


# ------------------------------------------------------------------ ortak parçalar (yalnız bu klanın)
## Damla serpintisi: MultiMesh damlalar, yerçekimiyle düşer, söner
static func _spray(pj: PathJutsu, host: Node, at: Vector3, n: int, spd: float, up: float, size := 0.13, life := 0.8, dir := Vector3.ZERO) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	mm.mesh = sm
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat("drop")
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mmi)
	mmi.global_position = at
	var pos := []
	var vel := []
	var sz := []
	for i in n:
		var a := randf() * TAU
		var h := Vector3(cos(a), 0.0, sin(a)) * randf_range(0.3, 1.0) * spd
		vel.append(h + Vector3.UP * randf_range(0.5, 1.0) * up + dir * randf_range(0.6, 1.2))
		pos.append(Vector3.ZERO)
		sz.append(size * randf_range(0.6, 1.4))
	var st := [0.0]
	pj.every(life, 0.033, func(_i, k):
		if not is_instance_valid(mmi):
			return
		st[0] += 0.033
		for i in n:
			vel[i] += Vector3.DOWN * 14.0 * 0.033
			pos[i] += vel[i] * 0.033
			var stretch: float = clampf(vel[i].length() * 0.06, 1.0, 2.6)
			var b := Basis.looking_at(vel[i].normalized() if vel[i].length() > 0.1 else Vector3.FORWARD, Vector3.UP if absf(vel[i].normalized().y) < 0.95 else Vector3.RIGHT)
			mm.set_instance_transform(i, Transform3D(b.scaled(Vector3(sz[i], sz[i], sz[i] * stretch)), pos[i]))
			mm.set_instance_color(i, Color(1, 1, 1, 1.0 - k)), func():
		if is_instance_valid(mmi):
			mmi.queue_free())


## Zeminde yayılan tek halka (uyarı / iz)
static func _pulse(pj: PathJutsu, host: Node, at: Vector3, r: float, dur: float, normal := Vector3.UP) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 2.0)
	var mi := _mi(q, _mat("pulse"))
	host.add_child(mi)
	var up := normal.normalized()
	var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.global_transform = Transform3D(Basis(x, up.cross(x), up).orthonormalized(), at + up * 0.06)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): _sp(mi, "i_t", v), 0.0, 1.0, dur)
	tw.tween_callback(mi.queue_free)


static func _light(host: Node, at: Vector3, en: float, rng: float, dur: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = JADE
	l.light_energy = en
	l.omni_range = rng
	l.shadow_enabled = false
	host.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(l.queue_free)


static func _wet(pj: PathJutsu, hits: Array, d := 5.0) -> void:
	for e in hits:
		pj.st(e, "wet", d)


static func _big(e: Node3D) -> bool:
	return float(e.get("size") if e.get("size") != null else 1.0) >= 2.0


# ================================================================== 1) Suihonryū — Yeşim Seli
## Kutsal yeşil sudan öne koşan dev dalga: yoluna çıkanı süpürür, ıslatır, savurur. Arkasında ıslak iz.
static func suihonryu(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 26.0)
	var fw: Vector3 = pj.fwd(c, tt)
	pj.busy(c, 0.9)
	_face(c, c.global_position + fw)
	pj.anim(c, "push", 1.2)
	var host := _host(c)
	var m := _mult(c)
	var start: Vector3 = pj.gp(c.global_position + fw * 2.5)
	var wave := Node3D.new()
	host.add_child(wave)
	var outer := _mi(_wave_mesh(), _mat("water"))
	var inner := _mi(_wave_mesh(), _mat("water"))
	wave.add_child(outer)
	wave.add_child(inner)
	inner.scale = Vector3(0.82, 0.74, 0.9)
	inner.position = Vector3(0, 0, 0.5)
	inner.set_instance_shader_parameter("i_flow", 1.6)
	var back := _mi(_wave_mesh(), _mat("water"))
	wave.add_child(back)
	back.scale = Vector3(1.15, 0.55, 1.3)
	back.position = Vector3(0, 0, 1.6)
	back.set_instance_shader_parameter("i_a", 0.7)
	var trail := _mi(_surf("trail", 4, 12, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 9.5, sin(u * PI) * 0.45, -v)), _mat("water"))
	trail.set_instance_shader_parameter("i_flow", 2.0)
	trail.set_instance_shader_parameter("i_a", 0.8)
	host.add_child(trail)
	trail.global_transform = Transform3D(Basis.looking_at(fw, Vector3.UP), start + Vector3.UP * 0.06)
	trail.scale = Vector3(1, 1, 0.1)
	# dalganın sırtından yükselen su ejderi: açık ağızlı baş, iki boynuz, ensede yele
	var drag := Node3D.new()
	wave.add_child(drag)
	drag.position = Vector3(0, 2.55, -1.0)
	var head := _mi(_dragon_mesh(), _mat("water"))
	head.set_instance_shader_parameter("i_flow", -2.0)
	drag.add_child(head)
	head.scale = Vector3.ONE * 0.62
	for sx in [-1.0, 1.0]:
		var hn := _mi(_horn_mesh(), _mat("water"))
		drag.add_child(hn)
		hn.position = Vector3(0.38 * sx, 0.45, -0.5)
		hn.rotation = Vector3(-0.2, 0.0, -0.35 * sx)
		hn.scale = Vector3.ONE * 0.6
	for k in 4:
		var mn := _mi(_horn_mesh(), _mat("water"))
		drag.add_child(mn)
		mn.position = Vector3(0, 0.35 - k * 0.12, 0.3 + k * 0.55)
		mn.rotation = Vector3(-0.9, 0, 0)
		mn.scale = Vector3(0.9, 0.55, 0.9)
	wave.global_transform = Transform3D(Basis.looking_at(fw, Vector3.UP), start)
	var BIG := Vector3(1.75, 2.0, 1.6)
	wave.scale = BIG * 0.2
	var tw := wave.create_tween()
	tw.tween_property(wave, "scale", BIG, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("water", c.global_position, 0.85, 1.0)
	_light(host, start + Vector3.UP * 4.0, 4.0, 16.0, 1.2)
	pj.shake(0.2)
	var done: Array = []
	var DIST := 32.0
	pj.every(0.95, 0.03, func(i, k):
		if not is_instance_valid(wave):
			return
		var p: Vector3 = start + fw * DIST * k
		var g: Vector3 = pj.gp(p)
		_glide(wave, "global_position", g, 0.03)
		_sp(outer, "i_t", k * 0.7)
		_sp(inner, "i_t", k * 0.7)
		_sp(back, "i_t", k * 0.7)
		if is_instance_valid(trail):
			trail.scale = Vector3(1, 1, maxf(0.1, DIST * k))
		if is_instance_valid(drag):
			drag.rotation.x = sin(k * TAU * 2.0) * 0.18   # baş dalgayla iner kalkar
		var hits: Array = pj.hit(c, g + Vector3.UP * 2.0, 5.2, pj.inf(c, "suien_suihonryu", 0.9 * m, {"knock": 18.0, "launch": 5.0, "kind": "heavy", "element": "suiton", "dir": fw, "hitstop": 0.06}), done)
		done.append_array(hits)
		_wet(pj, hits)
		if i % 2 == 0:
			_spray(pj, host, g + Vector3.UP * 5.2 - fw * 1.0, 14, 4.5, 5.0, 0.26, 0.9, fw * 7.0)
			_spray(pj, host, g + fw.cross(Vector3.UP) * randf_range(-5.0, 5.0) + Vector3.UP * 0.4, 6, 2.0, 3.0, 0.2, 0.6, fw * 3.0)
		if i % 4 == 0:
			_pulse(pj, host, g, 5.0, 0.9), func():
		if not is_instance_valid(wave):
			return
		var tw2 := wave.create_tween()
		tw2.tween_property(wave, "scale", Vector3(2.4, 0.05, 2.0), 0.35).set_ease(Tween.EASE_IN)
		tw2.tween_callback(wave.queue_free)
		pj.shake(0.3)
		_pulse(pj, host, wave.global_position, 9.0, 0.8)
		if is_instance_valid(trail):
			var tw3 := trail.create_tween()
			tw3.tween_method(func(v: float): _sp(trail, "i_t", v), 0.0, 1.0, 1.4)
			tw3.tween_callback(trail.queue_free)
		_spray(pj, host, wave.global_position + Vector3.UP * 2.0, 45, 9.0, 8.0, 0.3, 1.3))


# ================================================================== 2) Midori Uzu — Yeşil Girdap
## Hedefin altında dönen yeşil huni: içindekileri merkeze çeker, döndükçe aşındırır.
static func midori_uzu(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 22.0)
	var at := _spot(pj, c, tt, 9.0)
	pj.busy(c, 0.7)
	_face(c, at)
	pj.anim(c, "cast", 1.2)
	var host := _host(c)
	var m := _mult(c)
	var R := 10.0
	var root := Node3D.new()
	host.add_child(root)
	root.global_position = at + Vector3.UP * 0.08
	var f1 := _mi(_funnel_mesh(), _mat("ring"))
	var f2 := _mi(_funnel_mesh(), _mat("ring"))
	root.add_child(f1)
	root.add_child(f2)
	f1.scale = Vector3(R, 3.5, R)
	f2.scale = Vector3(R * 0.7, 2.6, R * 0.7)
	f2.position.y = 0.05
	f2.set_instance_shader_parameter("i_arms", 4.0)
	f2.set_instance_shader_parameter("i_spin", -1.4)
	var wall := _mi(_vortex_mesh(), _mat("water"))
	wall.set_instance_shader_parameter("i_flow", -1.8)
	wall.set_instance_shader_parameter("i_a", 0.8)
	root.add_child(wall)
	wall.scale = Vector3(R * 0.95, 4.5, R * 0.95)
	var wall2 := _mi(_vortex_mesh(), _mat("water"))
	wall2.set_instance_shader_parameter("i_flow", -2.6)
	wall2.set_instance_shader_parameter("i_a", 0.6)
	root.add_child(wall2)
	wall2.scale = Vector3(R * 0.5, 7.5, R * 0.5)
	root.scale = Vector3(0.1, 1.0, 0.1)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT)
	Sfx.play("water", at, 0.7, 0.9)
	var DUR := 4.2
	pj.every(DUR, 0.04, func(i, k):
		if not is_instance_valid(root):
			return
		_glide(f1, "rotation:y", f1.rotation.y - 0.16, 0.04)
		_glide(f2, "rotation:y", f2.rotation.y + 0.24, 0.04)
		_glide(wall, "rotation:y", wall.rotation.y - 0.2, 0.04)
		_glide(wall2, "rotation:y", wall2.rotation.y - 0.32, 0.04)
		_sp(wall, "i_t", maxf(0.0, (k - 0.85) / 0.15) * 0.9)
		_sp(wall2, "i_t", maxf(0.0, (k - 0.85) / 0.15) * 0.9)
		_sp(f1, "i_t", maxf(0.0, (k - 0.85) / 0.15) * 0.9)
		_sp(f2, "i_t", maxf(0.0, (k - 0.85) / 0.15) * 0.9)
		# çekim: merkeze doğru + teğet dönüş (dev gövdeler kıpırdamaz, yalnız aşınır)
		for e in pj.enemies_near(c, at, R):
			if _big(e):
				continue
			var to: Vector3 = at - e.global_position
			to.y = 0.0
			if to.length() < 0.6:
				continue
			var tan: Vector3 = to.normalized().cross(Vector3.UP)
			var np: Vector3 = e.global_position + to.normalized() * minf(to.length(), 0.22) + tan * 0.12
			e.global_position = Vector3(np.x, e.global_position.y, np.z)
		if i % 6 == 0:
			_wet(pj, pj.hit(c, at + Vector3.UP * 0.9, R, pj.inf(c, "suien_midori_uzu", 0.075 * m, {"knock": 0.0, "kind": "light", "element": "suiton"})), 3.0)
		if i % 4 == 0:
			var a := randf() * TAU
			_spray(pj, host, at + Vector3(cos(a), 0.0, sin(a)) * R * 0.9 + Vector3.UP * 3.5, 10, 1.5, 3.5, 0.22, 0.8, Vector3(-sin(a), 0, cos(a)) * 6.0), func():
		if not is_instance_valid(root):
			return
		var tw2 := root.create_tween()
		tw2.tween_property(root, "scale", Vector3(0.05, 1.0, 0.05), 0.3)
		tw2.tween_callback(root.queue_free))


# ================================================================== 3) Mikazuki Suijin — Hilal Su Bıçakları
## Sıkıştırılmış kutsal sudan üç hilal: kol savuruşuyla yelpaze gibi fırlar (gerçek mermi), çarpınca dağılır.
static func mikazuki_suijin(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 30.0)
	var fw: Vector3 = pj.fwd(c, tt)
	pj.busy(c, 0.55)
	_face(c, c.global_position + fw)
	pj.anim(c, "slash_c", 1.5)
	var host := _host(c)
	var m := _mult(c)
	for k in 5:
		pj.after(0.08 + k * 0.08, func():
			if not pj.live(c):
				return
			var dir: Vector3 = fw.rotated(Vector3.UP, (k - 2) * 0.14)
			if tt != null and pj.live(tt):
				var aim: Vector3 = (tt.global_position + Vector3.UP * 1.1) - (c.global_position + Vector3.UP * 1.3)
				dir = aim.normalized().rotated(Vector3.UP, (k - 2) * 0.1)
			var pr := Projectile.new()
			pr.shooter = c
			pr.vel = dir * 46.0
			pr.radius = 1.25
			pr.life = 1.1
			pr.info = pj.inf(c, "suien_mikazuki_suijin", 0.32 * m, {"knock": 7.0, "kind": "heavy", "element": "suiton", "dir": dir})
			var vis := _mi(_crescent_mesh(), _mat("water"))
			vis.set_instance_shader_parameter("i_flow", 2.5)
			pr.add_child(vis)
			var core := _mi(_crescent_mesh(), _mat("water"))
			core.scale = Vector3(0.85, 1.0, 0.85)
			core.set_instance_shader_parameter("i_a", 1.6)
			pr.add_child(core)
			var tick := [0]
			pr.on_tick = func(p, _dt):
				tick[0] += 1
				if tick[0] % 2 == 0 and is_instance_valid(p):
					_spray(pj, host, p.global_position + p.global_transform.basis.x * randf_range(-2.5, 2.5), 3, 0.8, 0.8, 0.14, 0.45)
			pr.on_hit = func(pos: Vector3, tgt: Node3D) -> void:
				_spray(pj, host, pos, 20, 5.5, 3.5, 0.2, 0.8, -dir * 3.0)
				_pulse(pj, host, pos, 3.0, 0.5, -dir)
				if tgt != null:
					pj.st(tgt, "wet", 4.0)
			host.add_child(pr)
			pr.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), c.global_position + Vector3.UP * 1.3 + dir * 0.9)
			Sfx.play("swing", c.global_position, 1.3, 0.6))


# ================================================================== 4) Wakimizu Hashira — Yükselen Pınarlar
## Yerden sırayla fışkıran yeşil su sütunları: önce zeminde halka (kaçma fırsatı), sonra sütun hedefi havaya atar.
static func wakimizu_hashira(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 22.0)
	var at := _spot(pj, c, tt, 10.0)
	pj.busy(c, 0.8)
	_face(c, at)
	pj.anim(c, "crouch", 1.3)
	var host := _host(c)
	var m := _mult(c)
	var spots: Array = [at]
	var a0 := randf() * TAU
	for k in 6:
		var a := a0 + k * TAU / 6.0
		spots.append(pj.gp(at + Vector3(cos(a), 0, sin(a)) * 5.0))
	for k in spots.size():
		var p: Vector3 = spots[k]
		pj.after(0.15 + k * 0.16, func():
			_pulse(pj, host, p, 3.2, 0.4)
			_spray(pj, host, p + Vector3.UP * 0.1, 4, 0.5, 1.5, 0.08, 0.4))
		pj.after(0.55 + k * 0.16, func():
			if not pj.live(c):
				return
			var col := _mi(_column_mesh(), _mat("water"))
			col.set_instance_shader_parameter("i_flow", -2.2)   # su yukarı akar
			host.add_child(col)
			col.global_position = p
			var CS := Vector3(1.9, 2.0, 1.9) if k == 0 else Vector3(1.6, 1.7, 1.6)
			col.scale = Vector3(CS.x, 0.05, CS.z)
			col.rotation.y = randf() * TAU
			var tw := col.create_tween()
			tw.tween_property(col, "scale", CS, 0.14).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.45)
			tw.tween_property(col, "scale", Vector3(CS.x * 1.4, 0.05, CS.z * 1.4), 0.35).set_ease(Tween.EASE_IN)
			tw.tween_callback(col.queue_free)
			pj.shake(0.12)
			_wet(pj, pj.hit(c, p + Vector3.UP * 2.0, 2.9, pj.inf(c, "suien_wakimizu_hashira", 0.3 * m, {"knock": 2.0, "launch": 13.0, "kind": "heavy", "element": "suiton", "hitstop": 0.05})))
			_spray(pj, host, p + Vector3.UP * 10.5, 24, 4.5, 3.0, 0.26, 1.4)
			_spray(pj, host, p + Vector3.UP * 0.3, 12, 4.0, 2.0, 0.2, 0.7)
			_light(host, p + Vector3.UP * 4.0, 2.5, 10.0, 0.6)
			Sfx.play("water", p, randf_range(1.0, 1.25), 0.7))


# ================================================================== 5) Kiyome no Ike — Arındıran Havuz
## Ayağının altında küçük kutsal havuz: içindeyken can + chakra yavaşça döner, yavaşlık / zehir / yanık / donma / çamur silinir.
## Müttefikler de yararlanır. (Rinne Tensei bedeli olan iyileşemez.)
static func kiyome_no_ike(pj: PathJutsu, c: Node3D, _t: Node3D) -> void:
	pj.busy(c, 0.6)
	pj.anim(c, "seal", 1.1)
	var host := _host(c)
	var at: Vector3 = pj.gp(c.global_position)
	var R := 5.5
	var pool := _mi(_disc_mesh(), _mat("ring"))
	pool.set_instance_shader_parameter("i_arms", 0.0)
	host.add_child(pool)
	pool.global_position = at + Vector3.UP * 0.05
	pool.scale = Vector3(0.1, 1.0, 0.1)
	var tw := pool.create_tween()
	tw.tween_property(pool, "scale", Vector3(R, 1.0, R), 0.4).set_ease(Tween.EASE_OUT)
	var rim := _mi(_vortex_mesh(), _mat("water"))
	rim.set_instance_shader_parameter("i_flow", -1.2)
	rim.set_instance_shader_parameter("i_a", 0.55)
	pool.add_child(rim)
	rim.scale = Vector3(1.0, 0.22, 1.0)
	# ortada kutsal pınar: ince, yükselip taşan su sütunu
	var spring := _mi(_column_mesh(), _mat("water"))
	spring.set_instance_shader_parameter("i_flow", -2.0)
	host.add_child(spring)
	spring.global_position = at
	spring.scale = Vector3(0.45, 0.05, 0.45)
	var tws := spring.create_tween()
	tws.tween_property(spring, "scale", Vector3(0.45, 0.7, 0.45), 0.5).set_ease(Tween.EASE_OUT)
	Sfx.play("water", at, 1.2, 0.6)
	_light(host, at + Vector3.UP * 1.5, 2.2, 9.0, 7.0)
	var DUR := 7.0
	pj.every(DUR, 0.25, func(i, k):
		if not is_instance_valid(pool):
			return
		_sp(pool, "i_t", maxf(0.0, (k - 0.88) / 0.12) * 0.95)
		# kabarcıklar: dipten yükselen damlalar (yerçekimine karşı yavaş)
		var a := randf() * TAU
		_spray(pj, host, at + Vector3(cos(a), 0.05, sin(a)) * randf_range(0.3, R * 0.8), 3, 0.2, 3.0, 0.08, 0.45)
		_sp(rim, "i_t", maxf(0.0, (k - 0.88) / 0.12) * 0.95)
		_sp(spring, "i_t", maxf(0.0, (k - 0.88) / 0.12) * 0.95)
		_glide(rim, "rotation:y", rim.rotation.y + 0.1, 0.25)
		if i % 2 == 0:
			_spray(pj, host, at + Vector3.UP * 3.9, 8, 1.6, 1.5, 0.16, 0.9)
		if i % 2 != 0:
			return
		for f in c.get_tree().get_nodes_in_group("fighters"):
			if not pj.live(f) or (f != c and Combat.hostile(c, f)) or f.global_position.distance_to(at) > R + 0.4:
				continue
			for s in ["slow", "poison", "burn", "chilled", "mud"]:
				if f.get("statuses") is Dictionary:
					f.statuses.erase(s)
			if not ((f is Player and Buffs.has("rinne_bedel")) or f.has_meta("rinne_bedel")):
				f.hp = minf(f.max_hp, f.hp + f.max_hp * 0.025)
			if f.get("chakra") != null and f.get("max_chakra") != null:
				f.chakra = minf(f.max_chakra, f.chakra + f.max_chakra * 0.03)
			if i % 4 == 0:
				Combat.popup_text(f.global_position + Vector3.UP * 2.3, LazyFx.g("Lang").t("Arınma"), JADE_LIGHT), func():
		if not is_instance_valid(pool):
			return
		var tw2 := pool.create_tween()
		tw2.tween_property(pool, "scale", Vector3(0.05, 1.0, 0.05), 0.4)
		tw2.tween_callback(pool.queue_free)
		if is_instance_valid(spring):
			spring.queue_free())


# ================================================================== 6) Ryokuu — Yeşil Yağmur
## Hedef alana süreklı yeşil yağmur: içindekiler aşınır, ıslanır, görüşü bulanır (NPC hedefini kaybeder, oyuncunun ekranı yeşil perdeyle kapanır).
static func ryokuu(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 28.0)
	var at := _spot(pj, c, tt, 12.0)
	pj.busy(c, 0.8)
	_face(c, at)
	pj.anim(c, "cast", 1.0)
	var host := _host(c)
	var m := _mult(c)
	var R := 14.0
	var DUR := 7.0
	var floor_mi := _mi(_disc_mesh(), _mat("rainpool"))
	# zemin: UV'si kare olsun diye dörtgen
	var q := QuadMesh.new()
	q.size = Vector2(R * 2.0, R * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	floor_mi.mesh = q
	host.add_child(floor_mi)
	floor_mi.global_position = at + Vector3.UP * 0.07
	# yağmur: 180 dikey çizgi, tepeden düşer, döngüde
	var N := 420
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sq := QuadMesh.new()
	sq.size = Vector2(0.07, 1.8)
	mm.mesh = sq
	mm.instance_count = N
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat("streak")
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mmi)
	mmi.global_position = at
	mmi.custom_aabb = AABB(Vector3(-R, -2, -R), Vector3(R * 2, 24, R * 2))
	var drops := []
	for i in N:
		var a := randf() * TAU
		var r := sqrt(randf()) * R
		drops.append(Vector3(cos(a) * r, randf_range(0.0, 19.0), sin(a) * r))
	var cloud := _mi(_disc_mesh(), _mat("ring"))
	cloud.set_instance_shader_parameter("i_arms", 5.0)
	cloud.set_instance_shader_parameter("i_spin", 0.6)
	host.add_child(cloud)
	cloud.global_position = at + Vector3.UP * 19.0
	cloud.scale = Vector3(R * 1.15, 1.0, R * 1.15)
	var cloud2 := _mi(_funnel_mesh(), _mat("ring"))
	cloud2.set_instance_shader_parameter("i_arms", 3.0)
	cloud2.set_instance_shader_parameter("i_spin", -0.8)
	host.add_child(cloud2)
	cloud2.global_position = at + Vector3.UP * 18.8
	cloud2.scale = Vector3(R * 0.9, -4.0, R * 0.9)   # ters huni: buluttan aşağı sarkan su
	Sfx.play("water", at, 0.6, 0.8)
	# oyuncunun görüşü (oyuncuya düşman biri atınca)
	var veil := {"layer": null, "rect": null, "k": 0.0}
	pj.every(DUR, 0.033, func(i, k):
		if not is_instance_valid(mmi):
			return
		var fade: float = minf(1.0, k * 8.0) * (1.0 - smoothstep(0.85, 1.0, k))
		_sp(floor_mi, "i_t", k)
		if is_instance_valid(cloud):
			_glide(cloud, "rotation:y", cloud.rotation.y + 0.01, 0.033)
			_glide(cloud2, "rotation:y", cloud2.rotation.y - 0.015, 0.033)
			_sp(cloud, "i_t", maxf(0.0, (k - 0.85) / 0.15) * 0.95)
			_sp(cloud2, "i_t", maxf(0.0, (k - 0.85) / 0.15) * 0.95)
		for j in N:
			var d: Vector3 = drops[j]
			d.y -= 22.0 * 0.033
			if d.y < 0.0:
				if randf() < 0.25:
					_pulse(pj, host, at + Vector3(d.x, 0.0, d.z), 0.35, 0.3)
				d.y += 19.0
			drops[j] = d
			mm.set_instance_transform(j, Transform3D(Basis(), d))
			mm.set_instance_color(j, Color(1, 1, 1, fade))
		# görüş perdesi
		var pl = Game.player
		var inside: bool = pl != null and is_instance_valid(pl) and pl != c and Combat.hostile(c, pl) and Vector2(pl.global_position.x - at.x, pl.global_position.z - at.z).length() < R
		veil["k"] = move_toward(float(veil["k"]), (0.85 * fade) if inside else 0.0, 0.05)
		if float(veil["k"]) > 0.01 and veil["layer"] == null:
			var cl := CanvasLayer.new()
			cl.layer = 3
			host.add_child(cl)
			var rect := ColorRect.new()
			rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sm := ShaderMaterial.new()
			var sh := Shader.new()
			sh.code = VEIL
			sm.shader = sh
			rect.material = sm
			cl.add_child(rect)
			veil["layer"] = cl
			veil["rect"] = rect
		if veil["rect"] != null and is_instance_valid(veil["rect"]):
			(veil["rect"].material as ShaderMaterial).set_shader_parameter("k", float(veil["k"]))
		if i % 15 == 0:
			var hits: Array = pj.hit(c, at + Vector3.UP * 1.0, R, pj.inf(c, "suien_ryokuu", 0.045 * m, {"knock": 0.0, "kind": "light", "element": "suiton"}))
			_wet(pj, hits, 3.0)
			for e in hits:
				if e is Enemy and randf() < 0.4:
					e.lose_target(0.8)   # yağmur perdesinde hedefi kaybeder
		, func():
		if is_instance_valid(mmi):
			mmi.queue_free()
		if is_instance_valid(floor_mi):
			floor_mi.queue_free()
		if is_instance_valid(cloud):
			cloud.queue_free()
			cloud2.queue_free()
		if veil["layer"] != null and is_instance_valid(veil["layer"]):
			veil["layer"].queue_free())


# ================================================================== 7) Ryūsō — Akıntı Atılışı
## Ayağının altından fışkıran su seli seni ileri fırlatır: yaklaşma ya da kaçış. Yoldakiler savrulur; atılış boyunca kaçış çerçevesi.
static func ryuso(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 16.0)
	var fw: Vector3 = pj.fwd(c, tt)
	var dist := 18.0
	if tt != null and pj.live(tt):
		dist = clampf(Vector2(tt.global_position.x - c.global_position.x, tt.global_position.z - c.global_position.z).length() - 1.4, 2.0, 20.0)
	pj.busy(c, 0.45)
	_face(c, c.global_position + fw)
	pj.anim(c, "dash", 1.6)
	var host := _host(c)
	var m := _mult(c)
	if "evade_t" in c:
		c.evade_t = maxf(float(c.evade_t), 0.36)
	var start: Vector3 = c.global_position
	var wake := _mi(_surf("wake", 4, 16, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * (3.2 - v * 1.2), sin(u * PI) * 0.6 * (1.0 - v * 0.5), -v)), _mat("water"))
	wake.set_instance_shader_parameter("i_flow", 3.0)
	var rider := _mi(_wave_mesh(), _mat("water"))   # seni taşıyan dalga: hemen arkanda kabaran sırt
	rider.set_instance_shader_parameter("i_flow", 2.2)
	host.add_child(rider)
	rider.scale = Vector3(0.55, 0.7, 0.5)
	host.add_child(wake)
	wake.global_transform = Transform3D(Basis.looking_at(fw, Vector3.UP), pj.gp(start) + Vector3.UP * 0.05)
	wake.scale = Vector3(1, 1, 0.1)
	Sfx.play("water", start, 1.3, 0.8)
	_spray(pj, host, start, 14, 3.0, 3.0, 0.13, 0.7, -fw * 3.0)
	var done: Array = []
	pj.every(0.32, 0.02, func(i, k):
		if not pj.live(c):
			return
		var p: Vector3 = start + fw * dist * k
		var g: Vector3 = pj.gp(p)
		c.global_position = Vector3(p.x, maxf(g.y, c.global_position.y - 0.4), p.z)
		if is_instance_valid(wake):
			wake.scale = Vector3(1, 1, maxf(0.1, dist * k))
		if is_instance_valid(rider):
			rider.global_transform = Transform3D(Basis.looking_at(fw, Vector3.UP).scaled(Vector3(0.55, 0.7, 0.5)), pj.gp(c.global_position - fw * 1.6))
		var hits: Array = pj.hit(c, c.global_position + Vector3.UP * 1.0 + fw * 0.6, 1.6, pj.inf(c, "suien_ryuso", 0.4 * m, {"knock": 11.0, "launch": 3.0, "kind": "heavy", "element": "suiton", "dir": fw}), done)
		done.append_array(hits)
		_wet(pj, hits)
		if i % 2 == 0:
			_spray(pj, host, c.global_position + Vector3.UP * 0.4 - fw * 1.0, 8, 2.5, 3.5, 0.18, 0.6, -fw * 3.0), func():
		if is_instance_valid(rider):
			var trd := rider.create_tween()
			trd.tween_property(rider, "scale", Vector3(0.9, 0.05, 0.7), 0.3)
			trd.tween_callback(rider.queue_free)
			_spray(pj, host, rider.global_position + Vector3.UP, 20, 4.0, 4.0, 0.22, 0.9)
		if is_instance_valid(wake):
			var tw := wake.create_tween()
			tw.tween_method(func(v: float): _sp(wake, "i_t", v), 0.0, 1.0, 0.6)
			tw.tween_callback(wake.queue_free))


# ================================================================== 8) Shugo Izumi — Koruyucu Pınar
## Çevrende akan su kubbesi: içeri giren küçük mermileri (kunai, shuriken, ufak jutsu) yutar. Hasarı AZALTMAZ; yakın dövüş ve
## büyük teknikler (dev top, ışın) geçer. Kubbe seninle yürür.
static func shugo_izumi(pj: PathJutsu, c: Node3D, _t: Node3D) -> void:
	pj.busy(c, 0.5)
	pj.anim(c, "seal", 1.2)
	var host := _host(c)
	var R := 4.6
	var dome := _mi(_dome_mesh(), _mat("water"))
	dome.set_instance_shader_parameter("i_flow", -0.8)   # tepeden aşağı akan su
	dome.set_instance_shader_parameter("i_a", 0.75)
	host.add_child(dome)
	dome.global_position = pj.gp(c.global_position)
	dome.scale = Vector3(R, 0.1, R)
	var tw := dome.create_tween()
	tw.tween_property(dome, "scale", Vector3(R, R * 0.95, R), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var shell := _mi(_dome_mesh(), _mat("water"))   # dış kabuk: ters akan ikinci katman (kalın, katmanlı su)
	shell.set_instance_shader_parameter("i_flow", 1.1)
	shell.set_instance_shader_parameter("i_a", 0.45)
	dome.add_child(shell)
	shell.scale = Vector3.ONE * 1.08
	var base := _mi(_vortex_mesh(), _mat("water"))   # dipte dönen su halkası
	base.set_instance_shader_parameter("i_flow", -2.0)
	dome.add_child(base)
	base.scale = Vector3(1.05, 0.12, 1.05)
	Sfx.play("water", c.global_position, 0.9, 0.7)
	var blocked := [0]
	_follow(pj, c, dome, Vector3.ZERO, 5.3)
	pj.every(5.0, 0.03, func(i, k):
		if not is_instance_valid(dome) or not pj.live(c):
			return
		_sp(dome, "i_t", maxf(0.0, (k - 0.9) / 0.1) * 0.95)
		_sp(shell, "i_t", maxf(0.0, (k - 0.9) / 0.1) * 0.95)
		_sp(base, "i_t", maxf(0.0, (k - 0.9) / 0.1) * 0.95)
		_glide(base, "rotation:y", base.rotation.y + 0.12, 0.03)
		if i % 8 == 0:
			_spray(pj, host, dome.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * R + Vector3.UP * 0.2, 3, 0.6, 1.0, 0.09, 0.4)
		var cen: Vector3 = dome.global_position + Vector3.UP * 0.6
		for pr in c.get_tree().get_nodes_in_group("projectiles"):
			if not is_instance_valid(pr) or pr.dead or not pr.blockable or pr.radius >= 1.3:
				continue
			if pr.shooter == null or not is_instance_valid(pr.shooter) or not Combat.hostile(c, pr.shooter):
				continue
			var d: Vector3 = pr.global_position - cen
			if d.length() > R + pr.radius:
				continue
			var hit_at: Vector3 = cen + d.normalized() * R
			_pulse(pj, host, hit_at, 1.1, 0.35, d.normalized())
			_spray(pj, host, hit_at, 6, 1.5, 1.0, 0.1, 0.5, d.normalized() * 1.5)
			pr.apply_clash(false, 0.0)   # su yuttu: mermi patlamadan söner
			blocked[0] += 1
			Sfx.play("water", hit_at, 1.5, 0.4), func():
		if is_instance_valid(dome):
			var tw2 := dome.create_tween()
			tw2.tween_property(dome, "scale", Vector3(R * 1.15, 0.05, R * 1.15), 0.35).set_ease(Tween.EASE_IN)
			tw2.tween_callback(dome.queue_free)
			_spray(pj, host, dome.global_position + Vector3.UP * 1.5, 24, 3.5, 1.0, 0.13, 0.8))


# ================================================================== 9) Chakra Junkan — Akan Döngü
## Kutsal su chakra yollarında döner: 12 sn chakra hızla dolar, Suien teknikleri %30 güçlenir. Bedenin çevresinde dönen su şeritleri.
static func chakra_junkan(pj: PathJutsu, c: Node3D, _t: Node3D) -> void:
	pj.busy(c, 0.6)
	pj.anim(c, "power", 1.1)
	var host := _host(c)
	var DUR := 12.0
	c.set_meta("suien_junkan_until", Game.now() + DUR)
	var root := Node3D.new()
	host.add_child(root)
	var bands: Array = []
	for k in 3:
		var h := _mi(_helix_mesh(), _mat("water"))
		h.set_instance_shader_parameter("i_flow", 2.0 + k * 0.6)
		h.set_instance_shader_parameter("i_a", 0.9)
		h.rotation.y = k * TAU / 3.0
		h.scale = Vector3(1.9, 1.6, 1.9) * (1.0 - k * 0.12)
		root.add_child(h)
		bands.append(h)
	var aura := _mi(_vortex_mesh(), _mat("water"))   # bedenden yükselen burgulu su sütunu
	aura.set_instance_shader_parameter("i_flow", -2.6)
	aura.set_instance_shader_parameter("i_a", 0.5)
	root.add_child(aura)
	aura.scale = Vector3(1.5, 4.2, 1.5)
	bands.append(aura)
	Combat.popup_text(c.global_position + Vector3.UP * 2.4, LazyFx.g("Lang").t("Chakra Junkan"), JADE_LIGHT)
	_light(host, c.global_position + Vector3.UP * 1.5, 3.0, 10.0, 1.5)
	_spray(pj, host, c.global_position + Vector3.UP * 0.2, 30, 5.0, 6.0, 0.22, 1.1)
	Sfx.play("charge", c.global_position, 1.1, 0.6)
	_follow(pj, c, root, Vector3.UP * 0.1, DUR + 0.3)
	pj.every(DUR, 0.03, func(i, k):
		if not is_instance_valid(root) or not pj.live(c):
			return
		for j in bands.size():
			_glide(bands[j], "rotation:y", bands[j].rotation.y + 0.09 * (1.0 if j % 2 == 0 else -1.0), 0.03)
			_sp(bands[j], "i_t", maxf(0.0, (k - 0.92) / 0.08) * 0.95)
		if i % 8 == 0 and c.get("chakra") != null and c.get("max_chakra") != null:
			c.chakra = minf(c.max_chakra, c.chakra + c.max_chakra * 0.02)   # ~2.5%/sn
		if i % 20 == 0:
			_spray(pj, host, c.global_position + Vector3.UP * 1.9, 3, 0.8, 0.5, 0.08, 0.5), func():
		if is_instance_valid(root):
			root.queue_free())


# ================================================================== 10) Eiyū no Hana — Kahramanın Çiçeği
## Kahraman Suyu'ndan dev nilüfer: yerden tomurcuk yükselir, açılır ve patlar — alan hasarı + kısa sersemletme.
## Kahraman Suyu içmişken (Eiyū no Mizu) nilüfer daha büyük, patlama daha güçlü (Suien kanonda bu suyla dövüştü).
static func eiyu_no_hana(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 22.0)
	var at := _spot(pj, c, tt, 10.0)
	pj.busy(c, 1.3)
	_face(c, at)
	pj.anim(c, "seal", 0.9)
	var host := _host(c)
	var m := _mult(c)
	var hero: bool = (c is Player and Buffs.has("eiyu_mizu")) or (c.get("buffs") is Dictionary and c.buffs.has("eiyu_mizu"))
	var S := 3.7 if hero else 2.9
	if hero:
		m *= 1.5
		Combat.popup_text(c.global_position + Vector3.UP * 2.5, LazyFx.g("Lang").t("Kahraman Suyu"), JADE_LIGHT)
	var root := Node3D.new()
	host.add_child(root)
	root.global_position = at
	root.scale = Vector3.ONE * S
	var petals: Array = []
	for ring in 3:
		var n: int = [14, 10, 16][ring]
		for k in n:
			var pivot := Node3D.new()
			root.add_child(pivot)
			pivot.rotation.y = k * TAU / n + ring * 0.2 + (0.1 if ring == 2 else 0.0)
			var pm := _mi(_petal_mesh(), _mat("water"))
			pm.set_instance_shader_parameter("i_flow", -1.2)
			pivot.add_child(pm)
			pm.scale = Vector3.ONE * [1.3, 0.9, 1.75][ring]
			pm.rotation.x = [1.15, 1.3, 0.9][ring]   # en dış halka: yere yayılan geniş taban yaprakları   # tomurcuk: yapraklar dike yakın, uçları hafif açık
			petals.append([pm, ring])
	var stem := _mi(_vortex_mesh(), _mat("water"))
	stem.set_instance_shader_parameter("i_flow", -2.4)
	root.add_child(stem)
	stem.scale = Vector3(1.1, 1.6, 1.1)
	root.scale = Vector3(S, 0.05, S)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE * S, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse(pj, host, at, 7.0 * S, 0.6)
	Sfx.play("water", at, 0.6, 1.0)
	# açılış (0.6 - 0.95 sn)
	pj.after(0.6, func():
		for pp in petals:
			if is_instance_valid(pp[0]):
				var t2 := (pp[0] as Node3D).create_tween()
				t2.tween_property(pp[0], "rotation:x", [0.3, 0.75, -0.08][int(pp[1])], 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_light(host, at + Vector3.UP * 2.5, 3.5, 14.0, 1.3))
	# patlama (0.95 sn)
	pj.after(0.95, func():
		if not pj.live(c):
			return
		var R := 13.0 if hero else 10.0   # görünüş büyük, isabet alanı ayrı (denge)
		var hits: Array = pj.hit(c, at + Vector3.UP * 1.2, R, pj.inf(c, "suien_eiyu_no_hana", 1.25 * m, {"knock": 22.0, "launch": 10.0, "kind": "heavy", "element": "suiton", "hitstop": 0.12}))
		_wet(pj, hits, 6.0)
		for e in hits:
			pj.st(e, "stun", 0.6 if _big(e) else 1.2)
		pj.shake(0.45)
		var gey := _mi(_column_mesh(), _mat("water"))
		gey.set_instance_shader_parameter("i_flow", -3.0)
		host.add_child(gey)
		gey.global_position = at
		gey.scale = Vector3(1.6 * S, 0.05, 1.6 * S)
		var tg := gey.create_tween()
		tg.tween_property(gey, "scale", Vector3(1.6 * S, 2.6 * S, 1.6 * S), 0.18).set_ease(Tween.EASE_OUT)
		tg.tween_interval(0.25)
		tg.tween_property(gey, "scale", Vector3(2.6 * S, 0.05, 2.6 * S), 0.7).set_ease(Tween.EASE_IN)
		tg.tween_callback(gey.queue_free)
		_spray(pj, host, at + Vector3.UP * 13.0 * S, 70, 11.0, 5.0, 0.36, 1.8)
		_spray(pj, host, at + Vector3.UP * 0.8, 50, 15.0, 3.0, 0.28, 1.1)
		pj.after(0.25, func(): _pulse(pj, host, at, R * 1.4, 0.9))
		_pulse(pj, host, at, R * 1.1, 0.7)
		Sfx.play("boom", at, 0.8, 0.8)
		Sfx.play("water", at, 0.7, 1.0)
		for pp in petals:
			if is_instance_valid(pp[0]):
				var t3 := (pp[0] as Node3D).create_tween()
				t3.tween_property(pp[0], "rotation:x", -0.35, 0.5).set_ease(Tween.EASE_IN)
				t3.parallel().tween_method(func(v: float): _sp(pp[0], "i_t", v), 0.0, 1.0, 0.8))
	pj.after(2.0, func():
		if is_instance_valid(root):
			root.queue_free())

# ================================================================== 11) S RÜTBE — Seisui Ryūjin no Taki (Kutsal Su Ejder Tanrısı Şelalesi)
## Gökten hedefin üstüne ışıyan kutsal su şelalesi iner, yerde parlayan havuz açılır; havuzdan iki dev su ejderi
## birbirine sarılarak göğe yükselir, tepede buluşur ve alanın ortasına çakılır. Bedel (Kahraman Suyu gibi):
## kullanan canının bir kısmını verir. Kahraman Suyu içmişken daha geniş ve güçlü.
const RJ_SEG := 18
const RJ_H := 24.0
const RJ_R := 7.0
static func _rj_path(s: float, a0: float) -> Vector3:
	var a := a0 + s * TAU * 2.25
	var r := RJ_R * (1.0 - 0.35 * s)
	return Vector3(cos(a) * r, s * RJ_H + sin(s * 9.0) * 0.6, sin(a) * r)


## Ejder gövde parçası: yol üzerindeki [s0, s1] aralığını saran, uca doğru incelen tüp
static func _rj_seg_mesh(k: int, a0: float) -> ArrayMesh:
	var s0 := float(k) / RJ_SEG
	var s1 := float(k + 1) / RJ_SEG
	return _surf("rj_%d_%d" % [k, int(a0 * 100.0)], 14, 6, func(u: float, v: float) -> Vector3:
		var s := lerpf(s0, s1, v)
		var p := _rj_path(s, a0)
		var tn := (_rj_path(s + 0.01, a0) - _rj_path(s - 0.01, a0)).normalized()
		var sd := tn.cross(Vector3.UP).normalized()
		var up := sd.cross(tn).normalized()
		var rad := lerpf(1.7, 0.55, s) * (1.0 + 0.12 * sin(s * 60.0))   # pul sırtı dalgası
		var ang := u * TAU
		return p + (sd * cos(ang) + up * sin(ang)) * rad)


static func seisui_ryujin(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 30.0)
	var at := _spot(pj, c, tt, 14.0)
	pj.busy(c, 2.4)
	_face(c, at)
	pj.anim(c, "seal", 2.2)
	var host := _host(c)
	var m := _mult(c)
	var hero := m > 1.0
	var S := 1.3 if hero else 1.0
	# bedel: kutsal suyun gücü bedenden ödenir (öldürmez)
	if c.get("hp") != null and c.get("max_hp") != null:
		c.hp = maxf(1.0, c.hp - c.max_hp * 0.1)
	var root := Node3D.new()
	host.add_child(root)
	root.global_position = at
	root.scale = Vector3.ONE * S
	# 1) gökten inen şelale (0 - 0.7 sn)
	var fall := _mi(_column_mesh(), _mat("water"))
	fall.set_instance_shader_parameter("i_flow", 3.5)
	root.add_child(fall)
	fall.position = Vector3.UP * 45.0
	fall.scale = Vector3(3.2, -0.05, 3.2)
	var tf := fall.create_tween()
	tf.tween_property(fall, "scale", Vector3(3.2, -8.0, 3.2), 0.6).set_ease(Tween.EASE_IN)
	var fall2 := _mi(_column_mesh(), _mat("water"))
	fall2.set_instance_shader_parameter("i_flow", 5.0)
	fall2.set_instance_shader_parameter("i_a", 0.55)
	root.add_child(fall2)
	fall2.position = Vector3.UP * 45.0
	fall2.scale = Vector3(1.6, -0.05, 1.6)
	var tf2 := fall2.create_tween()
	tf2.tween_property(fall2, "scale", Vector3(1.6, -8.0, 1.6), 0.5).set_ease(Tween.EASE_IN)
	Sfx.play("water", at, 0.5, 1.0)
	_light(host, at + Vector3.UP * 6.0, 5.0, 30.0, 3.2)
	pj.shake(0.15)
	# yerde parlayan kutsal havuz
	var pool := _mi(_disc_mesh(), _mat("ring"))
	pool.set_instance_shader_parameter("i_arms", 4.0)
	pool.set_instance_shader_parameter("i_spin", 1.6)
	root.add_child(pool)
	pool.position = Vector3.UP * 0.08
	pool.scale = Vector3(0.1, 1.0, 0.1)
	pj.after(0.55, func():
		if not is_instance_valid(pool):
			return
		var tp := pool.create_tween()
		tp.tween_property(pool, "scale", Vector3(13.0, 1.0, 13.0), 0.4).set_ease(Tween.EASE_OUT)
		_pulse(pj, host, at, 16.0 * S, 0.7)
		_spray(pj, host, at + Vector3.UP * 0.5, 60, 14.0, 6.0, 0.3, 1.2)
		pj.shake(0.3)
		var hits: Array = pj.hit(c, at + Vector3.UP * 1.5, 11.0 * S, pj.inf(c, "seisui_ryujin_no_taki", 0.5 * m, {"knock": 0.0, "kind": "heavy", "element": "suiton"}))
		_wet(pj, hits, 8.0)
		for e in hits:
			pj.st(e, "slow", 2.5))
	# 2) iki ejder havuzdan sarmal çizerek yükselir (0.75 - 2.05 sn)
	var dragons: Array = []
	for d in 2:
		var a0 := d * PI
		var segs: Array = []
		for k in RJ_SEG:
			var sg := _mi(_rj_seg_mesh(k, a0), _mat("water"))
			sg.set_instance_shader_parameter("i_flow", -3.0)
			sg.visible = false
			root.add_child(sg)
			segs.append(sg)
		var head := Node3D.new()
		root.add_child(head)
		head.visible = false
		var hm := _mi(_dragon_mesh(), _mat("water"))
		hm.set_instance_shader_parameter("i_flow", -2.0)
		head.add_child(hm)
		hm.scale = Vector3.ONE * 1.35
		for sx in [-1.0, 1.0]:
			var hn := _mi(_horn_mesh(), _mat("water"))
			head.add_child(hn)
			hn.position = Vector3(0.8 * sx, 1.0, -1.0)
			hn.rotation = Vector3(-0.2, 0.0, -0.35 * sx)
			hn.scale = Vector3.ONE * 1.3
		dragons.append([segs, head, a0])
	var rise := func(s: float) -> void:
		for dr in dragons:
			var segs: Array = dr[0]
			var head: Node3D = dr[1]
			if not is_instance_valid(head):
				return
			var a0: float = dr[2]
			for k in segs.size():
				if is_instance_valid(segs[k]):
					segs[k].visible = float(k) / RJ_SEG < s
			head.visible = true
			var p := _rj_path(s, a0)
			var tn := (_rj_path(minf(1.0, s + 0.02), a0) - _rj_path(maxf(0.0, s - 0.02), a0)).normalized()
			head.transform = Transform3D(Basis.looking_at(tn, Vector3.UP if absf(tn.y) < 0.98 else Vector3.FORWARD), p)
	pj.after(0.75, func():
		if not is_instance_valid(root):
			return
		Sfx.play("water", at, 0.6, 1.0)
		root.create_tween().tween_method(rise, 0.02, 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	pj.every(1.3, 0.1, func(i, _k):
		if not is_instance_valid(root) or i == 0:
			return
		for dr in dragons:
			var head: Node3D = dr[1]
			if is_instance_valid(head) and head.visible:
				_spray(pj, host, head.global_position, 8, 3.5, 2.0, 0.3, 0.8))
	# 3) tepede buluşup ortaya çakılış (2.1 - 2.55 sn)
	pj.after(2.1, func():
		if not is_instance_valid(root):
			return
		Sfx.play("charge", at, 0.6, 0.8)
		for dr in dragons:
			var head: Node3D = dr[1]
			if not is_instance_valid(head):
				continue
			var p0 := head.position
			var dive := head.create_tween()
			dive.tween_property(head, "position", Vector3(0, RJ_H + 6.0, 0), 0.2).set_ease(Tween.EASE_OUT)
			dive.parallel().tween_property(head, "rotation:x", PI * 0.5, 0.2)
			dive.tween_property(head, "position", Vector3(0, 0.5, 0), 0.25).set_ease(Tween.EASE_IN)
			var segs: Array = dr[0]
			for sg in segs:
				if is_instance_valid(sg):
					var ts := (sg as Node3D).create_tween()
					ts.tween_interval(0.2)
					ts.tween_method(func(v: float): _sp(sg, "i_t", v), 0.0, 1.0, 0.45))
	pj.after(2.55, func():
		if not pj.live(c):
			return
		var R := 14.0 * S
		var hits: Array = pj.hit(c, at + Vector3.UP * 2.0, R, pj.inf(c, "seisui_ryujin_no_taki", 2.3 * m, {"knock": 26.0, "launch": 14.0, "kind": "heavy", "element": "suiton", "hitstop": 0.16}))
		_wet(pj, hits, 8.0)
		for e in hits:
			pj.st(e, "stun", 0.8 if _big(e) else 1.6)
		pj.shake(0.7)
		Sfx.play("boom", at, 0.6, 1.0)
		Sfx.play("water", at, 0.5, 1.0)
		_light(host, at + Vector3.UP * 4.0, 9.0, 40.0, 0.8)
		_pulse(pj, host, at, R * 1.3, 0.9)
		pj.after(0.15, func(): _pulse(pj, host, at, R * 1.8, 1.1))
		_spray(pj, host, at + Vector3.UP * 2.0, 120, 18.0, 16.0, 0.45, 2.0)
		_spray(pj, host, at + Vector3.UP * 0.5, 70, 24.0, 4.0, 0.35, 1.3)
		var gey := _mi(_column_mesh(), _mat("water"))
		gey.set_instance_shader_parameter("i_flow", -4.0)
		host.add_child(gey)
		gey.global_position = at
		gey.scale = Vector3(5.0 * S, 0.05, 5.0 * S)
		var tg := gey.create_tween()
		tg.tween_property(gey, "scale", Vector3(5.0 * S, 6.0 * S, 5.0 * S), 0.2).set_ease(Tween.EASE_OUT)
		tg.tween_interval(0.3)
		tg.tween_property(gey, "scale", Vector3(8.0 * S, 0.05, 8.0 * S), 0.8).set_ease(Tween.EASE_IN)
		tg.tween_callback(gey.queue_free)
		for n in [fall, fall2]:
			if is_instance_valid(n):
				var tq := (n as Node3D).create_tween()
				tq.tween_method(func(v: float): _sp(n, "i_t", v), 0.0, 1.0, 0.5)
		for dr in dragons:
			if is_instance_valid(dr[1]):
				(dr[1] as Node3D).visible = false)
	pj.after(3.6, func():
		if is_instance_valid(root):
			root.queue_free())
