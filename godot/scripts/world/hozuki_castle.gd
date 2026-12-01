extends RefCounted
## Hōzuki-jō (鬼灯城, "Kızıl Fener Kalesi", Kan Hapishanesi) — Çimen Ülkesi; Kusagakure'nin denetlediği en büyük hapishane.
## Kaynak: Narutopedia "Hōzuki Castle" (2026-12-01): uçurum üstünde, çevresi girdaplarla dolu su (yüzerek kaçan boğulur),
## ölüm tuzakları, arama ışıkları + siren, mahkûmların chakrası Katon: Ten no Rō ile mühürlü; gardiyanlar cop + köpek.
## Görünüş sıfırdan: girdaplı göl, kayalık ada, ada tepesinde sur + kuleler, ortada katlı kale ve tepesinde dev kızıl fener (hōzuki).
const MAP := Vector2(-12900.0, 5750.0)   # Kusagakure'nin (-11380, 4410) kuzeybatısı, düz çimen ova
const LAKE_R := 92.0
const ISLE_R := 46.0
const TOP := 22.0                         # ada platosu (zeminden)
const STONE := Color(0.5, 0.48, 0.45)
const ROCK := Color(0.36, 0.34, 0.32)
const WOOD := Color(0.28, 0.18, 0.12)
const ROOF := Color(0.18, 0.2, 0.24)
const LANT := Color(1.0, 0.42, 0.12)

static var ext: Node3D = null
static var at := Vector3.ZERO
static var lights: Array = []
static var _swirls: Array = []
static var _t := 0.0


static func pos() -> Vector3:
	var p := Game.from_map(MAP)
	p.y = Game.terrain_height(p.x, p.z)
	return p


## Kapının önü (plato, kalenin girişi): kanıt deposu / teslim yeri
static func gate_pos() -> Vector3:
	var p := pos()
	return p + Vector3(0, TOP + 0.2, ISLE_R - 12.0)


## Köprünün kara ayağı (kaçış / bırakılma noktası)
static func shore_pos() -> Vector3:
	var p := pos() + Vector3(0, 0, LAKE_R + 22.0)
	p.y = Game.ground_height(p.x, p.z)
	return p


static func site() -> Dictionary:
	return {"id": "hozuki", "name": "Hōzuki-jō", "x": MAP.x, "y": MAP.y, "r": 6.0}


static func tick(dt: float) -> void:
	if Game.player == null or Game.world == null or Game.profile.is_empty():
		return
	var d: float = Game.player.global_position.distance_to(pos())
	if is_instance_valid(ext) and d > 2600.0:
		drop()
	elif not is_instance_valid(ext) and d < 2000.0:
		_build()
	if not is_instance_valid(ext):
		return
	_t += dt
	# girdaplar döner; arama ışıkları gece göl ve köprüyü tarar
	for i in _swirls.size():
		var s: Node3D = _swirls[i]
		if is_instance_valid(s):
			s.rotation.y -= dt * (0.9 + 0.25 * i)
	var night: bool = Game.world.env.time_of_day < 0.24 or Game.world.env.time_of_day > 0.76
	for i in lights.size():
		var l: SpotLight3D = lights[i]
		if not is_instance_valid(l):
			continue
		l.visible = night or LazyFx.g("Capture").alarm_hozuki()
		var a := _t * 0.35 + i * TAU / lights.size()
		var tgt: Vector3 = pos() + Vector3(cos(a) * LAKE_R * 0.8, 0.5, sin(a) * LAKE_R * 0.8)
		l.look_at(tgt, Vector3.UP)


static func drop() -> void:
	if is_instance_valid(ext):
		ext.queue_free()
	ext = null
	lights = []
	_swirls = []
	for it in Interact.items.duplicate():
		if String(it.get("kind", "")) == "hozuki_gate":
			Interact.items.erase(it)


static func _build() -> void:
	at = pos()
	var b = Builder.new(Game.world, at.x, -at.z, at.y, "HozukiJo")
	b.landscape = false
	ext = b.root
	var rng := RandomNumberGenerator.new()
	rng.seed = 91053
	# ---- göl: sığ çimen ovaya oyulmuş gibi; yüzey, halkadaki en yüksek zeminin biraz üstünde (her yer su altında kalsın)
	var hi := -1e9
	for k in 24:
		var a := TAU * k / 24.0
		for rr in [ISLE_R, LAKE_R * 0.6, LAKE_R]:
			hi = maxf(hi, Game.terrain_height(at.x + cos(a) * rr, at.z + sin(a) * rr) - at.y)
	var wy := hi + 0.6
	var mat = WaterWaves.flat_water_mat(Color(0.12, 0.28, 0.34, 0.9))
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.5
	cm.height = 0.3
	cm.radial_segments = 48
	cm.rings = 1
	cm.material = mat
	var wmi := MeshInstance3D.new()
	wmi.mesh = cm
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(wmi)
	wmi.global_position = at + Vector3(0, wy - 0.15, 0)
	wmi.scale = Vector3(LAKE_R * 2.0, 1.0, LAKE_R * 2.0)
	Game.add_water(wmi, Vector2(at.x, at.z), Vector2(LAKE_R * 2.0, LAKE_R * 2.0), 0.0, at.y + wy, true)
	b.cyl(Vector3(0, wy - 2.5, 0), LAKE_R * 2.0, 0.4, Color(0.05, 0.1, 0.12), false, 40)   # koyu dip (derin su hissi)
	b._grass_clear(at, Vector3(LAKE_R * 2.2, 0.1, LAKE_R * 2.2), 0.0)
	# kıyı: gölün kenarını saran alçak kaya şeridi (yüzeyin ova üstünde kalan kenarını kapatır)
	for k in 30:
		var a2 := TAU * (k + rng.randf() * 0.4) / 30.0
		var rr2 := LAKE_R + rng.randf_range(0.0, 5.0)
		b.boulder(Vector3(cos(a2) * rr2, wy - 1.0, sin(a2) * rr2), Vector3(rng.randf_range(12.0, 18.0), rng.randf_range(4.0, 7.0), rng.randf_range(9.0, 13.0)), ROCK.lightened(0.08).darkened(rng.randf() * 0.15), k, true, rad_to_deg(-a2))
	# girdaplar (kanon: yüzerek kaçan boğulur) — kendi spiral gölgelendiricisi; içine giren aşağı çekilir (Capture)
	for k in 6:
		var a3 := TAU * k / 6.0 + 0.4
		var rr3 := rng.randf_range(ISLE_R + 14.0, LAKE_R - 14.0)
		var sw := _swirl(rng.randf_range(14.0, 22.0))
		b.root.add_child(sw)
		sw.global_position = at + Vector3(cos(a3) * rr3, wy + 0.05, sin(a3) * rr3)
		_swirls.append(sw)
	# ---- ada: sarp kaya kütlesi; tepesi düz plato
	for k in 14:
		var a4 := TAU * k / 14.0
		var rr4 := ISLE_R - rng.randf_range(4.0, 9.0)
		b.crag(Vector3(cos(a4) * rr4, wy - 3.0, sin(a4) * rr4), rng.randf_range(22.0, 30.0), TOP - wy + 4.0 + rng.randf_range(-2.0, 1.5), ROCK.darkened(rng.randf() * 0.2), k, true, rng.randf() * 360.0)
	b.cyl(Vector3(0, (wy + TOP) * 0.5 - 1.0, 0), (ISLE_R - 6.0) * 2.0, TOP - wy + 2.0, ROCK.darkened(0.1), true, 28)
	b.cyl(Vector3(0, TOP - 0.3, 0), (ISLE_R - 5.0) * 2.0, 0.6, STONE.darkened(0.25), true, 28)
	# ---- dış sur: plato kenarında, kapı güneyde (köprü yönü)
	var WR := ISLE_R - 9.0
	var seg := 28
	for k in seg:
		var mid := (k + 0.5) * 360.0 / seg
		if absf(mid - 180.0) < 8.0:
			continue   # kapı boşluğu (n = +WR yönü: 180° = güney)
		var rad := deg_to_rad(mid)
		var L := 2.0 * PI * WR / seg + 0.5
		b.box(Vector3(WR * sin(rad), TOP + 5.0, WR * cos(rad)), Vector3(L, 10.0, 2.6), STONE.darkened(0.05 + (k % 3) * 0.03), mid)
		b.box(Vector3(WR * sin(rad), TOP + 10.4, WR * cos(rad)), Vector3(L, 0.8, 3.4), ROOF, mid)
		if k % 2 == 0:   # mazgal dişleri
			b.box(Vector3((WR + 1.4) * sin(rad), TOP + 11.3, (WR + 1.4) * cos(rad)), Vector3(1.6, 1.2, 0.6), STONE.darkened(0.1), mid, false)
	# kapı: ağır demir kanatlı geçit + üstünde "鬼灯" levhası
	var gz := -WR   # builder'da n ekseni: kuzey +; güney = -WR
	for s in [-1.0, 1.0]:
		b.box(Vector3(s * 5.6, TOP + 6.5, gz), Vector3(3.2, 13.0, 4.0), STONE.darkened(0.12))
	b.box(Vector3(0, TOP + 11.5, gz), Vector3(14.4, 3.0, 4.2), STONE.darkened(0.12))
	b.roof(Vector3(0, TOP + 13.0, gz), Vector3(16.0, 2.6, 6.0), ROOF)
	b.box(Vector3(0, TOP + 10.4, gz - 2.15), Vector3(5.0, 1.6, 0.2), Color(0.12, 0.1, 0.08), 0.0, false)
	b.kanji(Vector3(0, TOP + 10.4, gz - 2.3), "鬼灯", 1.3, Color(0.95, 0.6, 0.25), 0.0)
	for s in [-1.0, 1.0]:   # açık kanatlar (iç tarafa dönük)
		b.box(Vector3(s * 3.6, TOP + 4.0, gz + 2.6), Vector3(0.4, 8.0, 3.6), Color(0.22, 0.22, 0.24), 0.0, false)
	# ---- kuleler (6): sur üstünde, tepede arama ışığı
	for k in 6:
		var a5 := deg_to_rad(30.0 + k * 60.0)
		var tp := Vector3(WR * sin(a5), TOP, WR * cos(a5))
		b.frustum(tp + Vector3(0, 8.0, 0), 9.0, 16.0, STONE.darkened(0.08), true, 10)
		b.box(tp + Vector3(0, 16.6, 0), Vector3(7.0, 1.2, 7.0), WOOD)
		for q in 4:   # köşe direkleri + korkuluk
			var ca := deg_to_rad(45.0 + q * 90.0)
			b.box(tp + Vector3(cos(ca) * 3.0, 18.2, sin(ca) * 3.0), Vector3(0.35, 2.4, 0.35), WOOD, 0.0, false)
		b.roof(tp + Vector3(0, 19.4, 0), Vector3(8.6, 2.6, 8.6), ROOF, k * 60.0)
		var sl := SpotLight3D.new()
		sl.light_color = Color(1.0, 0.96, 0.85)
		sl.light_energy = 14.0
		sl.spot_range = 160.0
		sl.spot_angle = 7.0
		sl.shadow_enabled = false
		b.root.add_child(sl)
		sl.global_position = b.w(tp + Vector3(0, 18.6, 0))
		sl.visible = false
		lights.append(sl)
		b.cyl(tp + Vector3(0, 18.4, 0), 1.1, 0.9, Color(0.25, 0.25, 0.27), false, 10)
	# ---- iç avlu: mahkûmların gündüz gezindiği kum zemin + çevre hücre blokları
	b.cyl(Vector3(0, TOP + 0.05, 0), (WR - 3.0) * 2.0, 0.1, Color(0.62, 0.56, 0.45), false, 28)
	for k in 10:
		var a6 := deg_to_rad(18.0 + k * 36.0)
		if absf(rad_to_deg(a6) - 180.0) < 20.0:
			continue
		var cr := WR - 6.0
		b.box(Vector3(cr * sin(a6), TOP + 3.0, cr * cos(a6)), Vector3(10.0, 6.0, 6.0), STONE.lightened(0.06), rad_to_deg(a6))
		b.roof(Vector3(cr * sin(a6), TOP + 6.0, cr * cos(a6)), Vector3(11.0, 2.0, 7.0), ROOF, rad_to_deg(a6))
		for q in 4:   # parmaklıklı küçük pencereler
			var off := (q - 1.5) * 2.2
			var pp := Vector3(cr * sin(a6), TOP + 3.6, cr * cos(a6)) + Vector3(cos(a6), 0, -sin(a6)) * off - Vector3(sin(a6), 0, cos(a6)) * 3.05
			b.box(pp, Vector3(0.9, 0.7, 0.1), Color(0.08, 0.07, 0.07), rad_to_deg(a6), false)
	# ---- ana kale (tenshu): 3 kat, kıvrık saçaklı; tepesinde dev hōzuki feneri (kalenin adı)
	var floors := [[20.0, 8.0], [15.0, 6.5], [10.0, 5.5]]
	var y := TOP
	for i in floors.size():
		var wdt: float = floors[i][0]
		var hh: float = floors[i][1]
		b.box(Vector3(0, y + hh * 0.5, 4.0), Vector3(wdt, hh, wdt), Color(0.86, 0.83, 0.76) if i > 0 else STONE)
		for q in 4:   # kat bandı + pencereler
			var ya := q * 90.0
			var fwd := Vector3(sin(deg_to_rad(ya)), 0, cos(deg_to_rad(ya)))
			for wq in 3:
				var side := Vector3(fwd.z, 0, -fwd.x) * ((wq - 1) * wdt * 0.28)
				b.box(Vector3(0, y + hh * 0.55, 4.0) + fwd * (wdt * 0.5 + 0.03) + side, Vector3(1.4, 1.6, 0.08), Color(0.15, 0.1, 0.08), ya, false)
		y += hh
		b.box(Vector3(0, y + 0.3, 4.0), Vector3(wdt + 4.0, 0.6, wdt + 4.0), ROOF)
		b.roof(Vector3(0, y + 0.6, 4.0), Vector3(wdt + 3.0, 3.0, wdt + 3.0), ROOF, 0.0)
		b.roof(Vector3(0, y + 0.6, 4.0), Vector3(wdt + 3.0, 3.0, wdt + 3.0), ROOF, 90.0)
		y += 2.4
	_lantern(b, Vector3(0, y + 4.2, 4.0))
	# kale merdiveni: avludan kapıya
	for q in 6:
		b.box(Vector3(0, TOP + 0.25 + q * 0.5, -7.0 - q * 0.9), Vector3(6.0, 0.5, 0.9), STONE.darkened(0.15))
	# ---- köprü: kıyıdan kapıya yükselen taş köprü (rampa) + korkuluk + fenerler
	var n0 := -(LAKE_R + 20.0)
	var n1 := gz - 2.5
	var g0: float = Game.ground_height(at.x, at.z + (LAKE_R + 20.0)) - at.y
	var steps := 14
	for q in steps:
		var t0 := float(q) / steps
		var t1 := float(q + 1) / steps
		var na := lerpf(n0, n1, t0)
		var nb := lerpf(n0, n1, t1)
		var ya2 := lerpf(g0, TOP, t0)
		var yb := lerpf(g0, TOP, t1)
		var ln := Vector2(nb - na, yb - ya2).length()
		var pitch := rad_to_deg(atan2(yb - ya2, nb - na))
		b.box(Vector3(0, (ya2 + yb) * 0.5 - 0.4, (na + nb) * 0.5), Vector3(7.0, 0.8, ln + 0.1), STONE.darkened(0.18), 0.0, true, Vector3(pitch, 0, 0))
		for s in [-1.0, 1.0]:
			b.box(Vector3(s * 3.3, (ya2 + yb) * 0.5 + 0.55, (na + nb) * 0.5), Vector3(0.35, 1.1, ln + 0.1), STONE.darkened(0.28), 0.0, true, Vector3(pitch, 0, 0))
		if q % 3 == 1 and (na + nb) * 0.5 < -ISLE_R:   # köprü ayakları (sudan çıkan sütunlar)
			var ptop := minf(ya2, yb) - 0.9   # döşemenin altında biter
			var pbot := wy - 3.0
			if ptop - pbot > 1.0:
				b.cyl(Vector3(0, (ptop + pbot) * 0.5, (na + nb) * 0.5), 4.2, ptop - pbot, STONE.darkened(0.3), true, 10)
	for q in [2, 6, 10]:
		var nq := lerpf(n0, n1, float(q) / steps)
		var yq := lerpf(g0, TOP, float(q) / steps)
		for s in [-1.0, 1.0]:
			b.cyl(Vector3(s * 3.3, yq + 1.6, nq), 0.3, 2.0, WOOD, false, 6)
			b.sphere(Vector3(s * 3.3, yq + 2.8, nq), Vector3(0.7, 0.9, 0.7), LANT, 10)
	b.interact(Vector3(0, TOP + 0.4, gz - 6.0), 7.0, "hozuki_gate", LazyFx.g("Lang").t("[F] Hōzuki-jō kapısı"))
	b.finish()


## Dev hōzuki (fener çiçeği) feneri: kabarık, damarlı turuncu kese + tepe sapı + içinden ışık
static func _lantern(b, c: Vector3) -> void:
	b.sphere(c, Vector3(6.4, 7.4, 6.4), LANT, 16)
	for q in 5:   # beş damar (kesenin dilimleri)
		var a := q * 72.0
		b.box(c + Vector3(sin(deg_to_rad(a)) * 3.05, 0, cos(deg_to_rad(a)) * 3.05), Vector3(0.3, 6.6, 0.3), LANT.darkened(0.35), a, false)
	b.cone(c + Vector3(0, 3.6, 0), 2.2, 1.8, Color(0.3, 0.35, 0.18), 8)
	b.cyl(c + Vector3(0, 5.0, 0), 0.35, 1.6, Color(0.3, 0.35, 0.18), false, 6)
	var ol := OmniLight3D.new()
	ol.light_color = Color(1.0, 0.55, 0.2)
	ol.light_energy = 3.0
	ol.omni_range = 40.0
	b.root.add_child(ol)
	ol.global_position = b.w(c)


## Girdap: kendi spiral gölgelendiricisi (köpüklü kollar merkeze doğru kıvrılır, ortası koyu)
static var _swirl_mat: ShaderMaterial = null
static func _swirl(r: float) -> MeshInstance3D:
	if _swirl_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float arms = 4.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.y, p.x);
	float s = sin(a * arms + log(r + 0.04) * 9.0 + TIME * 3.0);
	float foam = smoothstep(0.55, 0.95, s) * smoothstep(1.0, 0.45, r) * smoothstep(0.02, 0.2, r);
	float core = smoothstep(0.35, 0.0, r);
	vec3 col = mix(vec3(0.03, 0.08, 0.1), vec3(0.75, 0.85, 0.88), foam);
	ALBEDO = col;
	ALPHA = clamp(foam * 0.85 + core * 0.9 + (1.0 - r) * 0.15, 0.0, 1.0) * smoothstep(1.0, 0.8, r);
}"""
		_swirl_mat = ShaderMaterial.new()
		_swirl_mat.shader = sh
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 2.0, r * 2.0)
	pm.material = _swirl_mat
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("r", r)
	return mi


## Oyuncu bir girdabın içinde mi (yüzerek kaçış): Capture boğulmayı uygular
static func in_swirl(p: Vector3) -> bool:
	for s in _swirls:
		if is_instance_valid(s) and Vector2(p.x - s.global_position.x, p.z - s.global_position.z).length() < float(s.get_meta("r", 10.0)) * 0.8 and absf(p.y - s.global_position.y) < 3.0:
			return true
	return false
