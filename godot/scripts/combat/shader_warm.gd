extends Node
## Jutsu efekt gölgelendiricilerini menüde önceden derler.
## Neden (2026-12-05 ölçüm, boş önbellekle 199 jutsu): bir tekniğin bu bilgisayardaki ilk atışında gölgelendirici derlemesi
## 0,1-3,7 sn donduruyordu (51 teknik 100 ms üstü). Derlenen sonuç diske önbelleğe girer, sonraki oturumlarda takılma yok.
## Kayıt: tests/rec_shader_warm.gd her jutsuyu atar, oluşan her efekt malzemesinin tarifini data/shader_warm.json'a yazar.
## Burada o tarifler menüde görünmez küçük bir ekranda birkaç karede bir çizdirilir; aynı sürüm + aynı ekran kartı sürücüsü
## için bir kez yapılır (işaret: user://shader_warm.txt). Menüden erken çıkılırsa kalan kısım yükleme ekranında biter.

const DATA := "res://data/shader_warm.json"
const MARK := "user://shader_warm.txt"
const W := Vector3(0, 2650, 0)
const COLS := 8
const ROWS := 5
const LIFE := 4   # bir öğe kaç kare çizilir
## Blender efekt modelleri (2026-12-17 Discord: "Rasengan / Gōkakyū / Rasenshuriken'den sonra oyun kasıyor"): kayıt listesi
## onlardan önce alınmıştı; ilk atışta malzemeleri derlenip donduruyordu. Bu klasörlerdeki her .glb bir kez kurulup çizdirilir.
const SCENE_DIRS := ["res://assets/fx_bl"]
const SCENE_FX_ROOT := "res://assets/chars/bijuu"   # her canavarın fx/ klasörü


static func scene_list() -> Array:
	var out := []
	var dirs: Array = SCENE_DIRS.duplicate()
	var bd := DirAccess.open(SCENE_FX_ROOT)
	if bd:
		for sub in bd.get_directories():
			dirs.append("%s/%s/fx" % [SCENE_FX_ROOT, sub])
	for d in dirs:
		var da := DirAccess.open(d)
		if da == null:
			continue
		for f in da.get_files():
			var fn := String(f).trim_suffix(".remap").trim_suffix(".import")   # dışa aktarılmış oyunda dosyalar .import adıyla görünür
			var p := "%s/%s" % [d, fn]
			if fn.ends_with(".glb") and not p in out:
				out.append(p)
	out.sort()
	return out

static var inst: Node
static var done := false
static var fast := false   # yükleme ekranı: kare bütçesi yok

var _q: Array = []
var _n := 0
var _total := 0
var _live: Array = []   # [node, kalan kare, yuva]
var _free: Array = []
var _k := 2
var _t0 := 0
var _last := 0
var _mark := ""
var _sv: SubViewport
var _root: Node3D


## Menü açılınca bir kez. Zaten bu sürüm + sürücüyle yapıldıysa hiçbir şey yapmaz.
static func start(host: Node) -> void:
	if inst != null or done:
		return
	if OS.has_feature("mobile") or OS.has_feature("android") or not FileAccess.file_exists(DATA):
		done = true
		return
	var mark = "%s|%s|%s|%s|%s" % [FileAccess.get_md5(DATA), str(scene_list()).md5_text(), RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version(), Engine.get_version_info().get("string", "")]
	if not OS.has_environment("SW_FORCE") and FileAccess.file_exists(MARK) and FileAccess.get_file_as_string(MARK) == mark:
		done = true
		return
	inst = load("res://scripts/combat/shader_warm.gd").new()
	inst.name = "ShaderWarm"
	inst._mark = mark
	host.add_child(inst)


static func busy() -> bool:
	return inst != null and not done


static func progress() -> float:
	return 1.0 if inst == null or inst._total == 0 else float(inst._n) / inst._total


func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if d is Dictionary:
		var items: Dictionary = d.get("items", {})
		for k in items:
			_q.append(items[k])
	for sp in scene_list():   # sona eklenir: kuyruk sondan işlenir, efekt modelleri önce ısınır
		_q.append({"scene": sp})
	_total = _q.size()
	_sv = SubViewport.new()
	_sv.size = Vector2i(320, 180)
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var mv := get_viewport()
	_sv.world_3d = mv.world_3d
	# boru hatları çerçeve biçimine bağlı: ana ekranla aynı ayarlar (yoksa yalnız gölgelendirici ısınır, boru hattı değil)
	_sv.msaa_3d = mv.msaa_3d
	_sv.screen_space_aa = mv.screen_space_aa
	_sv.use_taa = mv.use_taa
	_sv.use_debanding = mv.use_debanding
	_sv.use_hdr_2d = mv.use_hdr_2d
	_sv.scaling_3d_mode = mv.scaling_3d_mode
	_sv.scaling_3d_scale = mv.scaling_3d_scale
	_sv.positional_shadow_atlas_size = mv.positional_shadow_atlas_size
	add_child(_sv)
	var cam := Camera3D.new()
	_sv.add_child(cam)
	cam.position = W + Vector3(0, 0, 11)
	cam.current = true
	_root = Node3D.new()
	_sv.add_child(_root)
	_root.position = W
	for i in COLS * ROWS:
		_free.append(i)
	_t0 = Time.get_ticks_msec()
	_last = Time.get_ticks_usec()


func _process(_dt: float) -> void:
	if not fast and Game.player != null and _live.is_empty():   # oyun akarken derleme yok (takılma oyuna taşınmasın); menüde sürer
		_last = Time.get_ticks_usec()
		return
	var now := Time.get_ticks_usec()
	var fdt := (now - _last) / 1000.0
	_last = now
	for i in range(_live.size() - 1, -1, -1):
		_live[i][1] -= 1
		if _live[i][1] <= 0:
			if is_instance_valid(_live[i][0]):
				_live[i][0].queue_free()
			_free.append(_live[i][2])
			_live.remove_at(i)
	if _q.is_empty():
		if _live.is_empty():
			_finish()
		return
	# menüde kare süresine göre kendini ayarlar (derleme çizimde olur: önceki karenin süresi ölçü)
	if fast:
		_k = 16
	elif fdt > 60.0:
		_k = 1
	elif fdt < 25.0:
		_k = mini(_k + 1, 6)
	var t0 := Time.get_ticks_usec()
	var made := 0
	while made < _k and not _q.is_empty() and not _free.is_empty() and Time.get_ticks_usec() - t0 < 4000:
		var n = _make(_q.pop_back())
		_n += 1
		if n == null:
			continue
		var slot: int = _free.pop_back()
		_root.add_child(n)
		if n is Node3D:
			(n as Node3D).position = Vector3((slot % COLS - (COLS - 1) * 0.5) * 2.4, (slot / COLS - (ROWS - 1) * 0.5) * 2.4, 0)
		_live.append([n, LIFE + (4 if n is GPUParticles3D else 0), slot])
		made += 1


func _finish() -> void:
	done = true
	var f = FileAccess.open(MARK, FileAccess.WRITE)
	if f:
		f.store_string(_mark)
	print("ShaderWarm: %d malzeme, %d ms" % [_total, Time.get_ticks_msec() - _t0])
	inst = null
	queue_free()


# ------------------------------------------------------------------ tarif -> çizilecek düğüm
static var _quad: QuadMesh
static var _cmesh: ArrayMesh
static var _tex: ImageTexture


func _make(d: Dictionary) -> Node:
	if d.has("scene"):
		var ps = load(String(d["scene"])) if ResourceLoader.exists(String(d["scene"])) else null
		if not ps is PackedScene:
			return null
		var sn: Node = ps.instantiate()
		for ap in sn.find_children("*", "AnimationPlayer", true, false):   # şekil (morph) animasyonlu parçalar da o yoldan çizilsin
			var ls: PackedStringArray = ap.get_animation_list()
			if not ls.is_empty():
				ap.play(ls[0])
				ap.seek(0.5, true)
		var holder := Node3D.new()
		holder.add_child(sn)
		holder.scale = Vector3.ONE * 0.05
		return holder
	var m := material_from(d)
	if m == null:
		return null
	var st := String(d.get("st", "spatial"))
	var ctx := String(d.get("x", "m"))
	if st == "canvas_item":
		var cr := ColorRect.new()
		cr.size = Vector2(32, 32)
		cr.material = m
		return cr
	if st == "particles" or ctx == "pp":
		var gp := GPUParticles3D.new()
		gp.amount = 2
		gp.lifetime = 0.2
		gp.process_material = m
		gp.draw_pass_1 = _q_mesh()
		return gp
	if st != "spatial":
		return null
	if ctx == "p":   # parçacık çizim geçişi
		var gp2 := GPUParticles3D.new()
		gp2.amount = 2
		gp2.lifetime = 0.2
		gp2.process_material = ParticleProcessMaterial.new()
		gp2.material_override = m
		gp2.draw_pass_1 = _q_mesh()
		return gp2
	if ctx == "mm":
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _q_mesh()
		mm.instance_count = 1
		mmi.multimesh = mm
		mmi.material_override = m
		return mmi
	var mi := MeshInstance3D.new()
	mi.mesh = _c_mesh() if bool(d.get("vc", false)) else _q_mesh()
	mi.material_override = m
	return mi


static func _q_mesh() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
	return _quad


## köşe rengi taşıyan küçük ağ (efektlerin çoğu SurfaceTool / ImmediateMesh ile renkli köşe üretir)
static func _c_mesh() -> ArrayMesh:
	if _cmesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(0, 0.5, 0)]:
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(v.x + 0.5, v.y + 0.5))
			st.add_vertex(v)
		_cmesh = st.commit()
	return _cmesh


static func _tex2d() -> ImageTexture:
	if _tex == null:
		var im := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_tex = ImageTexture.create_from_image(im)
	return _tex


static func material_from(d: Dictionary) -> Material:
	match String(d.get("t", "")):
		"path":
			var sh = load(String(d["p"])) if ResourceLoader.exists(String(d["p"])) else null
			if not (sh is Shader):
				return null
			var sm := ShaderMaterial.new()
			sm.shader = sh
			return sm
		"code":
			var sh2 := Shader.new()
			sh2.code = String(d["c"])
			var sm2 := ShaderMaterial.new()
			sm2.shader = sh2
			return sm2
		"mat":
			var cls := String(d.get("cls", ""))
			if not ClassDB.can_instantiate(cls) or not ClassDB.is_parent_class(cls, "Material"):
				return null
			var m: Material = ClassDB.instantiate(cls)
			var props: Dictionary = d.get("p", {})
			for k in props:
				var v = props[k]
				if v is String:   # nesne alanı (doku): yalnız var olması gölgelendiriciyi değiştirir
					var o = _ph(String(v))
					if o != null:
						m.set(k, o)
				else:
					m.set(k, int(v) if typeof(m.get(k)) == TYPE_INT else bool(v))
			return m
	return null


static func _ph(cls: String) -> Object:
	if cls == "CurveTexture":
		var ct := CurveTexture.new()
		ct.curve = Curve.new()
		return ct
	if cls == "CurveXYZTexture":
		var cx := CurveXYZTexture.new()
		cx.curve_x = Curve.new()
		cx.curve_y = Curve.new()
		cx.curve_z = Curve.new()
		return cx
	if cls == "GradientTexture1D":
		var gt := GradientTexture1D.new()
		gt.gradient = Gradient.new()
		return gt
	if ClassDB.class_exists(cls) and ClassDB.is_parent_class(cls, "Texture2D"):
		return _tex2d()
	return null


# ------------------------------------------------------------------ kayıt (yalnız geliştirici testi kullanır)
const SKIP_PROPS := ["resource_local_to_scene", "resource_name", "resource_path", "resource_scene_unique_id", "render_priority", "next_pass", "script"]


## malzemenin gölgelendiriciyi belirleyen tarifi (renk / sayı değerleri gölgelendiriciyi değiştirmez, yalnız açık-kapalı ve türler)
static func describe(m: Material, ctx: String) -> Dictionary:
	var d := {}
	if m is ShaderMaterial:
		var sh: Shader = (m as ShaderMaterial).shader
		if sh == null or sh.code.strip_edges() == "":
			return {}
		var rp := sh.resource_path
		if rp.begins_with("res://") and not rp.contains("::"):
			d = {"t": "path", "p": rp}
		else:
			d = {"t": "code", "c": sh.code}
		var rx := RegEx.create_from_string("shader_type\\s+(\\w+)")
		var mt := rx.search(sh.code)
		d["st"] = mt.get_string(1) if mt else "spatial"
	else:
		var props := {}
		for p in m.get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE == 0 or String(p["name"]) in SKIP_PROPS:
				continue
			var v = m.get(p["name"])
			match int(p["type"]):
				TYPE_BOOL, TYPE_INT:
					props[p["name"]] = v
				TYPE_OBJECT:
					if v != null:
						props[p["name"]] = (v as Object).get_class()
		d = {"t": "mat", "cls": m.get_class(), "p": props}
		d["st"] = "particles" if m is ParticleProcessMaterial else ("canvas_item" if m is CanvasItemMaterial else "spatial")
	d["x"] = ctx
	return d
