class_name KatonFXOni
extends RefCounted
## Katon: Onidōrō (火遁・鬼灯籠, "Demon Lantern"). Kaynak: Narutopedia "Fire Release: Demon Lantern" + refs/demon_lantern/firephantom2.png
## (Naruto the Movie: Blood Prison; kullananlar Muku ve Ryūzetsu, Kusagakure). Kanon: kullanıcının çevresinde süzülen çok sayıda ateş
## topu belirir, tekniğin son aşamasında hayalet (oni yüzü) biçimini alır; sürüler hâlinde rakibe saldırır; her biri çarptığı anda
## büyük bir alev çıkarır. Mühürler: Köpek, At, Kaplan.
## Görsel bu dosyada sıfırdan: alevden oni yüzü kendi gölgelendiricisiyle (yarı saydam kızıl alev başı, parlayan çekik gözler,
## çatık kaşlar, dişli açık ağız, tepeden yükselen alev dilleri) + Katon'un kendi alev çekirdeği (KatonLib) içte. Ortak efekt yok.

const N := 12          # fener sayısı
const WAVES := 3       # sürü
const HOVER := 1.35    # süzülme + yüz alma süresi
const SPEED := 17.0

static var _face_mat: ShaderMaterial = null
static var _quad: QuadMesh = null

const FACE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float face = 0.0;    // 0: yalnız alev, 1: tam oni yüzü
uniform float fade = 1.0;
uniform float seed = 0.0;
instance uniform float i_face = 0.0;
instance uniform float i_fade = 1.0;
instance uniform float i_seed = 0.0;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int k = 0; k < 4; k++) { v += a * n2(p); p *= 2.03; a *= 0.5; } return v; }
mat2 rot(float a) { return mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))); }

void vertex() {
	// kameraya dönük (anime karesindeki düz, yarı saydam yüz); ölçek korunur
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float fc = max(face, i_face);
	float fd = fade * i_fade;
	float sd = seed + i_seed;
	vec2 uv = UV * 2.0 - 1.0;
	uv.y = -uv.y;
	float t = TIME * 1.7 + sd * 7.3;
	// alev akışı: gövde yukarı doğru kaynar, kenarlar titrer
	float fl = fbm(vec2(uv.x * 2.6 + sd, uv.y * 1.8 - t * 1.9));
	float fl2 = fbm(vec2(uv.x * 5.0 - sd, uv.y * 3.5 - t * 2.6));
	// baş: altı daralan yumurta (çene), üstü geniş alın
	vec2 h = uv + vec2(0.0, 0.12);
	h.x *= 1.25 + 0.35 * smoothstep(0.0, -0.8, h.y);
	float head = 1.0 - smoothstep(0.48, 0.74, length(h) + (fl2 - 0.5) * 0.18);
	// tepeden yükselen ayrı ayrı alev dilleri (iki yanda boynuz gibi uzun): gürültü yükseklikle söner, dil dil ayrışır
	float horn = smoothstep(0.3, 0.0, abs(abs(uv.x) - 0.36));
	float lick = fbm(vec2(uv.x * 4.2 + sd * 3.0, uv.y * 1.6 - t * 2.2));
	float tf = lick + horn * 0.35 - (uv.y - 0.12) * 0.95 - abs(uv.x) * 0.55;
	float tongues = smoothstep(0.22, 0.42, tf) * smoothstep(0.0, 0.3, uv.y);
	float body = max(head, tongues);
	body *= smoothstep(0.02, 0.3, body + (fl2 - 0.55) * 0.4);
	body *= 1.0 - smoothstep(0.82, 0.99, max(abs(uv.x), abs(uv.y)));   // kart kenarı hiç görünmez
	// renk: kenarda koyu kızıl, içte turuncu, sıcak dillerde sarıya
	float core = 1.0 - smoothstep(0.0, 0.75, length(h));
	// kaynak: koyu kızıl iç, kızıl-turuncu gövde, parlak turuncu kenar çizgisi; dillerin ucunda sarı
	vec3 col = mix(vec3(0.6, 0.05, 0.04), vec3(0.98, 0.2, 0.06), clamp(core * 0.65 + fl * 0.35, 0.0, 1.0));
	float rim = smoothstep(0.15, 0.45, body) - smoothstep(0.45, 0.85, body);
	col = mix(col, vec3(1.0, 0.55, 0.12), clamp(rim * 1.6, 0.0, 1.0));
	col = mix(col, vec3(1.0, 0.8, 0.3), tongues * smoothstep(0.6, 0.9, lick) * 0.5);
	// yüz: çatık kaşlar, çekik parlayan gözler, dişli açık ağız (fc ile belirir)
	vec2 e1 = rot(-0.45) * (uv - vec2(-0.25, 0.05));   // öfkeli: gözlerin iç köşeleri aşağıda
	vec2 e2 = rot(0.45) * (uv - vec2(0.25, 0.05));
	float eye = max(1.0 - smoothstep(0.55, 1.0, length(e1 * vec2(4.6, 13.0))), 1.0 - smoothstep(0.55, 1.0, length(e2 * vec2(4.6, 13.0))));
	vec2 b1 = rot(-0.6) * (uv - vec2(-0.22, 0.19));    // çatık kaşlar: içe ve aşağı iner
	vec2 b2 = rot(0.6) * (uv - vec2(0.22, 0.19));
	float brow = max(1.0 - smoothstep(0.6, 1.0, length(b1 * vec2(4.0, 16.0))), 1.0 - smoothstep(0.6, 1.0, length(b2 * vec2(4.0, 16.0))));
	vec2 m = uv - vec2(0.0, -0.3);
	// karanlık açık ağız; kenarı sivri dişlerle tırtıklı (dişler ağzın içinde nokta değil, kenarın kendisi)
	float jag = abs(sin(m.x * 26.0));
	float mouth = 1.0 - smoothstep(0.6, 1.0, length(m * vec2(2.3, 4.2 + 2.4 * jag)));
	float lip = (1.0 - smoothstep(0.6, 1.0, length(m * vec2(2.1, 3.6)))) - mouth;
	float fang = clamp(lip, 0.0, 1.0);
	float cheek = (1.0 - smoothstep(0.0, 0.04, abs(length((uv - vec2(0.0, -0.12)) * vec2(1.2, 1.0)) - 0.44))) * smoothstep(0.1, -0.35, uv.y) * 0.6;
	vec3 c2 = col;
	c2 = mix(c2, vec3(0.28, 0.02, 0.01), max(brow, cheek * 0.6) * fc);
	c2 = mix(c2, vec3(0.12, 0.0, 0.0), mouth * fc);
	c2 = mix(c2, vec3(1.0, 0.55, 0.2), fang * fc * 0.6);
	c2 = mix(c2, vec3(1.0, 0.9, 0.45), eye * fc);
	ALBEDO = c2;
	float a = body * (0.42 + 0.28 * fl) + rim * 0.25;   // yarı saydam gövde, belirgin kenar
	a = max(a, eye * fc * 0.95);
	ALPHA = clamp(a * fd, 0.0, 1.0);
}
"""


static func _mat() -> ShaderMaterial:
	if _face_mat == null:
		var sh := Shader.new()
		sh.code = FACE_SHADER
		_face_mat = ShaderMaterial.new()
		_face_mat.shader = sh
		_quad = QuadMesh.new()
		_quad.size = Vector2(1.0, 1.25)
	return _face_mat


## Bir fener: kameraya dönük yarı saydam alev oni yüzü (kaynaktaki gibi opak top yok); uçarken arkasından Katon alev izi dökülür
static func _lantern(seed: float) -> Node3D:
	var root := Node3D.new()
	var face := MeshInstance3D.new()
	face.name = "Face"
	face.mesh = _quad
	face.material_override = _mat()
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.set_instance_shader_parameter("i_seed", seed)
	face.set_instance_shader_parameter("i_face", 0.0)
	face.scale = Vector3.ONE * 1.5
	face.position = Vector3(0, 0.15, 0)
	root.add_child(face)
	return root


static func katon_onidoro(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	_mat()
	pj.busy(c, HOVER + 0.3)
	var m: float = Jutsu._mult(c) * Jutsu._elem_bonus(c, "katon")
	var tt = pj.tg(c, t, 40.0)
	Sfx.play("fire", c.global_position, 0.8, 0.8)
	# 1) doğuş: kullanıcının çevresinde süzülen küçük alevler (yarım küre kabuk; farklı boy ve uzaklık)
	var lans: Array = []
	var base: Vector3 = c.global_position
	for i in N:
		var a := TAU * float(i) / float(N) + randf_range(-0.2, 0.2)
		var r := randf_range(2.0, 3.6)
		var hgt := randf_range(0.8, 3.4)
		var off := Vector3(cos(a) * r, hgt, sin(a) * r)
		var ln := _lantern(randf() * 10.0)
		KatonLib.put(pj, ln, base + off * 0.4 + Vector3.UP * 0.4)
		ln.scale = Vector3.ONE * 0.15
		var tw := ln.create_tween().set_parallel()
		tw.tween_property(ln, "scale", Vector3.ONE * randf_range(0.85, 1.15), 0.55 + i * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ln, "global_position", base + off, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		lans.append({"n": ln, "off": off, "a": a, "r": r, "bob": randf() * TAU})
	# süzülme: çevresinde yavaşça döner, inip kalkar; son aşamada oni yüzü belirir
	var tk := [0.0]
	pj.every(HOVER, 0.05, func(_i, _k):
		tk[0] += 0.05
		var ctr: Vector3 = c.global_position if pj.live(c) else base
		for L in lans:
			var ln: Node3D = L["n"]
			if not is_instance_valid(ln):
				continue
			var a2: float = float(L["a"]) + tk[0] * 0.55
			var bob: float = sin(tk[0] * 2.4 + float(L["bob"])) * 0.25
			if tk[0] > 0.7:
				ln.global_position = ln.global_position.lerp(ctr + Vector3(cos(a2) * float(L["r"]), float(L["off"].y) + bob, sin(a2) * float(L["r"])), 0.35)
			var fc := clampf((tk[0] - 0.35) / 0.5, 0.0, 1.0)
			var face: MeshInstance3D = ln.get_node_or_null("Face")
			if face:
				face.set_instance_shader_parameter("i_face", fc))
	# 2) sürüler: dörderli üç dalga hedefe; her fener güdümlü mermi, çarptığında büyük alev
	for w in WAVES:
		pj.after(HOVER + w * 0.42, func():
			if not pj.live(c):
				for L in lans:
					if is_instance_valid(L["n"]):
						(L["n"] as Node3D).queue_free()
				return
			var aim_t = tt if (tt != null and is_instance_valid(tt) and not tt.is_dead()) else pj.tg(c, t, 40.0)
			Sfx.play("fire", c.global_position, 1.1 + w * 0.1, 0.6)
			for j in N / WAVES:
				var idx := w * (N / WAVES) + j
				if idx >= lans.size():
					break
				var L: Dictionary = lans[idx]
				var ln: Node3D = L["n"]
				if not is_instance_valid(ln):
					continue
				_launch(pj, c, aim_t, ln, m, w))


## Fener mermiye döner: önce kısa bir sıçrayış (dağılır), sonra hedefe kıvrılır; arkasında kızıl alev izi
static func _launch(pj: PathJutsu, c: Node3D, tgt, ln: Node3D, m: float, wave: int) -> void:
	var from: Vector3 = ln.global_position
	var to: Vector3 = tgt.global_position + Vector3.UP * 1.0 if tgt != null and is_instance_valid(tgt) else from + c.face_dir() * 30.0
	var dirv: Vector3 = (to - from).normalized()
	var side := dirv.cross(Vector3.UP).normalized() * randf_range(-1.0, 1.0)
	var pr := Projectile.new()
	pr.shooter = c
	pr.vel = (dirv + side * 0.6 + Vector3.UP * randf_range(0.2, 0.6)).normalized() * SPEED
	pr.radius = 0.65
	pr.life = 4.0
	pr.homing = tgt if tgt != null and is_instance_valid(tgt) else null
	pr.homing_turn = 3.2
	pr.info = {"dmg": 6.5 * m, "element": "katon", "knock": 2.5, "kind": "light", "hitstop": 0.02, "burn": 2.0, "jutsu": "katon_onidoro"}
	pj.get_tree().current_scene.add_child(pr)
	pr.global_position = from
	ln.get_parent().remove_child(ln)
	pr.add_child(ln)
	ln.position = Vector3.ZERO
	var st := {}
	pr.on_tick = func(p: Projectile, dt: float) -> void:
		KatonLib.fireball_tick(pj, ln, p.global_position, p.vel, 0.32, st, dt, KatonLib.PAL_CRIMSON)   # arkadan dökülen kızıl alev izi
	pr.on_hit = func(pos: Vector3, _tg: Node3D) -> void:
		_burst(pj, c, pos, m)


## Çarpma: kanon "her ateş topu çarptığı anda büyük bir alev": yükselen alev sütunu + açılan kızıl kütle + yanık + yakındakileri yakar
static func _burst(pj: PathJutsu, c: Node3D, pos: Vector3, m: float) -> void:
	KatonLib.fireball_impact(pj, pos, 1.05, KatonLib.PAL_CRIMSON)
	var g := KatonLib.floor_at(pos)
	var near_ground: bool = pos.y - g.y < 2.6
	var base := g if near_ground else pos
	# büyük alev: yerden yükselen dil demeti (yere yakınsa), havada ise yukarı kabaran kütle
	for k in 5:
		var a := TAU * k / 5.0 + randf() * 0.5
		var off := Vector3(cos(a), 0, sin(a)) * randf_range(0.2, 0.9)
		KatonLib.tongue(pj, base + off, randf_range(2.6, 4.2), randf_range(0.9, 1.4), randf_range(0.7, 1.0), (Vector3.UP + off * 0.2).normalized(), Vector3.UP * 1.5, KatonLib.PAL_CRIMSON if k % 2 == 0 else KatonLib.PAL_FIRE, 7, 1.25)
	KatonLib.mass(pj, base + Vector3.UP * 1.4, 0.4, 1.6, 0.8, Vector3.UP * 3.0, KatonLib.PAL_FIRE, 1.3, 1.2)
	if near_ground:
		KatonLib.scorch(pj, g, 2.4, 10.0)
		GroundFX.add(g + Vector3.UP * 0.12, "burning", 1.6, 4.0)
	if pj.live(c):
		pj.hit(c, base + Vector3.UP * 1.0, 2.6, pj.inf(c, "katon_onidoro", 0.35, {"knock": 4.0, "launch": 2.5, "kind": "light", "burn": 1.5}))
	Dangle.blast(pos, 30.0, 4.0)
	pj.shake(0.18)
	Sfx.play("boom", pos, randf_range(0.9, 1.15), 0.55)
