extends Node
## Hitbox / hurtbox / blok görünümü videosu: gerçek dövüş akışı, üstüne isabet hacimleri çizilir; kareler _tmp/hbvid/ altına.
## Yeşil kapsül = gövde (hurtbox, Combat.capsule_hit), turuncu küre = vuran uzuv (temas noktası), kırmızı / sarı küre = isabet
## küresi (hit_sphere: değdi / boşa), mavi yelpaze = blokta tutulan ön açı (yüz yönüne göre ±84°).
var main: Node
const OUT := "D:/proje/Naruto 3D/_tmp/hbvid"
var pl
var e
var cam: Camera3D
var lines: MeshInstance3D
var fill: MeshInstance3D
var rec := false
var times: Array = []
var _cam_mid := Vector3.INF
var e_guard_frames := 0
var _last_ms := 0


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.4, 0.1), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	Hud.show_game_hud(false)
	pl = main.player
	var v = Game.village("konoha")
	var c0 = Game.from_map(Vector2(float(v["x"]) + float(v["r"]) + 262.0, float(v["y"]) + 300.0))
	pl.respawn(Vector3(c0.x, Game.terrain_height(c0.x, c0.z) + 1.0, c0.z))
	Game.world.env.time_of_day = 0.45
	WorldDay.auto = false
	await _w(4.0)
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	pl.max_chakra = 9999.0
	pl.chakra = 9999.0
	e = Enemy.new()
	var a = Enemy.archetype("rogue", 0)
	a["hp"] = 99999.0
	a["level"] = 20
	a["guard"] = 0.0
	a["sub"] = 0.0
	a["jutsu"] = []
	a["tools"] = false
	a["aggr"] = 1.0
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 3.2
	e.home = e.global_position
	e.target = pl
	e.state = "idle"
	e.set_physics_process(true)
	pl.fight_until = Game.now() + 120.0
	_setup_draw()
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in DirAccess.get_files_at(OUT):
		DirAccess.remove_absolute(OUT.path_join(f))
	Combat.dbg_hits = []
	Combat.quiet = true
	Combat.base_time_scale = 0.5
	Engine.time_scale = 0.5
	await _w(1.0)
	for q in 40:
		await get_tree().physics_frame
		for who in [pl, e]:
			var hb: Area3D = who.get_node_or_null("Hurtbox")
			var rr: float = float(who.radius)
			var pt: Vector3 = who.global_position + Vector3.UP * 1.0 + Vector3.RIGHT * (rr + 0.1)
			var hq := Combat.hurt_query(pt, 0.2)
			if q % 8 == 0 or hq.has(who) != Combat.capsule_hit(pt, who, 0.2):
				print("HBVQ ", "oyuncu" if who == pl else "düşman", " alan=", hq.has(who), " kapsül=", Combat.capsule_hit(pt, who, 0.2), " alan-gövde fark=", snappedf((hb.global_position - who.global_position).length(), 0.001) if hb else -1.0, " server=", PhysicsServer3D.area_get_transform(hb.get_rid()).origin.distance_to(who.global_position) if hb else -1.0)
	rec = true
	_record()
	_lagwatch()
	pl.combat.toggle_lock()
	var t0 := Game.now()
	while Game.now() - t0 < 2.0:
		pl.combat.attack()
		await _w(0.12)
	# oyuncu önden blokta: düşmana döner, G basılı
	Input.action_press("guard")
	t0 = Game.now()
	while Game.now() - t0 < 7.5:
		var to: Vector3 = e.global_position - pl.global_position
		pl.facing = atan2(-to.x, -to.z)
		if int(Game.now() * 20) % 10 == 0:
			print("HBVG eylem=", pl.combat.action, " yüz·düşman=", snappedf(pl.face_dir().dot(to.normalized()), 0.01), " düşman durum=", e.state, " uzak=", snappedf(to.length(), 0.01))
		await _w(0.05)
	Input.action_release("guard")
	for h in Combat.dbg_hits:
		if h[3] != "active":
			var to2: Vector3 = (h[4] as Node3D).global_position
			print("HBVD ", h[3], " vuran=", "oyuncu" if h[4] == pl else "düşman", " t=", h[2], " r=", snappedf(float(h[1]), 0.01), " oyuncuya uzaklık=", snappedf(Vector2(h[0].x - pl.global_position.x, h[0].z - pl.global_position.z).length(), 0.01), " y=", snappedf(h[0].y - pl.global_position.y, 0.01))
	print("HBV blok=", Combat.dbg_hits.filter(func(h): return h[3] == "block").size(), " tam=", Combat.dbg_hits.filter(func(h): return h[3] == "hit").size(), " aktif=", Combat.dbg_hits.filter(func(h): return h[3] == "active").size())
	await _w(1.0)
	rec = false
	await _w(0.5)
	var f := FileAccess.open(OUT.path_join("times.txt"), FileAccess.WRITE)
	for t in times:
		f.store_line(str(t))
	f.close()
	print("HBV gecikme: ", lag_n, "/", lag_frames, " en çok=", snappedf(lag_max, 0.001))
	print("HBV düşman blok karesi=", e_guard_frames, " kare=", times.size(), " isabet küresi=", Combat.dbg_hits.size())
	get_tree().quit()


func _setup_draw() -> void:
	cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 42
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = ImmediateMesh.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.render_priority = 10
		mi.material_override = m
		main.add_child(mi)
		if i == 0:
			lines = mi
		else:
			fill = mi


func _guarding(f) -> bool:
	if f == pl:
		return String(pl.combat.action) == "guard"
	return bool(f.get("guarding"))


func _attacking(f) -> bool:
	if f == pl:
		return String(pl.combat.action) == "attack"
	return String(f.get("state")) == "attack"


func _process(_dt: float) -> void:
	if lines == null or not is_instance_valid(e) or pl == null:
		return
	# kamera: iki dövüşçüye yandan bakar
	var mid: Vector3 = (pl.global_position + e.global_position) * 0.5
	_cam_mid = mid if _cam_mid == Vector3.INF else _cam_mid.lerp(mid, 0.1)
	var ax: Vector3 = e.global_position - pl.global_position
	ax.y = 0
	ax = ax.normalized() if ax.length() > 0.1 else Vector3.FORWARD
	var side := ax.cross(Vector3.UP).normalized()
	cam.global_position = _cam_mid + side * 4.6 + Vector3.UP * 1.6 - ax * 0.6
	cam.look_at(_cam_mid + Vector3.UP * 0.95, Vector3.UP)
	var im: ImmediateMesh = lines.mesh
	var tf: ImmediateMesh = fill.mesh
	im.clear_surfaces()
	tf.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	tf.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_tri := false
	for f in [pl, e]:
		if not is_instance_valid(f):
			continue
		for c in f.get_children():   # içte dar fizik kapsülü (koyu)
			if c is CollisionShape3D and c.shape is CapsuleShape3D and not c.has_meta("limb"):
				_capsule(im, f.global_position, c.shape.radius, c.shape.height, Color(0.05, 0.45, 0.1, 1.0))
				break
		var hb: Area3D = f.get_node_or_null("Hurtbox")   # dışta hurtbox alanı (açık yeşil)
		if hb != null:
			var hs: CapsuleShape3D = (hb.get_child(0) as CollisionShape3D).shape
			_capsule(im, f.global_position, hs.radius, hs.height, Color(0.3, 1.0, 0.35, 0.95))
	var now := Time.get_ticks_msec()
	for h in Combat.dbg_hits:
		var age := (now - int(h[2])) / 1000.0
		if h[3] == "active":
			if int(h[2]) > _last_ms:   # yalnız bu karede açık olan aktif kareler
				_sphere(im, h[0], maxf(float(h[1]), 0.12), Color(1.0, 0.9, 0.15))
		elif h[3] != "miss" and age < 0.6:
			var c := Color(1.0, 0.15, 0.15) if h[3] == "hit" else Color(0.25, 0.55, 1.0)
			c.a = 1.0 - age / 0.6 * 0.6
			_sphere(im, h[0], float(h[1]), c)
	_last_ms = now
	im.surface_end()
	if not any_tri:
		tf.surface_set_color(Color(0, 0, 0, 0))
		for q in 3:
			tf.surface_add_vertex(Vector3.ZERO)
	tf.surface_end()


func _line(im: ImmediateMesh, a: Vector3, b: Vector3, c: Color) -> void:
	for o in [Vector3.ZERO, Vector3(0.006, 0.006, 0), Vector3(-0.006, 0, 0.006)]:
		im.surface_set_color(c)
		im.surface_add_vertex(a + o)
		im.surface_set_color(c)
		im.surface_add_vertex(b + o)


func _circle(im: ImmediateMesh, c: Vector3, r: float, ax1: Vector3, ax2: Vector3, col: Color, n := 20) -> void:
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		_line(im, c + (ax1 * cos(a0) + ax2 * sin(a0)) * r, c + (ax1 * cos(a1) + ax2 * sin(a1)) * r, col)


func _sphere(im: ImmediateMesh, c: Vector3, r: float, col: Color) -> void:
	_circle(im, c, r, Vector3.RIGHT, Vector3.FORWARD, col)
	_circle(im, c, r, Vector3.RIGHT, Vector3.UP, col)
	_circle(im, c, r, Vector3.FORWARD, Vector3.UP, col)


## Combat.capsule_hit ile aynı şekil: taban + yarıçap .. boy - yarıçap arası dikey çizgi parçası, çevresi yarıçap
func _capsule(im: ImmediateMesh, base: Vector3, r: float, h: float, col: Color) -> void:
	var y0 := base.y + r
	var y1 := base.y + h - r
	for y in [y0, (y0 + y1) * 0.5, y1]:
		_circle(im, Vector3(base.x, y, base.z), r, Vector3.RIGHT, Vector3.FORWARD, col)
	var n := 10
	for d in [Vector3.RIGHT, Vector3.FORWARD]:
		for s in [-1.0, 1.0]:
			var dd: Vector3 = d * s
			_line(im, Vector3(base.x, y0, base.z) + dd * r, Vector3(base.x, y1, base.z) + dd * r, col)
		# üst / alt yarım küre yayları
		for k in n:
			var a0 := PI * k / n
			var a1 := PI * (k + 1) / n
			_line(im, Vector3(base.x, y1, base.z) + (d * cos(a0) + Vector3.UP * sin(a0)) * r, Vector3(base.x, y1, base.z) + (d * cos(a1) + Vector3.UP * sin(a1)) * r, col)
			_line(im, Vector3(base.x, y0, base.z) + (d * cos(a0) - Vector3.UP * sin(a0)) * r, Vector3(base.x, y0, base.z) + (d * cos(a1) - Vector3.UP * sin(a1)) * r, col)


var lag_n := 0
var lag_max := 0.0
var lag_frames := 0
func _lagwatch() -> void:
	while rec:
		await get_tree().process_frame
		for who in [pl, e]:
			var hb: Area3D = who.get_node_or_null("Hurtbox")
			if hb:
				var d: float = PhysicsServer3D.area_get_transform(hb.get_rid()).origin.distance_to(who.global_position)
				lag_frames += 1
				if d > 0.02:
					lag_n += 1
				lag_max = maxf(lag_max, d)


func _record() -> void:
	var i := 0
	while rec:
		await RenderingServer.frame_post_draw
		if not rec:
			break
		var img := get_viewport().get_texture().get_image()
		img.resize(1920, 1036, Image.INTERPOLATE_BILINEAR)
		img.save_jpg(OUT.path_join("f%05d.jpg" % i), 0.88)
		times.append(Time.get_ticks_msec())
		i += 1
