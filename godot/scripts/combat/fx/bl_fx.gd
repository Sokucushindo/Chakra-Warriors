extends Node3D
## Blender'da yapılmış canlandırmalı jutsu modeli (assets/fx_bl/*.glb, 60 kare/sn). Her jutsu kendi modelini ve kendi kare
## aralıklarını kendi kodunda seçer; burası yalnız modeli yükler ve kare aralığını oynatır (görsel üretmez).
##   var fx = BlFx.make("rasengan", 1.5)   -> sahneye eklenmemiş düğüm
##   fx.seg(1, 60).then(61, 120, true)      -> 1-60 bir kez, sonra 61-120 döngü
##   fx.seg(121, 180, false, true)          -> oynat, bitince kendini sil

const FPS := 60.0
static var _cache := {}
static var _drop_cache := {}   # izi silinmiş canlandırma kütüphanesi: her atışta derin kopya yerine bir kez kurulur

var ap: AnimationPlayer
var clip := ""
var _q: Array = []        # [f0, f1, loop, free]
var _cur: Array = []
var _t := 0.0


static func make(name: String, scale_k := 1.0, hide: Array = []) -> Node3D:
	var ps: PackedScene = _cache.get(name)
	if ps == null:
		ps = load("res://assets/fx_bl/%s.glb" % name)
		_cache[name] = ps
	var fx = load("res://scripts/combat/fx/bl_fx.gd").new()
	fx.name = "BlFx_" + name
	var inst: Node3D = ps.instantiate()
	inst.scale = Vector3.ONE * scale_k
	fx.add_child(inst)
	for mi in inst.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ışıksız (unlit) malzemede renk köşe renginde (gokakyu topunun benekleri): içe aktarıcı köşe rengini açmıyor
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var ms: Mesh = (mi as MeshInstance3D).mesh
		if ms == null:
			continue
		for si in ms.get_surface_count():
			var m = ms.surface_get_material(si)
			if m is BaseMaterial3D and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and (ms.surface_get_format(si) & Mesh.ARRAY_FORMAT_COLOR) != 0:
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = true
	for h in hide:
		var n = inst.find_child(String(h), true, false)
		if n is Node3D:
			n.visible = false
	var aps = inst.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		fx.ap = aps[0]
		var ls = fx.ap.get_animation_list()
		fx.clip = ls[0] if not ls.is_empty() else ""
		# kare aralığını burası sürer: oynatıcı kendisi ilerlemez
		fx.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		# dışa aktarımda dinlenme ölçeği 0 kalıp ölçek izi atılmış parçalar (gokakyu: top, taç, sütun): görünürlüğü üst düğüm sürer
		if fx.clip != "":
			var a: Animation = fx.ap.get_animation(fx.clip)
			var scaled := {}
			for i in a.get_track_count():
				if a.track_get_type(i) == Animation.TYPE_SCALE_3D:
					scaled[String(a.track_get_path(i)).get_file()] = true
			for n in inst.find_children("*", "Node3D", true, false):
				if (n as Node3D).scale.length() < 1e-5 and not scaled.has(String(n.name)):
					(n as Node3D).scale = Vector3.ONE
	return fx


## Modeldeki bir düğüm (ör. "GK_fireball")
func part(n: String) -> Node3D:
	return find_child(n, true, false) as Node3D


## Bir düğümün kendi yer izini sil (oyunda o parçayı oyun nesnesi taşır)
func drop_track(node_name: String, prop := "position") -> void:
	if ap == null or clip == "":
		return
	var ck := "%s|%s|%s" % [String(name), node_name, prop]
	if _drop_cache.has(ck):
		ap.add_animation_library("blq", _drop_cache[ck])
		clip = "blq/bl"
		return
	var a: Animation = ap.get_animation(clip).duplicate(true)
	for i in range(a.get_track_count() - 1, -1, -1):
		var p := String(a.track_get_path(i))
		var hit := p.ends_with("/" + node_name + ":" + prop) or p == node_name + ":" + prop
		# 3B dönüşüm izleri yolda özellik adı taşımaz (yalnız düğüm yolu + iz türü)
		if prop == "position" and a.track_get_type(i) == Animation.TYPE_POSITION_3D and (p == node_name or p.ends_with("/" + node_name)):
			hit = true
		if hit:
			a.remove_track(i)
	var lib := AnimationLibrary.new()
	lib.add_animation("bl", a)
	_drop_cache[ck] = lib
	ap.add_animation_library("blq", lib)
	clip = "blq/bl"


func seg(f0: float, f1: float, loop := false, free := false) -> Node3D:
	_q.append([f0, f1, loop, free])
	if _cur.is_empty():
		_next()
	return self


func then(f0: float, f1: float, loop := false, free := false) -> Node3D:
	return seg(f0, f1, loop, free)


## Döngüdeki aralıktan çık: sıradakine geç (yoksa durur)
func advance() -> void:
	_cur = []
	_next()


func _next() -> void:
	if _q.is_empty():
		return
	_cur = _q.pop_front()
	_t = 0.0
	_apply()


func _apply() -> void:
	if ap == null or clip == "" or _cur.is_empty():
		return
	if ap.assigned_animation != clip:
		ap.play(clip)
		ap.pause()
	var f: float = float(_cur[0]) + _t * FPS
	ap.seek((f - 1.0) / FPS, true)


func _process(dt: float) -> void:
	if _cur.is_empty():
		return
	_t += dt
	var span: float = (float(_cur[1]) - float(_cur[0])) / FPS
	if _t >= span:
		if bool(_cur[2]):
			_t = fmod(_t, maxf(span, 0.001))
		else:
			var fr: bool = bool(_cur[3])
			_t = span
			_apply()
			if fr:
				queue_free()
				return
			if not _q.is_empty():
				_next()
			else:
				_cur = []
			return
	_apply()
