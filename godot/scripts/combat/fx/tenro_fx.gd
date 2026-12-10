class_name TenroFX
extends RefCounted
## Katon: Tenrō (火遁・天牢, "Heavenly Prison"). Kaynak: Narutopedia "Fire Release: Heavenly Prison" + refs/tenro/Tenrou1-2.png
## (Naruto the Movie: Blood Prison; Mui'nin klanının hiden'i, Hōzuki-jō efendisi). Kanon işleyiş:
##  · yakın menzil: kullanıcı avucunu hedefin göğsüne bastırır; temasta kızıl-turuncu alev çiçeği (ref 1)
##  · hedefe bir formül damgalanır, bedene yayılır (ref 2: omuzlardan çapraz inen iki koyu bordo bant, üstünde mühür yazısı çizgileri)
##  · damgalı chakra yoğuramaz, teknik kullanamaz; chakrası yavaş ama sürekli emilir
##  · kullanıcıdan belli bir yarıçapın dışına çıkan içeriden alev alır; kullanıcı da damgayı istediği an tutuşturabilir
##  · chakrası çok yüksek olanlar (Sennin modu) mühürle yine de kısmen çalışır: süre kısalır, Sennin modunda menzil yakmaz
## Görsel bu dosyada sıfırdan (kendi gölgelendiricileri): alev çiçeği, yayılan çapraz bantlar, içten yanma. Ortak efekt yok.
## AI eşitliği: aynı işlev oyuncu ve NPC için (Tenrō-shū bunu kaçaklara vurur; oyuncu öğrenirse NPC'ye de aynısı).

const REACH := 7.0       # avuç ulaşımı (öncesinde kısa atılma)
const DUR := 22.0        # damga süresi
const RADIUS := 38.0     # kullanıcıdan bu kadar uzaklaşan yanar
const DRAIN := 0.035     # chakra emişi (en çok chakranın oranı / sn)
const BAND := Color(0.36, 0.08, 0.16)

static var _flower_mat: ShaderMaterial = null
static var _band_mat: ShaderMaterial = null
static var _burst_mat: ShaderMaterial = null

const FLOWER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float i_t = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	// sivri alev yaprakları: dışa doğru düzensiz uzunlukta, uçları turuncu, merkez beyaz-sıcak
	float petals = 7.0;
	float k = fract(a / 6.2831 * petals);
	float id = floor(a / 6.2831 * petals + 7.0);
	float len = mix(0.55, 1.0, h(vec2(id, 3.1))) * clamp(i_t * 2.2, 0.0, 1.0);
	float w = 1.0 - abs(k - 0.5) * 2.0;
	float petal = smoothstep(0.0, 0.25, w * (1.0 - r / max(len, 0.01)));
	float core = smoothstep(0.32, 0.0, r);
	vec3 hot = vec3(1.0, 0.95, 0.85);
	vec3 orange = vec3(1.0, 0.45, 0.08);
	vec3 red = vec3(0.75, 0.05, 0.05);
	vec3 col = mix(red, orange, smoothstep(0.9, 0.3, r));
	col = mix(col, hot, core);
	float fade = 1.0 - smoothstep(0.55, 1.0, i_t);
	ALBEDO = col;
	ALPHA = clamp(petal + core, 0.0, 1.0) * fade;
}
"""

## Damga bandı: koyu bordo şerit, üstünde enine mühür yazısı çizgileri (ref 2); uçtan uca "yayılma" i_grow ile
const BAND_SH := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
instance uniform float i_grow = 0.0;
instance uniform float i_glow = 0.0;
uniform vec3 band_col = vec3(0.26, 0.05, 0.11);
void fragment() {
	// UV.y: bandın boyu (0 orta -> 1 uç); merkezden dışa yayılır
	float d = abs(UV.y - 0.5) * 2.0;
	if (d > i_grow) discard;
	float stripe = step(0.5, fract(UV.y * 22.0));
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	vec3 c = mix(band_col, vec3(0.52, 0.36, 0.5), stripe * edge * 0.75);   // ref 2: koyu şarap zemin, soluk mor yazı çizgileri
	c = mix(c, vec3(1.0, 0.45, 0.1), i_glow * (0.5 + 0.5 * stripe));
	ALBEDO = c;
}
"""

## İçten yanma: bedenden fışkıran kıvrık alev dilleri (aşağıdan yukarı)
const BURST_SH := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float i_t = 0.0;
instance uniform float i_seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 2.2 + i_seed;
	float wob = (n(vec2(p.y * 3.0 - t, i_seed)) - 0.5) * 0.5 * p.y;
	float x = p.x + wob;
	float width = (1.0 - p.y) * 0.75 + 0.05;
	float body = smoothstep(width, width * 0.4, abs(x));
	float holes = smoothstep(0.25, 0.6, n(vec2(x * 4.0, p.y * 5.0 - t * 1.5)));
	float a = body * mix(1.0, holes, p.y) * smoothstep(0.0, 0.1, p.y + 0.05);
	vec3 col = mix(vec3(1.0, 0.85, 0.5), vec3(0.95, 0.25, 0.05), p.y);
	float life = smoothstep(0.0, 0.15, i_t) * (1.0 - smoothstep(0.6, 1.0, i_t));
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0) * life;
}
"""


static func _mats() -> void:
	if _flower_mat != null:
		return
	for pair in [[FLOWER, "_flower_mat"], [BAND_SH, "_band_mat"], [BURST_SH, "_burst_mat"]]:
		var sh := Shader.new()
		sh.code = pair[0]
		var m := ShaderMaterial.new()
		m.shader = sh
		if pair[1] == "_flower_mat":
			_flower_mat = m
		elif pair[1] == "_band_mat":
			_band_mat = m
		else:
			_burst_mat = m


static func _quad(sz: Vector2, mat: Material) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = sz
	q.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _sage(t: Node) -> bool:
	if t is Player:
		return Buffs.has("sage")
	var b = t.get("buffs")
	return b is Dictionary and (b as Dictionary).has("sage")


static func katon_tenro(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	_mats()
	# kanon: damgayı vuran istediği an tutuşturur. Damgaladığın hedefe yeniden ya da yakında damgalanacak kimse yokken -> ateşle
	var mine: Array = []
	for f in c.get_tree().get_nodes_in_group("fighters"):
		var rc = (f.get_meta("tenro") if f.has_meta("tenro") else null)
		if rc is Dictionary and rc.get("by") == c and pj.live(f):
			mine.append(f)
	var tt = pj.tg(c, t, 14.0)
	if not mine.is_empty() and (tt == null or tt in mine):
		var fire: Array = [tt] if tt != null else mine
		for f in fire:
			ignite(pj, c, f)
		if c.has_method("face_to"):
			c.face_to((fire[0] as Node3D).global_position)
		pj.anim(c, "cast_out", 1.6)
		return
	if tt == null or not pj.live(tt):
		if c is Player:
			Hud.msg(LazyFx.g("Lang").t("Tenrō: avucunu bastıracak kimse yok (yakın menzil)."), Color(1.0, 0.7, 0.4))
		return
	pj.busy(c, 0.75)
	# 1) atılma: hedefin dibine (yakın menzil teknik)
	var to: Vector3 = tt.global_position - c.global_position
	to.y = 0.0
	if to.length() > 1.6:
		var stop: Vector3 = tt.global_position - to.normalized() * 1.1
		var tw := c.create_tween()
		tw.tween_property(c, "global_position", Vector3(stop.x, c.global_position.y, stop.z), clampf(to.length() / 30.0, 0.08, 0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if c.has_method("face_to"):
		c.face_to(tt.global_position)
	pj.anim(c, "punch", 1.6)
	Sfx.play("whoosh", c.global_position, 1.1, 0.6)
	# 2) temas: avuç göğse; kızıl alev çiçeği
	pj.after(0.28, func():
		if not pj.live(tt) or not pj.live(c):
			return
		if c.global_position.distance_to(tt.global_position) > REACH:
			return   # kaçtı: avuç boşa
		var chest: Vector3 = tt.global_position + Vector3.UP * 1.25
		# temas: avuç göğse, Katon alev çiçeği (onaylı Katon dili: ışık topu + dışa açılan kısa topaklar)
		var host: Node = c.get_tree().current_scene
		var cp: Vector3 = chest + (c.global_position - tt.global_position).normalized() * 0.35
		KatonLib.flash_ball(host, cp, 0.5, KatonLib.PAL_FIRE)
		for k in 6:
			var dv := Vector3(randf_range(-1, 1), randf_range(-0.3, 1.0), randf_range(-1, 1)).normalized()
			KatonLib.fire_puff(host, cp, 0.12, 0.35, 0.4, dv * 2.5 + Vector3.UP * 1.2, KatonLib.PAL_FIRE, 1.2, 0.6)
		Sfx.play("fire", chest, 1.2, 0.7)
		pj.shake(0.25)
		var m: float = Jutsu._mult(c) * Jutsu._elem_bonus(c, "katon")
		pj.hit(c, chest, 1.4, pj.inf(c, "katon_tenro", 0.6 * m, {"knock": 0.0, "launch": 0.0, "kind": "light"}))
		brand(pj, c, tt))


## Damga: çapraz bantlar göğüs kemiğine iliştirilir, merkezden omuz / kalçaya yayılır; süre boyunca mühür + emme + menzil kuralı
static func brand(pj: PathJutsu, c: Node3D, tt: Node3D) -> void:
	_mats()
	var old = (tt.get_meta("tenro") if tt.has_meta("tenro") else null)
	if old is Dictionary and is_instance_valid(old.get("node")):
		(old["node"] as Node).queue_free()
	var sage := _sage(tt)
	var dur := DUR * (0.35 if sage else 1.0)
	var holder: Node3D = pj.bone_attach(tt, "Chest")
	if holder == null:
		holder = Node3D.new()
		tt.add_child(holder)
		holder.position = Vector3.UP * 1.25
	var bands: Array = []
	var sc: float = float(tt.get_meta("fit_body", 1.0)) if tt.has_meta("fit_body") else 1.0
	for s in [-1.0, 1.0]:   # sağ omuz -> sol kalça, sol omuz -> sağ kalça; gövde önünde ve arkasında
		for face in [1.0, -1.0]:
			var q := _quad(Vector2(0.13, 0.78) * sc, _band_mat)
			holder.add_child(q)
			q.position = Vector3(0, -0.06, 0.17 * face) * sc
			q.rotation_degrees = Vector3(0, 0 if face > 0 else 180, 32.0 * s)
			q.set_instance_shader_parameter("i_grow", 0.0)
			bands.append(q)
	var rec := {"node": holder, "by": c, "t": dur, "sage": sage}
	tt.set_meta("tenro", rec)
	if tt is Player:
		Hud.banner(LazyFx.g("Lang").t("TENRŌ"), LazyFx.g("Lang").t("Göğsüne damga vuruldu: chakran mühürlü. Kullanıcıdan uzaklaşırsan içeriden yanarsın!"), Color(0.95, 0.4, 0.25))
	var tk := [0.0]
	var stop := [false]
	var end_brand := func():
		stop[0] = true
		if is_instance_valid(holder):
			holder.queue_free()
		if is_instance_valid(tt) and (tt.get_meta("tenro") if tt.has_meta("tenro") else null) == rec:
			tt.remove_meta("tenro")
	pj.every(dur, 0.1, func(_i, _k):
		if stop[0]:
			return
		tk[0] += 0.1
		if not pj.live(tt) or (tt.get_meta("tenro") if tt.has_meta("tenro") else null) != rec:
			end_brand.call()
			return
		for q in bands:
			if is_instance_valid(q):
				q.set_instance_shader_parameter("i_grow", clampf(tk[0] / 0.7, 0.0, 1.0))
		# mühür: chakra yoğrulamaz (taijutsu serbest) + yavaş emme
		tt.apply_status("sealed", 0.3)
		var mc: float = float(tt.get("max_chakra")) if tt.get("max_chakra") != null else 0.0
		if mc > 0.0:
			tt.chakra = maxf(0.0, float(tt.chakra) - mc * DRAIN * 0.1)
		# kullanıcı düştüyse damga söner (kanon: başkası çözebilir; burada sahibi olmadan formül dağılır)
		if not pj.live(c):
			end_brand.call()
			return
		var far: bool = c.global_position.distance_to(tt.global_position) > RADIUS
		if far and not sage:
			stop[0] = true
			ignite(pj, c, tt), func():
			if not stop[0]:
				end_brand.call())


## Tutuşma: bantlar akkor, bedenden içten alev dilleri; ağır hasar + yanık (tek atma güç sınırına tabi)
static func ignite(pj: PathJutsu, c: Node3D, tt: Node3D) -> void:
	_mats()
	if not pj.live(tt):
		return
	var rec = (tt.get_meta("tenro") if tt.has_meta("tenro") else null)
	if rec is Dictionary and is_instance_valid(rec.get("node")):
		for q in (rec["node"] as Node).get_children():
			if q is MeshInstance3D:
				q.set_instance_shader_parameter("i_glow", 1.0)
	# içten yanma (Katon dili): bedenin her yanından yükselen alev dilleri + kopan topaklar + Storm patlaması
	var host: Node = tt.get_tree().current_scene
	var at: Vector3 = KatonLib.floor_at(tt.global_position)
	KatonLib.scorch(host, at, 1.6, 3.0)
	for k in 8:
		var a := TAU * k / 8.0
		KatonLib.tongue(host, KatonLib.floor_at(at + Vector3(cos(a), 0, sin(a)) * 0.6), randf_range(2.0, 2.8), 0.6, 1.4, Vector3.UP, Vector3.ZERO, KatonLib.PAL_FIRE, 3, 1.25)
	for k in 8:
		KatonLib.fire_puff(host, tt.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 1.8), randf_range(-0.4, 0.4)), 0.15, 0.45, 0.6, Vector3.UP * 3.0, KatonLib.PAL_FIRE, 1.2, 0.6)
	KatonLib.fire_burst(host, tt.global_position + Vector3.UP * 1.0, 0.4, 1.5, 0.7, 8, KatonLib.PAL_FIRE)
	Sfx.play("fire", tt.global_position, 0.7, 1.0)
	var mx: float = float(tt.get("max_hp")) if tt.get("max_hp") != null else 300.0
	var info: Dictionary = pj.inf(c, "katon_tenro", 1.0, {"attacker": c, "burn": 9.0})   # 6 -> 9 sn (2026-12-01 oyuncu: damgayı vurmak riskli, ödül daha büyük olsun)
	info["dmg"] = mx * 0.35
	info["hp_cap"] = 0.45
	if pj.live(c):
		info["attacker"] = c
	var dd: Vector3 = tt.global_position - (c.global_position if is_instance_valid(c) else tt.global_position + Vector3.FORWARD)
	dd.y = 0.0
	info["dir"] = dd.normalized() if dd.length() > 0.01 else Vector3.FORWARD
	tt.take_hit(info)
	if tt is Player:
		Hud.banner(LazyFx.g("Lang").t("TENRŌ"), LazyFx.g("Lang").t("Damga içeriden alev aldı!"), Color(1.0, 0.35, 0.2))
	if is_instance_valid(tt):
		tt.remove_meta("tenro")
	if rec is Dictionary and is_instance_valid(rec.get("node")):
		var hn: Node = rec["node"]
		c.get_tree().create_timer(0.8).timeout.connect(func():
			if is_instance_valid(hn):
				hn.queue_free())
