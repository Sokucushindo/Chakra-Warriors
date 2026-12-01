extends RefCounted
## Shiranui Hiden: Senbon Shigure (秘伝・千本時雨, "Bin İğne Sağanağı") — Shiranui'nin S sınıfı gizli tekniği.
## 1) Avuçlardan göğe yüzlerce senbon savrulur, hedefin üstünde bir an asılı kalır.
## 2) Dalga dalga yağar, yere eğik saplanır; alandaki herkes her dalgada kanar (hafif hasar).
## 3) Kaplan mührü: yere saplı her iğne kalkar, bölgedeki düşmanlara yönelip onları dikiş gibi çiviler (bağ + ağır darbe, savunmayı deler).
## Elde Amagasa varsa şemsiye açılır: kaburgalardaki iğneler de katılır (daha çok iğne, daha geniş alan).
## Zayıflık: yağmur boyunca atan yerinde durur; sersemler / düşerse ya da ölürse iğneler yönetilemez, yere düşüp kalır.
## Görünen her şey bu dosyada: kendi iğne şekli + kendi gölgelendiricisi (ortak efekt yok). Oyuncu ve NPC aynı kod.

const ID := "shiranui_senbon_shigure"
const NEEDLE_C := Color(0.86, 0.89, 0.94)

const SH := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
varying float along;
void vertex() {
	along = -VERTEX.z;   // 0 kuyruk, 1 uç (uç -Z'de)
}
void fragment() {
	vec3 base = COLOR.rgb;
	ALBEDO = mix(base * 0.7, base * 1.6, smoothstep(0.0, 1.0, along));   // kuyruk koyu çelik, uç parlak
}
"""

static var _mesh: Mesh = null
static var _mat: ShaderMaterial = null


static func _needle_mesh() -> Mesh:
	if _mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var L := 0.85
		var w := 0.022
		# dört yüzlü ince gövde (0 .. -L), en uçta sivri
		var ring := [Vector3(w, 0, 0), Vector3(0, w, 0), Vector3(-w, 0, 0), Vector3(0, -w, 0)]
		var tip := Vector3(0, 0, -L - 0.07)
		for k in 4:
			var a: Vector3 = ring[k]
			var b: Vector3 = ring[(k + 1) % 4]
			var a2 := a + Vector3(0, 0, -L)
			var b2 := b + Vector3(0, 0, -L)
			for v in [a, b, b2, a, b2, a2, a2, b2, tip]:
				st.set_color(Color(1, 1, 1))
				st.add_vertex(v)
		_mesh = st.commit()
	return _mesh


static func _material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = SH
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


static func has_umbrella(c: Node3D) -> bool:
	return CanonRules.weapon_ids(c).any(func(w): return Gear.base_id(String(w)) == "amagasa")


static func cast(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	var tt = pj.tg(c, t, 26.0)
	var d: Vector3 = pj._face(c, tt)
	var kasa := has_umbrella(c)
	var at: Vector3 = pj.gp(tt.global_position if tt else c.global_position + d * 10.0)
	pj.busy(c, 3.4)
	pj.anim(c, "throw", 1.2)
	if kasa:
		load("res://scripts/combat/fx/amagasa_fx.gd")._open(c, 0.15, 2.6)   # şemsiye açılır: kaburgalardaki iğneler de salınır
	var r := Rain.new()
	r.pj = pj
	r.c = c
	r.at = at
	r.radius = 10.0 if kasa else 8.0
	r.n_rain = 230 if kasa else 160
	r.hand = pj.hand_pos(c)
	pj.scene_add(r, Vector3.ZERO)
	Sfx.play("whoosh", c.global_position, 1.3)


## İğne bulutu: tek MultiMesh, her iğne kendi yolunda (yüksel -> asılı kal -> düş -> saplan -> kalk -> hedefe dik)
class Rain extends Node3D:
	var pj: PathJutsu
	var c: Node3D
	var at := Vector3.ZERO
	var hand := Vector3.ZERO
	var radius := 8.0
	var n_rain := 160
	var t := 0.0
	var mm: MultiMesh
	var mmi: MultiMeshInstance3D
	var pos: Array = []     # Vector3
	var vel: Array = []     # Vector3
	var stt: PackedInt32Array = []   # 0 bekle, 1 yüksel, 2 asılı, 3 düş, 4 saplı, 5 kalk, 6 dik, 7 bitti
	var due: PackedFloat32Array = []
	var tgt: Array = []     # düşman (dikiş aşaması)
	var _tick := 0.0
	var _stitched := false
	var _broken := false

	func _ready() -> void:
		var n := n_rain
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = load("res://scripts/combat/fx/shiranui_fx_s.gd")._needle_mesh()
		mm.instance_count = n
		mmi = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = load("res://scripts/combat/fx/shiranui_fx_s.gd")._material()
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		var sky := at + Vector3.UP * 7.5
		for i in n:
			pos.append(hand)
			# avuçtan göğe: önce ilk 70'i görünür yükselir, gerisi tepede belirir (avuç dolusu atış ardı ardına)
			var top := sky + Vector3(randf_range(-radius, radius) * 0.5, randf_range(-1.5, 2.0), randf_range(-radius, radius) * 0.5)
			vel.append(top)
			stt.append(0)
			due.append(randf_range(0.0, 0.45) if i < 70 else randf_range(0.5, 0.7))
			tgt.append(null)
			mm.set_instance_color(i, load("res://scripts/combat/fx/shiranui_fx_s.gd").NEEDLE_C.darkened(randf_range(0.0, 0.25)))
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), hand))

	func _caster_ok() -> bool:
		return is_instance_valid(c) and pj.live(c) and not (c.get("stun_t") != null and float(c.get("stun_t")) > 0.0)

	func _process(dt: float) -> void:
		t += dt
		if not _broken and t < 2.9 and not _caster_ok():
			_broken = true   # atan düştü / sersemledi: iğneler yönetilemez, olduğu yere düşer
		var n := stt.size()
		var falling := false
		for i in n:
			var s := stt[i]
			var p: Vector3 = pos[i]
			match s:
				0:
					if t >= due[i]:
						stt[i] = 1 if i < 70 else 2
						if i >= 70:
							pos[i] = vel[i]
							p = pos[i]
				1:   # yükseliş (hızlı, yavaşlayarak)
					var top: Vector3 = vel[i]
					p = p.lerp(top, minf(1.0, dt * 6.0))
					if p.distance_to(top) < 0.4:
						stt[i] = 2
					pos[i] = p
					_put(i, p, (top - p) if p.distance_to(top) > 0.01 else Vector3.UP)
				2:   # tepede asılı: yavaş döner, sonra dalga dalga düşer
					if t >= 0.75 + float(i % 6) * 0.3:
						stt[i] = 3
						var land := at + Vector3(randf_range(-radius, radius), 0, randf_range(-radius, radius))
						if land.distance_to(at) > radius:
							land = at + (land - at).normalized() * radius * randf()
						land.y = Game.ground_height(land.x, land.z)
						vel[i] = land
					_put(i, p, Vector3(sin(t * 3.0 + i), -1.0, cos(t * 3.0 + i)))
				3:   # düşüş: hedefe doğru hızlanarak, hafif eğik
					falling = true
					var land2: Vector3 = vel[i]
					var step := 26.0 * dt
					var to := land2 - p
					if to.length() <= step:
						p = land2 + Vector3.UP * 0.55   # yarısı toprakta, yarısı çimenin üstünde görünür
						stt[i] = 4
						vel[i] = (to.normalized() + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))).normalized()
					else:
						p += to.normalized() * step
					pos[i] = p
					_put(i, p, to if to.length() > 0.01 else Vector3.DOWN)
				4:   # yere saplı
					_put(i, p, vel[i])
				5:   # kalkış: yerden yükselip hedefe döner
					var e = tgt[i]
					if e == null or not is_instance_valid(e) or not pj.live(e):
						stt[i] = 7
						_hide(i)
						continue
					p += Vector3.UP * dt * 2.5
					pos[i] = p
					var aim: Vector3 = e.global_position + Vector3.UP * randf_range(0.4, 1.5)
					_put(i, p, aim - p)
					if t >= due[i]:
						stt[i] = 6
				6:   # dikiş: hedefe saplanır
					var e2 = tgt[i]
					if e2 == null or not is_instance_valid(e2):
						stt[i] = 7
						_hide(i)
						continue
					var aim2: Vector3 = e2.global_position + Vector3.UP * (0.3 + float(i % 7) * 0.2)
					var to2 := aim2 - p
					var st2 := 48.0 * dt
					if to2.length() <= st2:
						stt[i] = 7
						_hide(i)
					else:
						p += to2.normalized() * st2
						pos[i] = p
						_put(i, p, to2)
		# yağmur dalgası hasarı: alandaki herkes kanar
		if falling and not _broken and is_instance_valid(c):
			_tick -= dt
			if _tick <= 0.0:
				_tick = 0.3
				for e in pj.enemies_near(c, at, radius):
					e.take_hit(pj.inf(c, load("res://scripts/combat/fx/shiranui_fx_s.gd").ID, 0.12, {"knock": 0.0, "kind": "light", "bleed": 1.2, "hitstop": 0.0}))
				Sfx.play("throw_kunai", at + Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3)), randf_range(1.6, 2.2))
		# kaplan mührü: dikiş
		if not _stitched and t >= 2.9:
			_stitched = true
			if not _broken and is_instance_valid(c) and pj.live(c):
				_stitch()
		if t > (5.5 if not _broken else 6.5):
			queue_free()

	func _stitch() -> void:
		var foes: Array = pj.enemies_near(c, at, radius + 1.5)
		pj.anim(c, "cross", 1.4)
		if foes.is_empty():
			return   # dikilecek kimse yok: iğneler yerde saplı kalır, sonra söner
		var k := 0
		for i in stt.size():
			if stt[i] == 4:
				tgt[i] = foes[k % foes.size()]
				stt[i] = 5
				due[i] = t + 0.35 + float(k % 12) * 0.03
				k += 1
		Sfx.play("whoosh", at, 0.8)
		var cw: WeakRef = weakref(c)
		var me := self
		for e in foes:
			var ew: WeakRef = weakref(e)
			get_tree().create_timer(0.75).timeout.connect(func():
				var cc = cw.get_ref()
				var x = ew.get_ref()
				if cc == null or x == null or not is_instance_valid(me) or not me.pj.live(x):
					return
				me.pj.st(x, "bind", 2.2)
				x.take_hit(me.pj.inf(cc, load("res://scripts/combat/fx/shiranui_fx_s.gd").ID, 1.6, {"knock": 0.0, "kind": "heavy", "bleed": 3.0, "hitstop": 0.12, "pierce_guard": true}))
				Combat.popup_text(x.global_position + Vector3.UP * 2.4, "Kagenui", Color(0.85, 0.9, 1.0))
				Sfx.play("throw_kunai", x.global_position, 0.9))

	func _put(i: int, p: Vector3, dir: Vector3) -> void:
		var z := dir.normalized() if dir.length() > 0.001 else Vector3.DOWN
		var up := Vector3.UP if absf(z.y) < 0.98 else Vector3.RIGHT
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(z, up), p))

	func _hide(i: int) -> void:
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), pos[i]))
