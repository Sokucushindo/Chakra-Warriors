extends RefCounted
## Hyōdama (氷玉; Narutopedia "Ice Bomb", kanon film: Fubuki Kakuyoku; hedef: res://scripts/combat/fx/hyodama_fx.gd). Mavi kristal küre kunaiye iple bağlanır, atılır; patlayınca toprağı kaldıracak güçte buz dikenleri fışkırır.
## Mekanik (alet): çarpınca yerden halka hâlinde buz dikeni; içindekiler havaya kalkar, kısa süre donar. Dikenler bir süre durup erir. Oyuncu ve düşman aynı kod.

const Kit = preload("res://scripts/combat/fx/alet_kit.gd")

const R := 3.4
const DMG := 18.0
const FREEZE := 1.1
const SPIKES := 26
const LIFE := 2.4

## 2026-12-01 kullanıcı "berbat görünüyor, yerden ne çıkıyor belli değil": düz koniler yerine altıgen gövdeli, sivri, kesik yüzlü
## kristal kümesi (ortada büyük, dışa eğik), altında yayılan kırağı; sonunda küçülmek yerine kırılıp parçalar savrulur.
const ICE_SH := """shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
varying float h;
void vertex() {
	h = VERTEX.y;
}
void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 deep = vec3(0.16, 0.45, 0.72);
	vec3 pale = vec3(0.78, 0.93, 1.0);
	ALBEDO = mix(deep, pale, clamp(h * 0.9 + 0.15, 0.0, 1.0));
	ROUGHNESS = 0.12;
	SPECULAR = 0.9;
	METALLIC = 0.0;
	EMISSION = vec3(0.55, 0.8, 1.0) * fres * 0.9 + vec3(0.9, 0.97, 1.0) * smoothstep(0.9, 1.0, h) * 0.35;
}
"""

const FROST_SH := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float grow = 0.0;
uniform float fade = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float edge = grow * (0.82 + 0.18 * sin(a * 9.0 + hash(floor(q * 6.0)) * 3.0));
	if (r > edge) discard;
	float veins = smoothstep(0.96, 1.0, abs(sin(a * 11.0 + r * 13.0 + hash(floor(q * 9.0)) * 1.5)));   // ince kırağı damarları
	float rim = smoothstep(edge - 0.18, edge, r);
	ALBEDO = mix(vec3(0.78, 0.9, 1.0), vec3(1.0), veins * 0.6 + rim * 0.4);
	ALPHA = (0.16 + veins * 0.28 + rim * 0.22) * fade * smoothstep(1.0, 0.55, r / max(edge, 0.001) * 0.6 + 0.4);
}
"""

static func _build_kunai() -> Mesh:
	var b = MB.new()
	var m = Color(0.2, 0.21, 0.25)
	b.add("cone", Vector3(0, 0, 0.14), Vector3(0.09, 0.22, 0.03), m, Vector3(90, 0, 0), 4)
	b.add("cyl", Vector3(0, 0, -0.03), Vector3(0.024, 0.14, 0.024), Color(0.62, 0.62, 0.6), Vector3(90, 0, 0), 6)
	b.add("torus", Vector3(0, 0, -0.12), Vector3(0.075, 0.075, 0.075), m, Vector3(90, 0, 0), 8)
	b.add("cyl", Vector3(0, 0, -0.24), Vector3(0.006, 0.18, 0.006), Color(0.48, 0.46, 0.36), Vector3(90, 0, 0), 4)
	b.add("sphere", Vector3(0, 0, -0.37), Vector3.ONE * 0.12, Color(0.18, 0.6, 0.8), Vector3.ZERO, 10)
	b.add("torus", Vector3(0, 0, -0.37), Vector3(0.125, 0.04, 0.125), Color(0.5, 0.46, 0.34), Vector3(0, 0, 0), 12)
	return b.build(Props.toon())


## Kristal: altıgen gövde (0..0.72) + sivri uç (1.0); her yüz düz (kesik yüz ışığı)
static func _build_spike() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	var rb := 0.5
	var rt := 0.42
	var hb := 0.72
	var tip := Vector3(0.03, 1.0, -0.02)
	var tri = func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var nn := (b - a).cross(c - a).normalized()
		for v in [a, b, c]:
			st.set_normal(-nn)
			st.add_vertex(v)
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var b0 := Vector3(cos(a0) * rb, 0.0, sin(a0) * rb)
		var b1 := Vector3(cos(a1) * rb, 0.0, sin(a1) * rb)
		var t0 := Vector3(cos(a0) * rt, hb, sin(a0) * rt)
		var t1 := Vector3(cos(a1) * rt, hb, sin(a1) * rt)
		tri.call(b0, t0, b1)
		tri.call(b1, t0, t1)
		tri.call(t0, tip, t1)
	return st.commit()


static func _build_shard() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0, 0.5, 0), Vector3(0.22, 0, 0.1), Vector3(-0.18, 0, 0.16), Vector3(0.02, 0, -0.24), Vector3(0, -0.4, 0)]
	for f in [[0, 1, 2], [0, 2, 3], [0, 3, 1], [4, 2, 1], [4, 3, 2], [4, 1, 3]]:
		var a: Vector3 = pts[f[0]]
		var b: Vector3 = pts[f[1]]
		var c: Vector3 = pts[f[2]]
		var nn := (b - a).cross(c - a).normalized()
		for v in [a, b, c]:
			st.set_normal(-nn)
			st.add_vertex(v)
	return st.commit()


static func launch(who: Node3D, start: Vector3, dir: Vector3, _target: Node3D) -> Projectile:
	var pr = Kit.launch(who, start, dir, "hyodama", 40.0, 6.0, Kit.cached_mesh("hyo_kunai", Callable(_build_kunai)), 4.0 * Kit.tool_mult(who))
	(pr.get_child(0) as Node3D).rotation.y = PI
	var boom = func(pos: Vector3, _t: Node3D) -> void:
		if is_instance_valid(who):
			erupt(who, pos)
	pr.on_hit = boom
	return pr


static func erupt(who: Node3D, at: Vector3) -> void:
	var g = Game.jutsu_floor_at(at)
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Kit.cached_mesh("hyo_crystal", Callable(_build_spike))
	mm.instance_count = SPIKES
	var data = []
	for i in SPIKES:
		# çiçek gibi tek küme: ilk 7 kristal merkezde büyük, kalanlar halka halka dışa doğru küçülür ve yatar
		var ring := 0 if i < 7 else (1 if i < 16 else 2)
		var a = randf() * TAU if ring == 0 else TAU * float(i) / (9.0 if ring == 1 else 10.0) + randf_range(-0.2, 0.2)
		var r: float = [randf_range(0.0, 0.6), randf_range(1.0, 1.9), randf_range(2.1, R)][ring]
		var p = Vector3(cos(a) * r, 0.0, sin(a) * r)
		p.y = Game.jutsu_floor_at(Vector3(g.x + p.x, g.y, g.z + p.z)).y - g.y - 0.15
		var lean: float = [randf_range(0.1, 0.5), randf_range(0.6, 1.0), randf_range(1.1, 1.6)][ring]
		var out = Vector3(cos(a) * lean, 1.0, sin(a) * lean).normalized()
		var x = out.cross(Vector3.FORWARD if absf(out.z) < 0.9 else Vector3.RIGHT).normalized()
		var ln: float = [randf_range(2.6, 3.6), randf_range(1.6, 2.4), randf_range(0.8, 1.4)][ring]
		var wd: float = [randf_range(0.55, 0.8), randf_range(0.35, 0.55), randf_range(0.22, 0.34)][ring]
		var bas := Basis(x, out, x.cross(out)).rotated(out, randf() * TAU)
		data.append([p, bas, ln, wd, 0.02 + float(ring) * 0.05 + randf() * 0.03])
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), p))
	# kırılma parçaları (sonda): kristallerin yerinden savrulur, yere düşerken söner
	var SH_N := 40
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.mesh = Kit.cached_mesh("hyo_shard", Callable(_build_shard))
	sm.instance_count = SH_N
	var shards := []
	for i in SH_N:
		var e: Array = data[i % SPIKES]
		var up: Vector3 = (e[1] as Basis).y
		var from: Vector3 = (e[0] as Vector3) + up * float(e[2]) * randf_range(0.2, 0.9)
		var v := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(2.0, 5.0) + Vector3.UP * randf_range(2.0, 5.5)
		shards.append([from, v, Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), randf_range(0.12, 0.3)])
		sm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), from))
	var frost := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(R * 1.9, R * 1.9)
	qm.orientation = PlaneMesh.FACE_Y
	frost.mesh = qm
	var fm := ShaderMaterial.new()
	var fsh := Shader.new()
	fsh.code = FROST_SH
	fm.shader = fsh
	frost.material_override = fm
	frost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var BREAK := LIFE - 0.45
	var s = {"t": 0.0, "hit": false, "broke": false}
	var fn = func(dt: float) -> bool:
		s["t"] += dt
		var t: float = s["t"]
		if t >= LIFE + 0.6:
			return true
		fm.set_shader_parameter("grow", clampf(t / 0.35, 0.0, 1.0))
		fm.set_shader_parameter("fade", 1.0 - smoothstep(LIFE - 0.2, LIFE + 0.6, t))
		for i in SPIKES:
			var e: Array = data[i]
			var u = clampf((t - float(e[4])) / 0.16, 0.0, 1.0)
			var g2 = 1.0 + 0.18 * sin(u * PI) if u < 1.0 else 1.0   # zıplayarak büyür (hafif aşma)
			g2 *= u
			if t >= BREAK:
				g2 = 0.0   # kırıldı: yerini parçalar alır
			var b: Basis = e[1]
			var L = float(e[2]) * g2
			var w = float(e[3]) * (0.5 + 0.5 * minf(g2, 1.0))
			mm.set_instance_transform(i, Transform3D(Basis(b.x * w, b.y * L, b.z * w), (e[0] as Vector3)))
		if t >= BREAK:
			if not bool(s["broke"]):
				s["broke"] = true
				Sfx.play("th_ice", g, 1.4, 0.7)
			var k := t - BREAK
			for i in SH_N:
				var sh: Array = shards[i]
				var pos: Vector3 = (sh[0] as Vector3) + (sh[1] as Vector3) * k + Vector3.DOWN * 9.0 * k * k
				var sc: float = float(sh[3]) * (1.0 - smoothstep(0.5, 1.05, k))
				var rot := Basis.from_euler((sh[2] as Vector3) * k)
				sm.set_instance_transform(i, Transform3D(rot.scaled(Vector3.ONE * sc), pos))
		if t >= 0.06 and not bool(s["hit"]) and is_instance_valid(who):
			s["hit"] = true
			var hits = Combat.hit_sphere(who, g + Vector3.UP, R, {"dmg": DMG * Kit.tool_mult(who), "knock": 1.0, "launch": 7.0, "kind": "heavy", "element": "hyoton", "hitstop": 0.06, "tool": "hyodama"})
			for h in hits:
				if h.has_method("apply_status"):
					h.apply_status("frozen", FREEZE)
		return false
	var root = Kit.ticker(g, fn)
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Kit.shader_mat("hyo_ice2", ICE_SH)
	mi.custom_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 10, 12))
	root.add_child(mi)
	var smi = MultiMeshInstance3D.new()
	smi.multimesh = sm
	smi.material_override = Kit.shader_mat("hyo_ice2", ICE_SH)
	smi.custom_aabb = AABB(Vector3(-10, -4, -10), Vector3(20, 14, 20))
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(smi)
	root.add_child(frost)
	frost.position = Vector3(0, 0.04, 0)
	Sfx.play("th_ice", g, 0.9, 0.9)
