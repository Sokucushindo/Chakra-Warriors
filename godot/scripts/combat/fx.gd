extends Node
## Görsel efektler (autoload "FX"): GPU parçacıkları, şok dalgaları, ışık çakmaları, iz efektleri.

var tex_soft: ImageTexture
var tex_spark: ImageTexture
var tex_smoke: ImageTexture
var tex_ring: ImageTexture
var tex_leaf: ImageTexture
var tex_flame: ImageTexture   # chakra alev dili: sivri uçlu damla, yumuşak kenar
var tex_water: ImageTexture   # Storm su parçası: sivri tırtıklı kenar, 3 düz ton, beyaz akış çizgileri
var _mats = {}


func _ready() -> void:
	tex_soft = _radial(64, 2.2)
	tex_spark = _spark()
	tex_smoke = _smoke()
	tex_ring = _ring()
	tex_leaf = _leaf()
	tex_water = _water_chunk()
	tex_flame = _flame_tongue()


# ------------------------------------------------------------------ dokular
## Naruto Storm su parçası: soluk camgöbeği kütle, kenarı keskin sivri dillerle tırtıklı (yuvarlak topak/duman değil),
## içte açık-koyu düz ton lekeleri, üst kenara yakın beyaz kavisli akış çizgileri, ince açık kontur yok
func _water_chunk() -> ImageTexture:
	# Storm su kütlesi: tombul, kenarı dalgalı/kıvrık (metaball) su öbeği — sivri dil yok (alev gibi okunuyordu);
	# içte açık-orta-koyu düz yüzey lekeleri, kıvrık beyaz akış çizgileri, kenardan kopmuş birkaç damla
	var S = 128
	var img = Image.create(S, S, false, Image.FORMAT_RGBA8)
	var balls = [[Vector2(0.0, 0.0), 0.36], [Vector2(-0.34, 0.1), 0.24], [Vector2(0.33, -0.05), 0.26], [Vector2(-0.1, -0.32), 0.22],
		[Vector2(0.18, 0.3), 0.2], [Vector2(-0.4, -0.22), 0.14], [Vector2(0.45, 0.28), 0.12]]
	var drops = [[Vector2(-0.72, 0.42), 0.06], [Vector2(0.7, -0.5), 0.05], [Vector2(0.62, 0.62), 0.045], [Vector2(-0.6, -0.62), 0.04]]
	var light = Color(0.84, 0.95, 1.0)
	var mid = Color(0.55, 0.8, 0.95)
	var dark = Color(0.36, 0.62, 0.84)
	for y in S:
		for x in S:
			var p = Vector2((x + 0.5) / S * 2.0 - 1.0, (y + 0.5) / S * 2.0 - 1.0)
			var f = 0.0
			for bb in balls:
				f += bb[1] * bb[1] / maxf(0.0001, p.distance_squared_to(bb[0]))
			var dr = false
			for dd in drops:
				if p.distance_to(dd[0]) < dd[1]:
					dr = true
			if f < 1.0 and not dr:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# düz yüzeyler: açıya göre kesik bölgeler (fasetli su), üst-sol aydınlık
			var t = clampf(0.5 - p.y * 0.45 - p.x * 0.25 + 0.2 * sign(sin(p.x * 5.0 + p.y * 7.0)), 0.0, 1.0)
			var col = dark if t < 0.32 else (mid if t < 0.68 else light)
			if not dr and sin(f * 3.2 + p.x * 4.0) > 0.94 and t > 0.25:
				col = Color(1, 1, 1)   # kıvrık beyaz akış çizgisi
			if dr:
				col = light
			img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
	return ImageTexture.create_from_image(img)


func _radial(s: int, p: float) -> ImageTexture:
	var img = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var d = Vector2(x - s * 0.5 + 0.5, y - s * 0.5 + 0.5).length() / (s * 0.5)
			var a = pow(clampf(1.0 - d, 0, 1), p)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _spark() -> ImageTexture:
	var w = 16; var h = 64
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u = absf(x - w * 0.5 + 0.5) / (w * 0.5); var v = absf(y - h * 0.5 + 0.5) / (h * 0.5)
			img.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - u, 0, 1), 2.0) * pow(clampf(1.0 - v, 0, 1), 0.8)))
	return ImageTexture.create_from_image(img)


## Chakra alev dili (anime chakra aurası): altta tombul, yukarı doğru incelip sivrilen, hafif kıvrık damla; içi dolu, kenarı yumuşak
func _flame_tongue() -> ImageTexture:
	var w = 32; var h = 64
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var v = 1.0 - float(y) / float(h - 1)          # 0 alt, 1 üst
			var cx = 0.5 + sin(v * 3.0) * 0.06 * v           # uca doğru hafif kıvrım
			var half = 0.42 * pow(clampf(1.0 - v, 0.0, 1.0), 0.7) * smoothstep(0.0, 0.18, v + 0.05)
			var u = absf(float(x) / float(w - 1) - cx)
			var a = clampf(1.0 - smoothstep(half * 0.6, half + 0.02, u), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _smoke() -> ImageTexture:
	var s = 64
	var img = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var n = FastNoiseLite.new()
	n.frequency = 0.08
	for y in s:
		for x in s:
			var d = Vector2(x - s * 0.5, y - s * 0.5).length() / (s * 0.5)
			var a = clampf(1.0 - d, 0, 1)
			a = pow(a, 1.3) * (0.65 + 0.35 * n.get_noise_2d(x, y))
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a * 1.4, 0, 1)))
	return ImageTexture.create_from_image(img)


func _ring() -> ImageTexture:
	var s = 128
	var img = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var d = Vector2(x - s * 0.5, y - s * 0.5).length() / (s * 0.5)
			var a = exp(-pow((d - 0.85) * 9.0, 2.0))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _leaf() -> ImageTexture:
	# yaprak silüeti: iki ucu sivri, yatay; ortada koyu damar, kenara doğru hafif koyulaşma, kısa sap
	var s = 64
	var img = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var u = (x - s * 0.5) / (s * 0.46); var v = (y - s * 0.5) / (s * 0.5)
			var half = pow(maxf(0.0, 1.0 - u * u), 0.75) * (0.62 + 0.12 * u)
			var a = 1.0 - smoothstep(half - 0.06, half, absf(v))
			if u < -1.0 and u > -1.22 and absf(v) < 0.05:
				a = 1.0   # sap
			var sh = 1.0 - 0.25 * smoothstep(0.2, 1.0, absf(v) / maxf(half, 0.01))
			if absf(v) < 0.035 and absf(u) < 0.9:
				sh *= 0.72   # orta damar
			elif absf(absf(v) - absf(u + 0.6) * 0.5 + 0.0) < 0.03 and u > -0.6 and u < 0.7 and absf(v) < half * 0.8:
				sh *= 0.85   # yan damarlar
			img.set_pixel(x, y, Color(sh, sh, sh, a))
	return ImageTexture.create_from_image(img)


func _draw_mat(tex: Texture2D, additive: bool, billboard := BaseMaterial3D.BILLBOARD_PARTICLES) -> StandardMaterial3D:
	var key = "%s_%s_%d" % [tex.get_instance_id(), additive, billboard]
	if _mats.has(key):
		return _mats[key]
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = billboard
	m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	m.no_depth_test = false
	_mats[key] = m
	return m


func _gradient(cols: Array) -> GradientTexture1D:
	var g = Gradient.new()
	var offs = PackedFloat32Array()
	var cc = PackedColorArray()
	for i in cols.size():
		offs.append(float(i) / maxf(1.0, cols.size() - 1))
		cc.append(cols[i])
	g.offsets = offs
	g.colors = cc
	var t = GradientTexture1D.new()
	t.gradient = g
	return t


func _curve(points: Array) -> CurveTexture:
	var c = Curve.new()
	for p in points:
		c.add_point(Vector2(p[0], p[1]))
	var t = CurveTexture.new()
	t.curve = c
	return t


## Renk rampasına göre cel topak parlaklığı: sıcak/doygun renkler (alev, enerji) parlar, gri duman parlamaz
func _auto_glow(cfg: Dictionary) -> float:
	var cols: Array = cfg.get("colors", [Color.WHITE])
	var c: Color = cols[mini(1, cols.size() - 1)]
	return 1.1 if c.s > 0.55 and c.v > 0.7 else 1.0


func _auto_outline(cfg: Dictionary) -> Color:
	var cols: Array = cfg.get("colors", [Color.WHITE])
	var c: Color = cols[mini(1, cols.size() - 1)]
	return Color.from_hsv(c.h, minf(1.0, c.s + 0.2), c.v * 0.28)


## Renk rampası ateş mi: rampadaki renklerden biri doygun sıcak renk (soluk kum/toz/ten ateş sayılmaz — kum tozu ateş topu oluyordu)
func warm_ramp(cols: Array) -> bool:
	for c in cols:
		if c is Color and c.r > c.b + 0.3 and c.r > 0.7 and c.g > 0.2 and c.s > 0.55:
			return true
	return false


## Genel amaçlı tek seferlik parçacık patlaması
var _burst_res := {}
var _bdbg := {}  # HPROF
## Kameranın görmediği kısa efektler kurulmaz (2026-12-03, kalabalık savaş): ekran dışı (r m pay ile) ya da 60 m'den uzak.
## Oyuncunun yakını (8 m) hep çizilir. Yalnız çizim; hasar / durum etkisi çağıranda işlenir
var _seen_f := -1
var _seen_pl: Array = []
var _seen_cp := Vector3.ZERO
func _refresh_seen_cache() -> void:
	var f := Engine.get_process_frames()
	if f != _seen_f:
		_seen_f = f
		var cam := get_viewport().get_camera_3d()
		_seen_pl = cam.get_frustum() if cam != null else []
		_seen_cp = cam.global_position if cam != null else Vector3.ZERO


## Kısa efekt ışığının etki küresi görünür olabilir mi (kamera / oyuncu yakını hep evet; bölgesi tamamen ekran dışıysa hayır)
func _short_light_relevant(pos: Vector3, rng: float) -> bool:
	_refresh_seen_cache()
	if _seen_pl.is_empty():
		return true
	var r := maxf(0.0, rng) + 4.0
	var near := r + 15.0
	if _seen_cp.distance_squared_to(pos) <= near * near:
		return true
	var pl = Game.player
	if is_instance_valid(pl):
		var protect := r + 8.0
		if pl.global_position.distance_squared_to(pos) <= protect * protect:
			return true
	for plane in _seen_pl:
		if plane.distance_to(pos) > r:
			return false
	return true


func seen(pos: Vector3, r := 2.0) -> bool:
	_refresh_seen_cache()
	if _seen_pl.is_empty():
		return true
	if Game.player != null and Game.player.global_position.distance_squared_to(pos) < 64.0:
		return true
	if _seen_cp.distance_squared_to(pos) > 3600.0:
		return false
	for pl in _seen_pl:
		if pl.distance_to(pos) > r:
			return false
	return true


func burst(pos: Vector3, cfg: Dictionary) -> GPUParticles3D:
	# cel bulut topakları (konturlu düz kart) -> 3B yumuşak topak (kullanıcı: 2D efekt yok). Kıvılcım/doku sprite'ları aynen kalır.
	if cfg.get("cel", false) and (cfg.get("tex", null) == null or cfg.get("tex") == tex_smoke) and not cfg.get("local", false):
		var cols: Array = cfg.get("colors", [Color.WHITE, Color(1, 1, 1, 0)])
		var c0: Color = cols[0]
		var c3 = cfg.duplicate()
		c3["size"] = float(cfg.get("size", 1.0)) * 0.75
		c3["emit"] = float(cfg.get("hot", 0.0)) > 0.35 or FX.warm_ramp(cols)
		return puff3d(pos, c3)
	# düğüm havuzu (2026-11-28): kısa, tek atımlık, sahneye serbest bırakılan patlamalar (kıvılcım, kan, toz...) bitince silinmez,
	# gizlenip aynı ayarlı bir sonraki patlamada yeniden kullanılır. Saniyede ~150 parçacık düğümü kurulup siliniyordu
	# (silme kuyruğu ana çekirdeğin ~%6'sı). Ebeveyne bağlı / sürekli / uzun ömürlü olanlar eskisi gibi kurulur ve silinir.
	var poolable: bool = not cfg.has("parent") and not cfg.get("local", false) and float(cfg.get("explosive", 0.95)) >= 0.9 and float(cfg.get("life", 0.6)) <= 1.2
	if poolable and not seen(pos, 2.0 + float(cfg.get("radius", 0.2)) + float(cfg.get("vmax", 6.0)) * float(cfg.get("life", 0.6)) * 0.5):
		return null
	# yön 16'lık ızgaraya yuvarlanır (2026-12-03 ölçüm: her vuruşta farklı sıçrama yönü anahtarı değiştiriyor, havuz ve ortak
	# malzeme hiç tutmuyordu — 40 sn yakın dövüşte 2204 yeni parçacık düğümü). Gözle fark edilmez.
	if poolable and cfg.has("dir"):
		var dv: Vector3 = cfg["dir"]
		if dv.length_squared() > 0.0001:
			cfg = cfg.duplicate()
			cfg["dir"] = (dv.normalized() * 2.0).round().normalized() if (dv.normalized() * 2.0).round() != Vector3.ZERO else Vector3.UP
	var pkey := cfg.hash() if poolable else 0
	if poolable:
		var old := _take_burst(pkey, pos)
		if old != null:
			return old
	if OS.has_environment("BURSTDBG"):  # HPROF
		var stq := get_stack()  # HPROF
		var kq := ("%s:%d" % [String(stq[1]["source"]).get_file(), stq[1]["line"]]) if stq.size() > 1 else "?"  # HPROF
		if stq.size() > 2 and String(stq[1]["source"]).ends_with("fx.gd"): kq += " < %s:%d" % [String(stq[2]["source"]).get_file(), stq[2]["line"]]  # HPROF
		kq += " pool=%s" % str(poolable)  # HPROF
		_bdbg[kq] = int(_bdbg.get(kq, 0)) + 1  # HPROF
	var p = GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = cfg.get("explosive", 0.95)
	p.amount = cfg.get("amount", 24)
	p.lifetime = cfg.get("life", 0.6)
	p.fixed_fps = 60
	p.local_coords = cfg.get("local", false)
	# kaynak önbelleği (2026-11-27, 30 kişilik savaş profili: saniyede ~150 patlama, her biri yeni parçacık malzemesi + renk ve
	# eğri dokusu + kart ağı kurup ölünce siliyordu). Aynı ayarlı patlama aynı kaynakları paylaşır; görünüş birebir aynı.
	var ck := cfg
	if cfg.has("parent"):
		ck = cfg.duplicate()
		ck.erase("parent")
	var hk := ck.hash()
	var ce = _burst_res.get(hk)
	var pm: ParticleProcessMaterial
	var q: QuadMesh
	if ce != null:
		pm = ce[0]
		q = ce[1]
		p.process_material = pm
		p.draw_pass_1 = q
	else:
		pm = ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = cfg.get("radius", 0.2)
		pm.direction = cfg.get("dir", Vector3.UP)
		pm.spread = cfg.get("spread", 180.0)
		pm.initial_velocity_min = cfg.get("vmin", 2.0)
		pm.initial_velocity_max = cfg.get("vmax", 6.0)
		pm.gravity = cfg.get("gravity", Vector3.ZERO)
		pm.damping_min = cfg.get("damp", 2.0)
		pm.damping_max = cfg.get("damp", 2.0) * 1.5
		pm.scale_min = cfg.get("smin", 0.5)
		pm.scale_max = cfg.get("smax", 1.0)
		pm.angle_min = cfg.get("angle_min", 0.0); pm.angle_max = cfg.get("angle_max", 360.0)
		pm.angular_velocity_min = cfg.get("spin", 0.0) * -1.0
		pm.angular_velocity_max = cfg.get("spin", 0.0)
		pm.color_ramp = _gradient(cfg.get("colors", [Color(1, 1, 1, 1), Color(1, 1, 1, 0)]))
		pm.scale_curve = _curve(cfg.get("scale_curve", [[0.0, 0.6], [0.3, 1.0], [1.0, 0.8]]))
		if cfg.has("orbit"):
			pm.orbit_velocity_min = cfg["orbit"]; pm.orbit_velocity_max = cfg["orbit"] * 1.4
		if cfg.has("tangent"):
			pm.tangential_accel_min = cfg["tangent"]; pm.tangential_accel_max = cfg["tangent"]
		p.process_material = pm
		q = QuadMesh.new()
		q.size = Vector2.ONE * cfg.get("size", 1.0)
		var tex: Texture2D = cfg.get("tex", tex_soft)
		var bb: int = cfg.get("billboard", BaseMaterial3D.BILLBOARD_PARTICLES)
		# sert kenarlı cel topak: açıkça istenirse ya da (duman dokusu + karışımlı) tüm eski duman/alev çağrıları
		var cel: bool = cfg.get("cel", (tex == tex_smoke or tex == tex_soft) and not cfg.get("add", true))
		if cel:
			q.material = VFX.mat_puff(cfg.get("glow", _auto_glow(cfg)), cfg.get("hot", 0.0), cfg.get("outline_col", _auto_outline(cfg)),
				cfg.get("rough", 0.32), cfg.get("shade", 0.3), cfg.get("stretch", 1.0), cfg.get("outline", 0.07))
			p.draw_pass_1 = q
		elif tex == tex_spark:
			q.size = Vector2(0.12, 0.6) * cfg.get("size", 1.0)
			pm.particle_flag_align_y = true
			bb = BaseMaterial3D.BILLBOARD_DISABLED
		if not cel:
			q.material = _draw_mat(tex, cfg.get("add", true), bb)
		p.draw_pass_1 = q
		# savaş ortasında tüm önbelleği / havuzu boşaltma (tek karede toplu silme + yeniden kurma takılması): yeni anahtar başına en çok bir eski kaynak düşer
		if _burst_res.size() >= 600:
			var victim = null
			for k in _burst_res:
				victim = k
				break
			if victim != null:
				_burst_res.erase(victim)
		_burst_res[hk] = [pm, q]
	var vr = 20.0 + float(cfg.get("radius", 0.2)) * 1.5   # geniş yayılımlı bulutlar (Kirin fırtınası) kenarda kırpılmasın
	p.visibility_aabb = AABB(Vector3(-vr, -vr, -vr), Vector3(vr, vr, vr) * 2.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var parent: Node = cfg.get("parent", get_tree().current_scene)
	parent.add_child(p)
	if p.local_coords and parent != get_tree().current_scene:
		p.position = pos
	else:
		p.global_position = pos
	p.emitting = true
	if poolable:
		_burst_return(p, pkey)
	else:
		free_after(p)
	return p


var _burst_pool := {}     # ayar özeti -> [gizli, yeniden kullanılacak parçacık düğümleri]
var _burst_pooled := 0
var _burst_scene_id := 0


## Sahne değişince (ana sahne yenilendi) eski sahnenin gizli parçacıkları bırakılır; kare başına değil, yalnız değişimde
func _sync_burst_scene() -> void:
	var sc := get_tree().current_scene
	var sid := sc.get_instance_id() if is_instance_valid(sc) else 0
	if sid == _burst_scene_id:
		return
	_burst_scene_id = sid
	for pl in _burst_pool.values():
		for n in pl:
			if is_instance_valid(n) and not n.is_queued_for_deletion():
				n.queue_free()
	_burst_pool.clear()
	_burst_pooled = 0


## Havuzdan aynı ayarlı gizli parçacığı al (boşalan kova silinir: anahtar sayısı gerçek havuz sayısı kalır)
func _take_burst(pkey: int, pos: Vector3) -> GPUParticles3D:
	_sync_burst_scene()
	var pl = _burst_pool.get(pkey)
	if pl == null:
		return null
	while not pl.is_empty():
		var old = pl.pop_back()
		_burst_pooled = maxi(0, _burst_pooled - 1)
		if pl.is_empty():
			_burst_pool.erase(pkey)
		if not is_instance_valid(old) or old.is_queued_for_deletion():
			continue
		if not old.is_inside_tree() or old.get_parent() != get_tree().current_scene:
			old.queue_free()
			continue
		old.global_position = pos
		old.one_shot = true
		old.visible = true
		old.restart()
		old.emitting = true
		_burst_return(old, pkey)
		return old
	_burst_pool.erase(pkey)
	return null


func _burst_return(p: GPUParticles3D, pkey: int) -> void:
	var id := p.get_instance_id()
	get_tree().create_timer(p.lifetime * (2.0 - p.explosiveness) + 0.4, false).timeout.connect(func():
		var o = instance_from_id(id)
		if o == null or o.is_queued_for_deletion():
			return
		_sync_burst_scene()
		if _burst_pooled >= 800 or not o.is_inside_tree() or o.get_parent() != get_tree().current_scene:
			o.queue_free()
			return
		var pl = _burst_pool.get(pkey)
		if pl == null:
			if _burst_pool.size() >= 600:
				o.queue_free()
				return
			pl = []
			_burst_pool[pkey] = pl
		if pl.size() >= 64:   # 8 / 32 kalabalık savaşta yetmiyordu (aynı anda çok vuruş: kan sıçraması yeniden kuruluyordu)
			o.queue_free()
			return
		o.emitting = false
		o.visible = false
		pl.append(o)
		_burst_pooled += 1)


## Genişleyen halka (yere paralel ya da kameraya dönük) — sert kenarlı anime şok dalgası
func ring(pos: Vector3, col: Color, size := 4.0, dur := 0.35, flat := true, normal := Vector3.UP) -> void:
	if dur <= 1.2 and not seen(pos, size + 1.0):
		return
	VFX.shockwave(pos, col, size, dur, flat, normal)


## Anlık çarpma flaşı: yumuşak beyaz küre yerine sivri anime yıldız
func flash_sphere(pos: Vector3, col: Color, size := 2.0, dur := 0.25) -> void:
	VFX.star(pos, col, size * 1.1, maxf(0.14, dur * 0.8))


## Geçici nokta ışık (patlamalar, jutsu parıltısı)
func light(pos: Vector3, col: Color, energy := 4.0, rng := 10.0, dur := 0.3) -> void:
	# efekt ışıkları sahneyi beyaza boğmasın (özellikle gece): yumuşak, kısa menzil
	energy = minf(energy * 0.28, 1.6)
	rng *= 0.7
	# kalabalık savaşta etki alanı tamamen ekran dışında kalan kısa flaş hiç kurulmaz
	var crowded: bool = Enemy._crowd_n >= 14 and Engine.get_physics_frames() - Enemy._crowd_pf < 30
	if crowded and dur <= 0.35 and not _short_light_relevant(pos, rng):
		return
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	get_tree().current_scene.add_child(l)
	l.global_position = pos
	var tw = l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(l.queue_free)


# ------------------------------------------------------------------ hazır efektler
## Kan: vuruş yönünde sıçrayan koyu kırmızı damlalar (yerçekimli) + kısa sis; yere düşen leke bir süre kalır.
## amount 0..1 (darbenin şiddeti). Ayarlar > Kan kapalıysa hiçbir şey yapmaz.
func blood(pos: Vector3, dir: Vector3, amount := 0.5) -> void:
	if not bool(Game.settings.get("blood", true)):
		return
	amount = snappedf(clampf(amount, 0.15, 1.0), 0.25)   # dört kademe: parçacık havuzu / ortak malzeme tutsun
	var d = dir.normalized() if dir.length() > 0.05 else Vector3.UP
	d = (d + Vector3.UP * 0.35).normalized()
	# sıçrama: koyu kan damlaları, yerçekimiyle yay çizip düşer
	burst(pos, {"amount": int(14 + 26 * amount), "life": 0.7, "size": 0.15, "vmin": 2.0, "vmax": 5.0 + 3.0 * amount, "dir": d, "spread": 30.0,
		"gravity": Vector3(0, -16.0, 0), "damp": 0.3, "add": false, "cel": false, "tex": tex_soft, "smin": 0.5, "smax": 1.3,
		"colors": [Color(0.5, 0.0, 0.02, 1.0), Color(0.36, 0.0, 0.015, 1.0), Color(0.22, 0.0, 0.01, 0.0)], "explosive": 1.0})
	burst(pos, {"amount": int(4 + 5 * amount), "life": 0.35, "size": 0.38 * (0.6 + amount), "vmin": 0.6, "vmax": 1.6, "dir": d, "spread": 40.0,
		"damp": 3.0, "add": false, "cel": false, "tex": tex_soft,
		"colors": [Color(0.42, 0.0, 0.02, 0.7), Color(0.28, 0.0, 0.01, 0.0)]})
	var space = get_viewport().get_world_3d().direct_space_state
	var ground = func(gp: Vector2, top: float) -> float:
		var gy = Game.ground_height(gp.x, gp.y)
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(gp.x, top, gp.y), Vector3(gp.x, gy - 1.0, gp.y), 1))
		return maxf(gy, float(hit["position"].y)) if not hit.is_empty() else gy
	# damlalar yere iner: sıçrama yönünde birkaç küçük leke (düşüş süresi kadar gecikmeli) + ana gölcük
	var hd = Vector2(d.x, d.z).normalized() if Vector2(d.x, d.z).length() > 0.05 else Vector2.ZERO
	var drops = int(2 + 5 * amount)
	# kalabalıkta leke tavanı: saniyede ~25 (40 sn yakın dövüşte 3153 leke düğümü kuruluyordu)
	var now := Time.get_ticks_msec()
	if now - _bd_t0 > 1000:
		_bd_t0 = now
		_bd_n = 0
	if _bd_n > 25:
		drops = 0
	_bd_n += drops + 1
	for i in drops:
		var dist = randf_range(0.3, 1.6) * (0.6 + amount)
		var gp = Vector2(pos.x, pos.z) + hd * dist + Vector2(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35))
		var gy = ground.call(gp, pos.y + 0.5)
		var delay = clampf(sqrt(maxf(0.0, pos.y - gy) / 8.0), 0.12, 0.5) + dist * 0.05
		get_tree().create_timer(delay).timeout.connect(_blood_decal.bind(Vector3(gp.x, gy + 0.025, gp.y), randf_range(0.12, 0.28) * (0.7 + amount)))
	var gp0 = Vector2(pos.x, pos.z) + hd * 0.5
	get_tree().create_timer(0.35).timeout.connect(_blood_decal.bind(Vector3(gp0.x, ground.call(gp0, pos.y + 0.5) + 0.02, gp0.y), 0.45 + amount * 0.6))
	# yaradan süzülen birkaç damla: düz aşağı, yavaş
	if amount > 0.35:
		burst(pos + Vector3(0, -0.1, 0), {"amount": 3, "life": 0.9, "size": 0.07, "vmin": 0.0, "vmax": 0.4, "dir": Vector3.DOWN, "spread": 10.0,
			"gravity": Vector3(0, -9.0, 0), "damp": 0.0, "add": false, "cel": false, "tex": tex_soft, "explosive": 0.3,
			"colors": [Color(0.45, 0.0, 0.02, 1.0), Color(0.3, 0.0, 0.01, 1.0)]})


## Kan gölcüğü dokusu: birkaç metaball'dan düzensiz, keskin kenarlı sıvı birikintisi; kenarı biraz koyu,
## üstte ıslak parlama lekesi (yumuşak bulanık leke kar tanesi gibi duruyordu). 4 çeşit önbellekte.
var _puddle_tex: Array = []
func _puddle(i: int) -> Texture2D:
	if _puddle_tex.is_empty():
		var rng = RandomNumberGenerator.new()
		rng.seed = 7731
		for v in 4:
			var N = 128
			var img = Image.create(N, N, false, Image.FORMAT_RGBA8)
			var balls = [[Vector2(0.5, 0.5), 0.13]]
			for k in 6 + v:
				var a = rng.randf() * TAU
				var d = rng.randf_range(0.06, 0.2)
				balls.append([Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * d, rng.randf_range(0.04, 0.09)])
			for k in 4:   # ana gölden kopmuş küçük damlalar
				var a = rng.randf() * TAU
				balls.append([Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * rng.randf_range(0.3, 0.38), rng.randf_range(0.015, 0.025)])
			var hl = Vector2(0.42, 0.4)
			for y in N:
				for x in N:
					var p = Vector2(x + 0.5, y + 0.5) / N
					var f = 0.0
					for bb in balls:
						f += bb[1] * bb[1] / maxf(0.0001, p.distance_squared_to(bb[0]))
					var al = clampf((f - 1.0) / 0.25, 0.0, 1.0) * clampf((0.5 - maxf(absf(p.x - 0.5), absf(p.y - 0.5))) / 0.04, 0.0, 1.0)
					if al <= 0.0:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
						continue
					var rim = clampf((f - 1.0) / 1.2, 0.0, 1.0)
					var c = lerpf(0.55, 1.0, rim)
					var shine = clampf(1.0 - p.distance_to(hl) / 0.09, 0.0, 1.0) * clampf((f - 2.0) / 2.0, 0.0, 1.0)
					img.set_pixel(x, y, Color(c + shine * 1.4, c + shine * 0.9, c + shine * 0.9, al))
			_puddle_tex.append(ImageTexture.create_from_image(img))
	return _puddle_tex[i % _puddle_tex.size()]


## Kan lekeleri: ceset kalkmadan silinmez (ceset en fazla 90 sn kalır → leke 100 sn), en eski leke üst sınırda söner
var _blood_list: Array = []
var _bd_t0 := 0
var _bd_n := 0
func _blood_decal(p: Vector3, r: float, life := 100.0) -> Node3D:
	# üst sınırda en eski leke silinmez, yeni leke olarak yeniden kullanılır (düğüm kurma / silme yok: 2026-12-03 savaş profili)
	var mi: Decal = null
	if _blood_list.size() > 160:
		var old = _blood_list.pop_front()
		if is_instance_valid(old) and old.is_inside_tree() and not old.is_queued_for_deletion():
			mi = old
			var otw = (mi.get_meta("tw") if mi.has_meta("tw") else null)
			if otw is Tween and otw.is_valid():
				otw.kill()
		elif is_instance_valid(old):
			old.queue_free()
	if mi == null:
		# Decal: eğimli kumu/taşı sarar (düz quad zemine gömülüp yarım kalıyordu)
		mi = Decal.new()
		mi.cull_mask = 1 | 2   # 2: köy zemini/çimen örtüleri ve yapılar (Builder meshleri katman 2: kan orada görünmüyordu)
		mi.upper_fade = 0.3
		mi.lower_fade = 0.3
		get_tree().current_scene.add_child(mi)
	mi.texture_albedo = _puddle(randi())
	mi.modulate = Color(0.4, 0.01, 0.025, 0.97)
	mi.size = Vector3(r * randf_range(1.1, 1.5) * 2.0, 1.2, r * 2.0)
	mi.global_position = p
	mi.rotation.y = randf() * TAU
	_blood_list.append(mi)
	# sıvı yayılır: küçük başlayıp yavaşça genişler
	mi.scale = Vector3.ONE * 0.35
	var tw = mi.create_tween()
	mi.set_meta("tw", tw)
	tw.tween_property(mi, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if life > 0.0:
		tw.tween_interval(life)
		tw.tween_property(mi, "modulate:a", 0.0, 3.0)
		tw.tween_callback(func():
			_blood_list.erase(mi)
			mi.queue_free())
	return mi


## Cesedin altında yavaşça yayılan büyük kan gölü; ceset kalkınca söner (sahibi: corpse)
func blood_pool(corpse: Node3D, r := 1.3) -> void:
	if not bool(Game.settings.get("blood", true)) or not is_instance_valid(corpse):
		return
	var p = corpse.global_position
	var mi = _blood_decal(Vector3(p.x, Game.ground_height(p.x, p.z) + 0.1, p.z), r, 0.0)
	mi.scale = Vector3.ONE * 0.15
	var tw = mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	corpse.tree_exiting.connect(func():
		if is_instance_valid(mi):
			var t2 = mi.create_tween()
			t2.tween_interval(8.0)
			t2.tween_property(mi, "modulate:a", 0.0, 3.0)
			t2.tween_callback(func():
				_blood_list.erase(mi)
				mi.queue_free()))


func dust(pos: Vector3, s := 1.0) -> void:
	# 3B toz (kullanıcı: "2D efektler iğrenç"): yerden yana yayılıp büyüyen, sönen yumuşak toz topakları (sprite kart değil)
	puff3d(pos + Vector3.UP * 0.15, {"amount": int(5 * s) + 3, "life": 0.7, "size": 0.55 * s, "radius": 0.45 * s, "vmin": 1.5, "vmax": 4.0 * s,
		"dir": Vector3.UP, "spread": 80.0, "damp": 4.5, "gravity": Vector3(0, -0.5, 0),
		"col": Color(0.86, 0.8, 0.68), "grow": 1.8})


## Anime "puf" bulutu (Kawarimi, çağırma, gölge klon): 3B kabarık beyaz topaklar (eskiden düz cel sprite + yıldız kartı)
func smoke_puff(pos: Vector3, s := 1.0, n := 14) -> void:
	# katmanlı sis (kullanıcı: daha gerçekçi): ani kabaran yoğun çekirdek, yerde dışa yayılan alçak sis halkası,
	# yavaşça yükselip aşınan ince tutamlar. Renk: üstü beyaz, altı hafif mavi-gri (toon gölge shader'da).
	var mist = [Color(0.98, 0.98, 1.0, 1.0), Color(0.93, 0.94, 0.97, 0.85), Color(0.86, 0.88, 0.92, 0.55), Color(0.82, 0.84, 0.9, 0.0)]
	puff3d(pos, {"amount": n, "life": 0.9, "size": 1.3 * s, "radius": 0.45 * s, "vmin": 2.0, "vmax": 3.5 * s, "spread": 180.0,
		"damp": 6.0, "gravity": Vector3(0, 0.6, 0), "colors": mist, "grow": 1.7, "mist": true})
	var g = Vector3(pos.x, pos.y - 0.85 * s, pos.z)
	if Game.has_method("jutsu_floor"):
		g.y = maxf(g.y, Game.jutsu_floor_at(pos).y + 0.15)
	puff3d(g, {"amount": int(n * 0.8), "life": 1.4, "size": 0.9 * s, "radius": 0.6 * s, "vmin": 3.0 * s, "vmax": 4.0 * s, "dir": Vector3.UP,
		"spread": 88.0, "damp": 3.5, "gravity": Vector3(0, -0.2, 0), "colors": mist, "grow": 1.8, "mist": true})
	puff3d(pos + Vector3.UP * 0.4 * s, {"amount": int(n * 0.5), "life": 2.0, "size": 0.6 * s, "radius": 0.8 * s, "vmin": 0.5, "vmax": 1.5,
		"dir": Vector3.UP, "spread": 40.0, "damp": 1.0, "gravity": Vector3(0, 0.8, 0),
		"colors": [Color(0.96, 0.96, 0.99, 0.8), Color(0.9, 0.91, 0.95, 0.6), Color(0.85, 0.87, 0.92, 0.0)], "grow": 2.2, "mist": true})
	Sfx.play("poof", pos)


## 3B yumuşak bulut topakları: düşük poligonlu küre parçacıklar, yumuşak toon gölge, büyüyüp saydamlaşarak söner
var _puff_mesh: SphereMesh
var _puff_mats := {}
## 3B yumuşak topak mesh'i (iz/parçacık çizimi için): küre + vfx_fireblob (emit: ışıyan alev, değilse toon duman)
func blob_mesh(emit := false) -> Mesh:
	if _puff_mesh == null:
		_puff_mesh = SphereMesh.new()
		_puff_mesh.radius = 0.5; _puff_mesh.height = 1.0; _puff_mesh.radial_segments = 10; _puff_mesh.rings = 6
	var key = "emit" if emit else "toon"
	if not _puff_mats.has(key):
		var m = ShaderMaterial.new()
		m.shader = load("res://shaders/vfx_fireblob.gdshader")
		m.set_shader_parameter("hot", 1.0 if emit else 0.0)
		_puff_mats[key] = m
	var mesh = _puff_mesh.duplicate()
	mesh.material = _puff_mats[key]
	return mesh


func puff3d(pos: Vector3, cfg: Dictionary) -> GPUParticles3D:
	if _puff_mesh == null:
		_puff_mesh = SphereMesh.new()
		_puff_mesh.radius = 0.5; _puff_mesh.height = 1.0; _puff_mesh.radial_segments = 10; _puff_mesh.rings = 6
	var col: Color = cfg.get("col", Color.WHITE)
	var emit: bool = cfg.get("emit", false)   # ateş: ışıyan, gölgesiz (unshaded) — duman/toz: yumuşak toon
	var mist: bool = cfg.get("mist", false)
	if not emit and not cfg.has("mist"):
		# açık renkli toz/kum/buhar = yumuşak yarı saydam bulut (Storm Doton tozu); koyu duman dolu topak kalır (aşınarak söner)
		var c0: Color = (cfg["colors"][0] if cfg.has("colors") and (cfg["colors"] as Array).size() > 0 else col)
		mist = c0.get_luminance() > 0.55
	var key = "emit" if emit else ("mist" if mist else "toon")
	if not _puff_mats.has(key):
		# ateş: merkez parlak, kenar yumuşak saydam hacimli alev; duman/toz: aynı yumuşak kenarlı hacim, ışımasız (sert gri top değil)
		var m = ShaderMaterial.new()
		m.shader = load("res://shaders/vfx_fireblob.gdshader")
		m.set_shader_parameter("hot", 1.0 if emit else 0.0)
		m.set_shader_parameter("soft", 1.0 if mist else 0.0)
		_puff_mats[key] = m
	# düğüm havuzu (burst ile aynı): kısa ömürlü topak bulutu bitince gizlenir, aynı ayarla yeniden kullanılır
	var poolable: bool = float(cfg.get("life", 0.7)) <= 1.2 and not cfg.has("parent")
	if poolable and not seen(pos, 2.0 + float(cfg.get("radius", 0.2)) + float(cfg.get("size", 1.0))):
		return null
	var pkey := hash(["p3", cfg.hash()]) if poolable else 0
	if poolable:
		var old := _take_burst(pkey, pos)
		if old != null:
			return old
	var p = GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = maxi(1, int(cfg.get("amount", 8)))
	p.lifetime = float(cfg.get("life", 0.7))
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = float(cfg.get("radius", 0.4))
	pm.direction = cfg.get("dir", Vector3.UP)
	pm.spread = float(cfg.get("spread", 80.0))
	pm.initial_velocity_min = float(cfg.get("vmin", 1.5))
	pm.initial_velocity_max = float(cfg.get("vmax", 4.0))
	pm.gravity = cfg.get("gravity", Vector3.ZERO)
	pm.damping_min = float(cfg.get("damp", 3.0)); pm.damping_max = pm.damping_min
	var sz = float(cfg.get("size", 0.6))
	pm.scale_min = sz * 0.7; pm.scale_max = sz * 1.2
	var g = float(cfg.get("grow", 1.6))
	pm.scale_curve = _curve([[0.0, 0.35], [0.25, 0.8], [1.0, minf(1.0, 0.8 * g / 1.6)]])
	var gr = Gradient.new()
	var cols: Array = cfg.get("colors", [])
	if cols.size() >= 2:   # verilen renk rampası (ateş: beyaz-sarı -> turuncu -> kızıl -> koyu duman)
		gr.set_color(0, cols[0])
		gr.set_color(1, cols[-1])
		for k in range(1, cols.size() - 1):
			gr.add_point(float(k) / (cols.size() - 1), cols[k])
	else:
		gr.set_color(0, Color(col.r, col.g, col.b, 0.95))
		gr.set_color(1, Color(col.r, col.g, col.b, 0.0))
		gr.add_point(0.55, Color(col.r, col.g, col.b, 0.8))
	var gt = GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var mesh = _puff_mesh.duplicate()
	mesh.material = _puff_mats[key]
	if emit:
		# ateş parçaları ateş topunun KENDİ malzemesiyle (kullanıcı: "skille aynı yap", soluk/farklı renk olmasın)
		var fc: Color = (cfg["colors"][mini(1, (cfg["colors"] as Array).size() - 1)] if cfg.has("colors") else col)
		var fkey = "fp_" + VFX.fire_preset_for(fc)
		if not _puff_mats.has(fkey):
			# kabarık, kenarı hafif yırtık alev bulutu (sivri dil / düzgün top değil)
			_puff_mats[fkey] = VFX.mat_fire(VFX.fire_preset_for(fc), 2.4, 2.4, 0.55, 1.3, 0.2, Vector3.UP, true)
		mesh.material = _puff_mats[fkey]
		# kullanıcı: küçük ve duman gibi dağılsın — çok sayıda küçük topak, yavaş fışkırıp duman gibi yükselir, yuvarlanır,
		# biraz kabarıp sonra küçülerek söner
		pm.particle_flag_align_y = false
		p.amount = int(p.amount * 1.8) + 3
		sz *= 0.5
		pm.scale_min = sz * 0.5; pm.scale_max = sz * 1.3
		pm.initial_velocity_min *= 0.5; pm.initial_velocity_max *= 0.55
		pm.damping_min = maxf(pm.damping_min, 3.0); pm.damping_max = pm.damping_min * 1.5
		pm.gravity = Vector3(0, 3.5, 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 1.2
		pm.turbulence_noise_scale = 2.5
		pm.turbulence_influence_min = 0.1; pm.turbulence_influence_max = 0.25
		pm.scale_curve = _curve([[0.0, 0.4], [0.3, 1.0], [0.7, 0.9], [1.0, 0.25]])
		p.lifetime *= 1.2
		p.explosiveness = 0.7
		p.randomness = 0.5
	if emit:
		pm.particle_flag_align_y = true   # alev dili gidiş yönüne (yukarı yalayan / dışa fışkıran) bakar
		if pm.gravity.y < 1.0 and pm.initial_velocity_max < 2.0:
			pm.gravity = pm.gravity + Vector3(0, 3.0, 0)   # durağan alev de yukarı yalar
	if float(cfg.get("stretch", 1.0)) > 1.05 and not emit:   # hız yönünde uzayan dil (ateşte yok: kullanıcı üçgen dağılmasın)
		pm.particle_flag_align_y = true
		mesh.height = float(cfg.get("stretch", 1.0))
	p.draw_pass_1 = mesh
	p.visibility_aabb = AABB(Vector3(-10, -10, -10), Vector3(20, 20, 20))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VFX.scene().add_child(p)
	p.global_position = pos
	p.emitting = true
	if poolable:
		_burst_return(p, pkey)
	else:
		free_after(p)
	return p


## Tek seferlik parçacık bitince silinir. "finished" işareti her zaman gelmiyor (uzun oturumda binlerce ölü parçacık düğümü
## birikip kare hızını düşürüyordu): ömrün iki katı + 1 sn sonra hâlâ duruyorsa zamanlayıcı siler.
func free_after(p: GPUParticles3D) -> void:
	p.finished.connect(p.queue_free)
	var id := p.get_instance_id()
	get_tree().create_timer(p.lifetime * (2.0 - p.explosiveness) + 0.4, false).timeout.connect(func():
		var o = instance_from_id(id)
		if o != null:
			o.queue_free())


func speed_lines(pos: Vector3, dir: Vector3) -> void:
	burst(pos, {"amount": 14, "life": 0.25, "tex": tex_spark, "size": 2.2, "vmin": 10, "vmax": 18, "dir": -dir,
		"spread": 12.0, "radius": 0.8, "damp": 1.0, "colors": [Color(1, 1, 1, 0.8), Color(0.8, 0.9, 1, 0)]})


## Vuruş kıvılcımı: sivri yıldız + kıvılcım çizgileri + küçük halka
func hit_spark(pos: Vector3, col := Color(1.0, 0.85, 0.4), s := 1.0) -> void:
	if not seen(pos, 2.0 * s + 1.0):
		return
	burst(pos, {"amount": int(14 * s), "life": 0.28, "tex": tex_spark, "size": 1.5 * s, "vmin": 8, "vmax": 16 * s,
		"damp": 6.0, "colors": [Color(1, 1, 1, 1), col, Color(col.r, col.g, col.b, 0)]})
	VFX.star(pos, col, 1.5 * s, 0.14)
	VFX.shockwave(pos, col.lightened(0.3), 2.6 * s, 0.2, false)


func impact(pos: Vector3, col: Color, s := 1.0) -> void:
	hit_spark(pos, col, s * 1.3)
	var g = Vector3(pos.x, Game.jutsu_floor_at(pos).y + 0.1, pos.z)
	VFX.shockwave(g, col, 7.0 * s, 0.45)
	dust(g, 1.4 * s)
	if s >= 1.2:
		VFX.cracks(g, 2.5 * s)
		VFX.debris(g + Vector3.UP * 0.3, Color(0.5, 0.42, 0.32), int(6 * s), 9.0 * s, 0.35)
	light(pos, col, 6.0 * s, 10.0 * s, 0.25)


func explosion(pos: Vector3, s := 1.0, col := Color(1.0, 0.55, 0.15)) -> void:
	VFX.explosion(pos, s, col)


## Döngüsel emitter: chakra aurası, jutsu çekirdekleri vb.
## dur > 0: o kadar saniye sonra kendiliğinden söner (iyileşme/seviye atlama gibi tek seferlik parıltılar).
## dur <= 0: kalıcı; çağıran durdurmalı (emitting = false + queue_free).
## Chakra toplama aurası (anime/Storm): bedeni saran, yukarı yalazlanan mavi alev dilleri (karışım harmanı: parlak zeminde
## de mavi kalır, eskiden toplama harmanlı ince kıvılcımlar kumda beyaza boğulup kayboluyordu) + içte parlak kıvılcımlar.
## Dönen düğüm ana parçacık sistemidir; emitting=false çocuklarını da durdurmak için stop_aura kullanılır.
func chakra_aura(parent: Node3D, col := Color(0.3, 0.62, 1.0), s := 1.0, light := Color(0, 0, 0, 0)) -> Node3D:
	# Storm tarzı: bedene giydirilen dalgalı chakra katmanı (vfx_chakra_aura, material_overlay) — eskiden yüzen alev
	# kartlarıydı ("üçgenler uçuyor"); üstte birkaç küçük yükselen kıvılcım
	var node = Node3D.new()
	parent.add_child(node)
	var mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/vfx_chakra_aura.gdshader")
	mat.set_shader_parameter("deep", Color(col.r * 0.4, col.g * 0.6, col.b))
	if light.a > 0.0:
		mat.set_shader_parameter("light", light)   # renkli aura (ör. 8. kapı kızıl buharı): kenar rengi de o tonda
	mat.set_shader_parameter("k", 0.0)
	mat.render_priority = 1
	var meshes: Array = []
	var m = parent.get("model")
	if m != null and is_instance_valid(m):
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var g = mi as MeshInstance3D
			if g.mesh == null or g.material_overlay != null:
				continue
			g.material_overlay = mat
			meshes.append(g)
	node.set_meta("mat", mat)
	node.set_meta("meshes", meshes)
	var tw = node.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("k", v), 0.0, 0.55, 0.5)   # yumuşak: %55 yoğunluk (tam güç "mod gibi" aşırı duruyordu)
	var tt = Game.safe_loops(node.create_tween())
	tt.tween_method(func(v: float):
		mat.set_shader_parameter("t", v)
		if is_instance_valid(parent):
			mat.set_shader_parameter("base_y", parent.global_position.y), 0.0, 100.0, 100.0)
	var sp = GPUParticles3D.new()
	sp.amount = int(10 * s)
	sp.lifetime = 0.9
	sp.local_coords = false
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.35, 0.8, 0.25) * s
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0, 1.5, 0)
	pm.scale_min = 0.5; pm.scale_max = 1.0
	pm.color_ramp = _gradient([Color(0.8, 0.95, 1.0, 0.0), Color(0.75, 0.9, 1.0, 0.9), Color(0.5, 0.75, 1.0, 0.0)])
	sp.process_material = pm
	var q = QuadMesh.new()
	q.size = Vector2(0.05, 0.22) * s
	q.material = _draw_mat(tex_spark, true, BaseMaterial3D.BILLBOARD_FIXED_Y)
	sp.draw_pass_1 = q
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(sp)
	sp.position = Vector3(0, 0.95, 0) * s
	sp.emitting = true
	return node


func stop_aura(a: Node3D) -> void:
	if not is_instance_valid(a):
		return
	for ch in a.get_children():
		if ch is GPUParticles3D:
			ch.emitting = false
	var mat: ShaderMaterial = a.get_meta("mat") if a.has_meta("mat") else null
	var tw = a.create_tween()
	if mat:
		tw.tween_method(func(v: float): mat.set_shader_parameter("k", v), 0.55, 0.0, 0.4)
	tw.tween_callback(func():
		for g in a.get_meta("meshes", []):
			if is_instance_valid(g) and g.material_overlay == mat:
				g.material_overlay = null
		a.queue_free())


func aura(parent: Node3D, col: Color, s := 1.0, offset := Vector3(0, 0.9, 0), dur := 1.6) -> GPUParticles3D:
	var p = GPUParticles3D.new()
	p.amount = int(60 * s)
	p.lifetime = 0.8
	p.local_coords = false
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.7 * s
	pm.direction = Vector3.UP
	pm.spread = 20.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 4.0
	pm.gravity = Vector3(0, 2.0, 0)
	pm.scale_min = 0.4; pm.scale_max = 1.0
	pm.color_ramp = _gradient([Color(col.r, col.g, col.b, 0), Color(col.r, col.g, col.b, 0.85), Color(col.lightened(0.4).r, col.lightened(0.4).g, col.lightened(0.4).b, 0)])
	pm.scale_curve = _curve([[0.0, 0.3], [0.4, 1.0], [1.0, 0.2]])
	pm.particle_flag_align_y = true
	p.process_material = pm
	var q = QuadMesh.new()
	q.size = Vector2(0.16, 0.9) * s
	q.material = _draw_mat(tex_spark, true, BaseMaterial3D.BILLBOARD_DISABLED)
	p.draw_pass_1 = q
	parent.add_child(p)
	p.position = offset
	p.emitting = true
	if dur > 0.0:
		var wr = weakref(p)   # sahibi erken silinirse zamanlayıcı silinmiş düğümü yakalamasın (hata kaydı veriyordu)
		get_tree().create_timer(dur).timeout.connect(func():
			var ap = wr.get_ref()
			if ap:
				ap.emitting = false
				get_tree().create_timer(ap.lifetime + 0.1).timeout.connect(func():
					var ap2 = wr.get_ref()
					if ap2:
						ap2.queue_free()))
	return p


## Silik görüntü: modelin o anki pozunun yarı saydam kopyası, kısa sürede söner (hızlı atılış / ışınlanma izi)
## reuse > 0: o kadar saniye içindeki çağrılar gövdeyi yeniden hesaplamaz, ilk çağrının pozunu kullanır
## (atılma: poz sabit; her silik görüntüde bütün gövdeyi yeniden hesaplamak kare hızını düşürüyordu)
var _ai_cache := {}
func afterimage(c: Node3D, alpha: float, life: float, reuse := 0.0) -> void:
	var m = c.get("model")
	if m == null or not is_instance_valid(m):
		return
	var now = Time.get_ticks_msec()
	for ck in _ai_cache.keys():
		if now - int(_ai_cache[ck][1]) > 3000:
			_ai_cache.erase(ck)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var src = mi as MeshInstance3D
		if src.mesh == null or not src.is_visible_in_tree():
			continue
		var mesh: Mesh = src.mesh
		if src.skin != null or src.get_node_or_null(src.skeleton) is Skeleton3D:
			var ck = src.get_instance_id()
			var hit = _ai_cache.get(ck)
			if reuse > 0.0 and hit != null and now - int(hit[1]) < int(reuse * 1000.0):
				mesh = hit[0]
			else:
				var baked = src.bake_mesh_from_current_skeleton_pose()
				if baked:
					mesh = baked
					if reuse > 0.0:
						_ai_cache[ck] = [baked, now]
		var e = MeshInstance3D.new()
		e.mesh = mesh
		for si in mesh.get_surface_count():
			var mat = src.get_active_material(si)
			if mat:
				e.set_surface_override_material(si, mat)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_tree().current_scene.add_child(e)
		e.global_transform = src.global_transform
		e.transparency = 1.0 - alpha
		var tw = e.create_tween()
		tw.tween_property(e, "transparency", 1.0, life)
		tw.tween_callback(e.queue_free)
