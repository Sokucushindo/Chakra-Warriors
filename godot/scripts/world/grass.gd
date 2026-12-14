extends MultiMeshInstance3D
## Oyuncuyu takip eden çimen halısı. Izgara oyuncuya kenetlenir, her tutam kendi kök konumundan araziyi okur.

const SPACING := 0.6
const RADIUS := 58.0

var mat: ShaderMaterial
var snap := SPACING * 4.0
var _road_ver := -1
# çimen ayarına göre çizilen tutam sayısı (MultiMesh öneki): Az / Orta yarıçap dışını hiç göndermez (ChatGPT GRAPHICS 3/4 A)
var _draw_counts: Array[int] = [0, 0, 0, 0]
const GRASS_RADII := [0.0, 30.0, 42.0, 58.0]


func _ready() -> void:
	var n = int(RADIUS * 2.0 / SPACING)
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft_mesh()
	var xf: Array = []
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	# düz ızgara: kayma/dönüş/boy gölgelendiricide DÜNYA konumundan gelir (ızgara oyuncuyla kayınca tutamlar zıplamasın)
	# yakından uzağa üç kova (Az / Orta / Çok): visible_instance_count önekten çizer. Pay: ızgara kenetlenmesi (< snap) + hücre kayması (yarım aralık)
	var buckets: Array = [[], [], []]
	var pad := (snap + SPACING * 0.5) * sqrt(2.0)
	var low_sq := pow(float(GRASS_RADII[1]) + pad, 2.0)
	var med_sq := pow(float(GRASS_RADII[2]) + pad, 2.0)
	var h = n / 2
	for z in n:
		for x in n:
			var p = Vector3((x - h) * SPACING, 0, (z - h) * SPACING)
			var rr: float = p.length_squared()
			if rr > RADIUS * RADIUS:
				continue
			var bucket := 0 if rr <= low_sq else (1 if rr <= med_sq else 2)
			buckets[bucket].append(Transform3D(Basis.IDENTITY, p))
	for bucket in buckets:
		xf.append_array(bucket)
	_draw_counts[1] = buckets[0].size()
	_draw_counts[2] = _draw_counts[1] + buckets[1].size()
	_draw_counts[3] = xf.size()
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	multimesh = mm
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	Game.setup_height_material(mat)
	mat.set_shader_parameter("albedo_map", Game.albedo_tex)
	var vill := []
	for v in Game.world_info["villages"]:
		# Kusa (Kusagakure = "Çimende Saklı Köy"): 16 = uzun çimenli köy (öbek öbek bel hizası çimen; gölgelendirici)
		vill.append(Vector4(v["x"], -float(v["y"]), v["r"], 16 if String(v["id"]) == "kusa" else v.get("ground", 11)))
	mat.set_shader_parameter("villages", vill)
	mat.set_shader_parameter("village_count", vill.size())
	mat.set_shader_parameter("radius", RADIUS)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # gür çimende gölge pahalı; dipteki koyulaşma oturtuyor
	custom_aabb = AABB(Vector3(-RADIUS - 5, -500, -RADIUS - 5), Vector3(RADIUS * 2 + 10, 1500, RADIUS * 2 + 10))
	set_grass_level(int(Game.settings.get("grass", 3)))


## Çimen ayarı (0 kapalı, 1 az, 2 orta, 3 çok): yarıçap + gönderilen tutam sayısı
func set_grass_level(level: int) -> void:
	var g := clampi(level, 0, 3)
	visible = g > 0
	if multimesh == null or mat == null:
		return
	multimesh.visible_instance_count = _draw_counts[g]
	if g > 0:
		mat.set_shader_parameter("radius", GRASS_RADII[g])


func _tuft_mesh() -> ArrayMesh:
	## Gür anime çimen tutamı (ref grass*.png): 7 geniş, kavisli, sivri yaprak; farklı boy ve eğim (halı gibi kesintisiz)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng = RandomNumberGenerator.new()
	rng.seed = 11
	for k in 7:
		var a = k * TAU / 7.0 + rng.randf_range(-0.4, 0.4)
		var d = Vector3(cos(a), 0, sin(a))          # yaprağın yüzü
		var side = Vector3(-d.z, 0, d.x)            # yaprağın eni
		var o = d * rng.randf_range(0.0, 0.2) + side * rng.randf_range(-0.12, 0.12)
		var h = rng.randf_range(0.45, 0.75)
		var w = rng.randf_range(0.09, 0.13)
		var lean = d * rng.randf_range(0.08, 0.22)   # dışa doğru kavis
		var p0 = o
		var p1 = o + Vector3(0, h * 0.55, 0) + lean * 0.4
		var p2 = o + Vector3(0, h, 0) + lean
		var q = [[p0 - side * w * 0.5, Vector2(0, 1.0)], [p0 + side * w * 0.5, Vector2(1, 1.0)],
			[p1 + side * w * 0.36, Vector2(1, 0.45)], [p1 - side * w * 0.36, Vector2(0, 0.45)], [p2, Vector2(0.5, 0.0)]]
		for tri in [[0, 1, 2], [0, 2, 3], [3, 2, 4]]:
			for vi in tri:
				st.set_normal((d * 0.6 + Vector3.UP * 0.8).normalized())   # yaprak yüzü dışa-yukarı: ışık yaprak yönüne göre
				st.set_uv(q[vi][1])   # UV.x: yaprak enine (orta damar 0.5)
				st.add_vertex(q[vi][0])
	return st.commit()


## Çimen/çiçek eğilmesi: oyuncu + en yakın 3 dövüşçü (global shader değişkenleri push0..3)
var _push_t := 0.0
var _push_list: Array = []
func _update_pushers(p: Vector3) -> void:
	_push_t -= get_process_delta_time()
	if _push_t <= 0.0:
		_push_t = 0.25
		var c = []
		for f in get_tree().get_nodes_in_group("fighters"):
			if f != Game.player and is_instance_valid(f) and f is Node3D and not f.get("dead") and (f as Node3D).global_position.distance_to(p) < 30.0:
				c.append(f)
		c.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p))
		_push_list = c.slice(0, 3)
	var r = 1.2 if Game.player.get("grounded") else 0.0
	RenderingServer.global_shader_parameter_set("push0", Vector4(p.x, p.y, p.z, r))
	for i in 3:
		var v = Vector4(0, -10000, 0, 0)
		if i < _push_list.size() and is_instance_valid(_push_list[i]):
			var q: Vector3 = _push_list[i].global_position
			v = Vector4(q.x, q.y, q.z, 1.1 * float(_push_list[i].get("size") if _push_list[i].get("size") != null else 1.0))
		RenderingServer.global_shader_parameter_set("push%d" % (i + 1), v)


func _process(_dt: float) -> void:
	if Game.player == null:
		visible = false
		return
	# çimen ayarı "Kapalı" ise çizilmez (eskiden her kare yeniden açılıyordu: Kapalı seçeneği hiç çalışmıyordu)
	if int(Game.settings.get("grass", 3)) <= 0:
		visible = false
		return
	visible = true
	var p = Game.player.global_position
	global_position = Vector3(floor(p.x / snap) * snap, 0, floor(p.z / snap) * snap)
	mat.set_shader_parameter("player_pos", p)
	_update_pushers(p)
	var rm = Game.world.get("road_map") if Game.world else null
	if rm and rm.version != _road_ver:
		_road_ver = rm.version
		mat.set_shader_parameter("road_tex", rm.texture)
		mat.set_shader_parameter("road_rect", rm.rect)
