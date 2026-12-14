class_name Projectile
extends Node3D
## Genel mermi: kunai, shuriken, ateş topu, su ejderhası... Kapsül hitbox'lara ve dünyaya çarpar.

var shooter: Node3D
var epic := VFX.epic   # yaratıldığı yayının destan ölçeği (çarpma/iz efektleri bununla büyür)
var vel = Vector3.ZERO
var gravity = 0.0
var radius = 0.2
var life = 3.0
var info = {}
var homing: Node3D = null
var homing_turn = 0.0
var pierce = false
var on_hit: Callable = Callable()   # func(pos: Vector3, target: Node3D)
var on_tick: Callable = Callable()  # func(proj, dt)
var spin = Vector3.ZERO
var stick = false
var hit_list: Array = []
var dead = false
var blockable = true
var _far_done := false


func _ready() -> void:
	add_to_group("projectiles")


func _physics_process(dt: float) -> void:
	if dead:
		return
	if typeof(shooter) == TYPE_OBJECT and not is_instance_valid(shooter):   # atan düşman silindi (karşılaşma/aranan kaybolunca): mermi de söner
		queue_free()
		return
	if not _far_done:   # uzak tekniklerin menzil çarpanı: uçan mermi daha uzun yol alır (duran / süzülen / uzun ömürlü olanlar aynı)
		_far_done = true
		if vel.length() >= 8.0 and life <= 6.0:
			life *= 1.8
	life -= dt
	if life <= 0.0:
		_finish(global_position, null)
		return
	if homing and is_instance_valid(homing) and not homing.is_dead() and ((homing is Player and homing.evade_t > 0.0) or (homing is Enemy and homing.state == "dodge")):
		homing = null   # hedef yana sekti: güdüm kopar, mermi dümdüz geçer (oyuncu ve düşman aynı)
	if homing and is_instance_valid(homing) and not homing.is_dead():
		var want: Vector3 = (homing.global_position + Vector3.UP * homing.height * 0.5 - global_position).normalized() * vel.length()
		vel = vel.lerp(want, minf(1.0, homing_turn * dt))
	vel.y -= gravity * dt
	var step = vel * dt
	var from = global_position
	var to = from + step
	# element çarpışmaları: karşı takımın jutsuları ve element duvarları
	if _check_clash(to):
		return
	# savaşçılar (alt adımlarla)
	var n = maxi(1, int(step.length() / maxf(radius, 0.3)) + 1)
	if shooter is Player:   # yoldaki köy takımına kunai/jutsu: takım saldırır (tarafsız NPC'ler dövüşçü grubunda değil)
		for an in get_tree().get_nodes_in_group("ambient_team"):
			if is_instance_valid(an) and not an.dead and Combat.capsule_hit(to, an, radius + 0.3):
				Combat.provoke(an)
	# aday savaşçılar karede bir kez (alt adım başına grup + düşmanlık taraması 60 iğnelik yağmurda kareyi düşürüyordu);
	# bu adımda erişilemeyecek kadar uzaktakiler (kapsül boyu + yarıçap + adım) baştan elenir — isabet sonucu aynı
	var reach = step.length() + radius
	var cands: Array = []
	for f in get_tree().get_nodes_in_group("fighters"):
		if not is_instance_valid(f) or f == shooter:
			continue
		if not f.has_method("hit_test"):
			var fh = f.get("height")
			var fr = f.get("radius")
			if fh != null and fr != null:
				var limit: float = reach + float(fh) + float(fr)
				if limit < 0.0 or from.distance_squared_to(f.global_position) > limit * limit:
					continue
		if f in hit_list or not Combat.hostile(shooter, f) or f.is_dead():
			continue
		cands.append(f)
	for i in n:
		if cands.is_empty():
			break
		var pt = from.lerp(to, float(i + 1) / n)
		for f in cands:
			if not is_instance_valid(f) or f in hit_list or f.is_dead():
				continue
			if Combat.capsule_hit(pt, f, radius):
				var inf = info.duplicate()
				inf["attacker"] = shooter
				inf["dir"] = Vector3(vel.x, 0, vel.z).normalized()
				inf["proj"] = true   # uçan isabet (atış antrenmanı hedefi tekniğin mermisini de sayar)
				f.take_hit(inf)
				hit_list.append(f)
				if not pierce:
					_finish(pt, f)
					return
				elif on_hit.is_valid():
					var ep = VFX.epic
					VFX.epic = epic
					on_hit.call(pt, f)
					VFX.epic = ep
	# dünya
	var space = get_world_3d().direct_space_state
	var q = PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit = space.intersect_ray(q)
	if not hit.is_empty():
		_finish(hit["position"], null, hit["normal"])
		return
	if to.y < Game.terrain_height(to.x, to.z):
		_finish(Vector3(to.x, Game.terrain_height(to.x, to.z), to.z), null, Vector3.UP)
		return
	global_position = to
	if radius >= 1.0 and (WorldDamage.fire_el(info.get("element", "")) or info.has("burn")):
		WorldDamage.graze(to, radius * 1.3, info)   # yaladığı ağaçları tutuşturur
	if spin != Vector3.ZERO:
		rotation += spin * dt
	elif vel.length() > 0.1:
		look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.98 else Vector3.RIGHT)
	if on_tick.is_valid():
		var ep = VFX.epic
		VFX.epic = epic
		on_tick.call(self, dt)
		VFX.epic = ep


func _finish(pos: Vector3, target: Node3D, normal := Vector3.ZERO) -> void:
	if dead:
		return
	dead = true
	var el: String = info.get("element", "")
	if target == null and el in ["katon", "yoton"] and pos.y - Game.terrain_height(pos.x, pos.z) < 2.0:
		LazyFx.g("Elements").scorch(pos, clampf(radius * 1.8, 1.2, 5.0))
	if target == null:
		WorldDamage.impact(pos, maxf(radius * 1.6, 1.0), info, normal)
	if on_hit.is_valid():
		var ep = VFX.epic
		VFX.epic = epic
		on_hit.call(pos, target)
		VFX.epic = ep
	if stick and target == null and normal != Vector3.ZERO:
		global_position = pos - vel.normalized() * 0.15
		Sfx.play("clink", pos)
		var tw = create_tween()
		tw.tween_interval(6.0)
		tw.tween_callback(queue_free)
		return
	# parçacıklar sönerek kaybolsun
	for c in get_children():
		if c is GPUParticles3D:
			c.emitting = false
			c.reparent(get_tree().current_scene)
			get_tree().create_timer(c.lifetime + 0.2).timeout.connect(c.queue_free)
	queue_free()


# ------------------------------------------------------------------ element çarpışması
func element() -> String:
	return info.get("element", "")


func power() -> float:
	return float(info.get("dmg", 10.0))


## true döndürürse mermi bu karede yok oldu
func _check_clash(pt: Vector3) -> bool:
	var el = element()
	if el == "" or shooter == null or not is_instance_valid(shooter):
		return false
	for o in get_tree().get_nodes_in_group("projectiles"):
		if o == self or o.dead or o.element() == "" or o.shooter == null or not is_instance_valid(o.shooter):
			continue
		if not Combat.hostile(shooter, o.shooter):
			continue
		if pt.distance_to(o.global_position) > radius + o.radius:
			continue
		var r = LazyFx.g("Elements").clash({"el": el, "pow": power()}, {"el": o.element(), "pow": o.power()})
		var contact = pt.lerp(o.global_position, 0.5)
		LazyFx.g("Elements").clash_fx(contact, r["effect"], el, o.element(), maxf(radius, o.radius))
		o.apply_clash(r["b_alive"], r["b_scale"])
		apply_clash(r["a_alive"], r["a_scale"])
		if dead:
			return true
	for w in get_tree().get_nodes_in_group("element_walls"):
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var owner_ = (w.get_meta("owner") if w.has_meta("owner") else null)
		if owner_ != null and is_instance_valid(owner_) and not Combat.hostile(shooter, owner_):
			continue
		var lp: Vector3 = w.global_transform.affine_inverse() * pt - w.get_meta("center", Vector3.ZERO)
		var hf: Vector3 = w.get_meta("half", Vector3.ONE)
		if absf(lp.x) > hf.x + radius or absf(lp.y) > hf.y + radius or absf(lp.z) > hf.z + radius:
			continue
		var wel: String = w.get_meta("element", "doton")
		var r = LazyFx.g("Elements").clash({"el": el, "pow": power()}, {"el": wel, "pow": float(w.get_meta("power", 40.0))})
		LazyFx.g("Elements").clash_fx(pt, r["effect"], el, wel, maxf(radius, 1.5))
		if not r["b_alive"]:
			break_wall(w)
		else:
			w.set_meta("power", float(w.get_meta("power", 40.0)) * maxf(0.3, r["b_scale"]))
		apply_clash(r["a_alive"], r["a_scale"])
		if dead:
			return true
	return false


## Çarpışma sonucu: yok ol (patlamadan) ya da güç/boyut değiştir (rüzgarla büyüyen ateş vb.)
func apply_clash(alive: bool, scale_: float) -> void:
	if dead:
		return
	if not alive:
		dead = true
		for c in get_children():
			if c is GPUParticles3D:
				c.emitting = false
				c.reparent(get_tree().current_scene)
				get_tree().create_timer(c.lifetime + 0.2).timeout.connect(c.queue_free)
		queue_free()
		return
	info["dmg"] = power() * scale_
	var g = sqrt(clampf(scale_, 0.4, 2.0))
	radius *= g
	for c in get_children():
		if c is Node3D and not c is GPUParticles3D:
			c.scale *= g


## Element duvarını (toprak/ağaç/buz) yık
static func break_wall(w: Node3D) -> void:
	if not is_instance_valid(w):
		return
	if w is CollisionObject3D:
		w.collision_layer = 0
	var c: Vector3 = w.global_transform * w.get_meta("center", Vector3.ZERO)
	FX.dust(c, 3.0)
	FX.burst(c, {"amount": 60, "life": 1.4, "tex": FX.tex_soft, "add": false, "size": 0.9, "radius": 3.0, "vmin": 6, "vmax": 14,
		"gravity": Vector3(0, -22, 0), "colors": [Color(0.55, 0.45, 0.33, 1), Color(0.45, 0.35, 0.25, 0)]})
	Sfx.play("earth", c, 0.8)
	w.remove_from_group("element_walls")
	var tw = w.create_tween()
	tw.tween_property(w, "scale", Vector3(1.0, 0.05, 1.0), 0.35)
	tw.tween_callback(w.queue_free)


## Su duvarı vb. tarafından yok edilir
func block() -> void:
	if blockable and not dead:
		FX.hit_spark(global_position, Color(0.6, 0.85, 1.0), 0.6)
		dead = true
		queue_free()


# ------------------------------------------------------------------ ninja aletleri
## Makibishi alanı: dikenler tek tek saçılır; koşarak basanın ayağına batar (makibishi_fx.gd)
static func caltrops(who: Node3D, at: Vector3, dur: float) -> void:
	load(ALET_FX["makibishi"]).scatter(who, at, dur)


## Kendi dosyasında yaşayan araçlar (görsel + mekanik orada). load: projectile <-> fx döngüsel preload olmasın.
const ALET_FX := {"agiz_kozu": "res://scripts/combat/fx/agiz_kozu_fx.gd", "aobiko": "res://scripts/combat/fx/aobiko_fx.gd", "inochi_kare": "res://scripts/combat/fx/inochi_kare_fx.gd", "genjutsu_kosui": "res://scripts/combat/fx/genjutsu_kosui_fx.gd", "genjutsu_yaku": "res://scripts/combat/fx/genjutsu_yaku_fx.gd", "bijugan": "res://scripts/combat/fx/bijugan_fx.gd", "mushu_dokugiri": "res://scripts/combat/fx/mushu_dokugiri_fx.gd", "kosho_mimikazari": "res://scripts/combat/fx/kosho_mimikazari_fx.gd", "hiko_tsubasa": "res://scripts/combat/fx/hiko_tsubasa_fx.gd", "yuki_ita": "res://scripts/combat/fx/yuki_ita_fx.gd", "okarina": "res://scripts/combat/fx/okarina_fx.gd", "eiyu_mizu": "res://scripts/combat/fx/eiyu_mizu_fx.gd", "toge_dama": "res://scripts/combat/fx/toge_dama_fx.gd", "kemuri_fuda": "res://scripts/combat/fx/kemuri_fuda_fx.gd", "chusha_bari": "res://scripts/combat/fx/chusha_bari_fx.gd", "kemuri_senkodan": "res://scripts/combat/fx/kemuri_senkodan_fx.gd", "doku": "res://scripts/combat/fx/doku_fx.gd", "gedokuyaku": "res://scripts/combat/fx/gedokuyaku_fx.gd", "makibishi": "res://scripts/combat/fx/makibishi_fx.gd", "smoke": "res://scripts/combat/fx/kemuridama_fx.gd",
	"hikaridama": "res://scripts/combat/fx/hikaridama_fx.gd", "togarashi_dama": "res://scripts/combat/fx/togarashi_dama_fx.gd",
	"kibaku_dama": "res://scripts/combat/fx/kibaku_dama_fx.gd", "hyodama": "res://scripts/combat/fx/hyodama_fx.gd", "raizutsu": "res://scripts/combat/fx/raizutsu_fx.gd", "boenkyo": "res://scripts/combat/fx/boenkyo_fx.gd", "suzu": "res://scripts/combat/fx/suzu_fx.gd", "bakusaidama": "res://scripts/combat/fx/bakusaidama_fx.gd", "kibaku_fuda": "res://scripts/combat/fx/kibaku_fuda_fx.gd",
	"kosen": "res://scripts/combat/fx/kosen_fx.gd", "sode_kunai": "res://scripts/combat/fx/sode_kunai_fx.gd", "nuno_maki": "res://scripts/combat/fx/nuno_maki_fx.gd",
	"fuin_fuda": "res://scripts/combat/fx/fuin_fuda_fx.gd", "kekkai_fuda": "res://scripts/combat/fx/kekkai_fuda_fx.gd"}


static var _tool_mesh := {}


static func tool(who: Node3D, start: Vector3, dir: Vector3, kind: String, target: Node3D) -> Projectile:
	if ALET_FX.has(kind):
		return load(ALET_FX[kind]).launch(who, start, dir, target)
	var pr = Projectile.new()
	pr.shooter = who
	pr.vel = dir * (75.0 if kind == "senbon" else 55.0)
	pr.gravity = 1.0 if kind == "senbon" else 3.0
	pr.radius = 0.15
	pr.stick = kind in ["kunai", "shuriken", "senbon"]
	var mult = LazyFx.g("Stats").melee_mult(Game.profile) * (1.0 + LazyFx.g("Stats").skill(Game.profile, "throw_dmg") + (LazyFx.g("Stats").skill(Game.profile, "tag_dmg") if kind == "tag" else 0.0) + LazyFx.g("Mastery").get_v(Game.profile, "shurikenjutsu") * 0.02) if who is Player else 1.0
	pr.info = {"dmg": (10.0 if kind == "kunai" else 6.0) * mult, "knock": 1.5, "kind": "light", "hitstop": 0.02, "melee": true, "tool": kind}
	var mi = MeshInstance3D.new()
	if not _tool_mesh.has(kind):   # alet geometrisi her atışta aynı: bir kez kurulur (savaşta atış başına ~10 ms idi)
		var b = MB.new()
		match kind:
			"kunai", "tag":
				b.add("box", Vector3(0, 0, -0.18), Vector3(0.05, 0.02, 0.32), Color(0.6, 0.62, 0.66))
				b.add("cyl", Vector3(0, 0, 0.08), Vector3(0.03, 0.18, 0.03), Color(0.2, 0.2, 0.22), Vector3(90, 0, 0), 6)
				b.add("torus", Vector3(0, 0, 0.2), Vector3(0.08, 0.08, 0.08), Color(0.3, 0.3, 0.32), Vector3(90, 0, 0), 8)
				if kind == "tag":
					b.add("box", Vector3(0, 0, 0.1), Vector3(0.07, 0.005, 0.16), Color(0.95, 0.9, 0.75))
			"shuriken":
				# yatay dönen 4 uçlu yıldız (XY yıldızı X ekseninde 90° yatırılır)
				var sb = MB.new()
				CharacterModel._w_star(sb, Vector3.ZERO, 0.19, 0.06, 4, Color(0.6, 0.62, 0.66), Color(0.15, 0.15, 0.17))
				b.add_mesh(sb, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
			"senbon":   # ince uzun iğne
				b.add("cyl", Vector3(0, 0, -0.05), Vector3(0.012, 0.32, 0.012), Color(0.75, 0.77, 0.82), Vector3(90, 0, 0), 4)
		_tool_mesh[kind] = b.build(LazyFx.g("Props").toon())
	match kind:
		"shuriken":
			pr.spin = Vector3(0, 30, 0)
			pr.info["dmg"] = 6.0 * mult
		"senbon":
			pr.info["dmg"] = 4.0 * mult
			pr.on_hit = func(_pos: Vector3, tgt: Node3D) -> void:
				if tgt != null and is_instance_valid(tgt) and tgt.has_method("apply_status") and randf() < 0.35:
					tgt.apply_status("slow", 3.0)
					Combat.popup_text(tgt.global_position + Vector3.UP * 2.2, "Zehir!", Color(0.6, 0.9, 0.4))
	mi.mesh = _tool_mesh[kind]
	# hayran modeli varsa kunai görseli (namlu uçuş yönüne, -Z)
	var tn = LazyFx.g("SFProps").weapon_node(kind, LazyFx.g("SFProps").THROWN) if kind in ["kunai", "tag"] else null
	if tn:
		tn.rotation.y = PI
		pr.add_child(tn)
		mi.free()   # yedek görsel kullanılmadı (ağaca girmeyen düğüm sızıyordu)
	else:
		pr.add_child(mi)
	if kind == "tag":
		pr.stick = false
		pr.on_hit = func(pos: Vector3, _t: Node3D) -> void:
			var at = pos
			who.get_tree().create_timer(0.6).timeout.connect(func():
				FX.explosion(at, 0.8)
				Combat.hit_sphere(who, at, 3.5, {"dmg": 30.0 * mult, "knock": 14.0, "launch": 6.0, "kind": "heavy", "hitstop": 0.08}))
	who.get_tree().current_scene.add_child(pr)
	pr.global_position = start
	# iz
	FX.burst(start, {"amount": 4, "life": 0.15, "tex": FX.tex_spark, "size": 0.8, "vmin": 0.1, "vmax": 0.2, "colors": [Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)]})
	return pr


## Anime enerji kütlesi: opak cel çekirdek (kademeli renk bantları) + üstünde bloom için additive parıltı katmanı
static func energy_mesh(core: Color, edge: Color, size: float, swirl := 3.0, flow := 0.0, intensity := 2.5) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	# aynı parametreli malzemeler paylaşılır: her yayında yeni ShaderMaterial yaratmak ~13 ms takılma yapıyordu
	var key = "energy_%s_%s_%.2f_%.2f_%.2f" % [core, edge, swirl, flow, intensity]
	if VFX._cache.has(key):
		var cm: Array = VFX._cache[key]
		mi.mesh = VFX._sphere(0.5, 28, 14)
		mi.material_override = cm[0]
		mi.scale = Vector3.ONE * size
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var g0 = MeshInstance3D.new()
		g0.mesh = VFX._sphere(0.5, 20, 10)
		g0.material_override = cm[1]
		g0.scale = Vector3.ONE * 1.18
		g0.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(g0)
		return mi
	var m = ShaderMaterial.new()
	m.shader = load("res://shaders/energy_cel.gdshader")
	var mid = core.lerp(edge, 0.55)
	mid = Color.from_hsv(mid.h, minf(1.0, mid.s * 1.25), minf(1.0, mid.v * 1.05))
	m.set_shader_parameter("core", core)
	m.set_shader_parameter("mid", mid)
	m.set_shader_parameter("edge", edge.darkened(0.15))
	m.set_shader_parameter("swirl", swirl)
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("bright", 1.0 + intensity * 0.08)
	mi.mesh = VFX._sphere(0.5, 28, 14)   # paylaşılan önbellekli küre (her yayında yeni mesh üretme)
	mi.material_override = m
	mi.scale = Vector3.ONE * size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# parıltı katmanı
	var g = MeshInstance3D.new()
	var gm = ShaderMaterial.new()
	gm.shader = load("res://shaders/energy.gdshader")
	gm.set_shader_parameter("core", core)
	gm.set_shader_parameter("edge", edge)
	gm.set_shader_parameter("swirl", -swirl * 0.6)
	gm.set_shader_parameter("flow", flow)
	gm.set_shader_parameter("intensity", intensity * 0.12)
	g.mesh = VFX._sphere(0.5, 20, 10)
	g.material_override = gm
	g.scale = Vector3.ONE * 1.18
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(g)
	VFX._cache[key] = [m, gm]
	return mi


## Sürekli iz bırakan parçacık (merminin çocuğu)
static func trail(parent: Node3D, cols: Array, size: float, amount := 40, life := 0.5, tex: Texture2D = null, add := true) -> GPUParticles3D:
	var p = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = size * 0.35
	pm.spread = 180.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0, 1.5, 0)
	pm.damping_min = 1.0; pm.damping_max = 2.0
	pm.scale_min = 0.6; pm.scale_max = 1.2
	pm.angle_min = 0; pm.angle_max = 360
	pm.color_ramp = FX._gradient(cols)
	pm.scale_curve = FX._curve([[0.0, 1.0], [1.0, 0.2]])
	p.process_material = pm
	var q = QuadMesh.new()
	q.size = Vector2.ONE * size
	var cw: Color = cols[mini(1, cols.size() - 1)]
	if not add and cw.b > cw.r + 0.25:
		# su izi: Storm su parçaları (tırtıklı soluk camgöbeği, kontur yok)
		pm.gravity = Vector3(0, -12.0, 0)
		pm.color_ramp = FX._gradient([Color(1, 1, 1, 1), Color(0.95, 0.98, 1, 0.9), Color(0.95, 0.98, 1, 0)])
		q.size = Vector2.ONE * size * 1.2
		q.material = FX._draw_mat(FX.tex_water, false)
	elif not add:
		# karışımlı iz = sert kenarlı cel topaklar (alev/su/duman kuyruğu)
		var c: Color = cols[mini(1, cols.size() - 1)]
		var hot = c.s > 0.5 and c.v > 0.7
		# anime kuyruğu: ince, kendi renginde kontur, pürüzsüz kenar, daha küçük (kalın koyu konturlu dev topaklar "aşırı efekt" duruyordu)
		q.size = Vector2.ONE * size * 0.75
		# 3B yumuşak topak izi (konturlu düz kart yerine; kullanıcı: 2D efekt yok)
		pm.scale_min = size * 0.45; pm.scale_max = size * 0.8
		p.draw_pass_1 = FX.blob_mesh(hot and c.r > c.b)
		parent.add_child(p)
		p.emitting = true
		return p
	else:
		q.material = FX._draw_mat(tex if tex else FX.tex_soft, add)
	p.draw_pass_1 = q
	parent.add_child(p)
	p.emitting = true
	return p
