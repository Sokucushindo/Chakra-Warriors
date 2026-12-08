class_name Mindscape
extends Node3D
## Jinchūriki zihin dünyası: su basmış karanlık kanalizasyon koridoru, devasa kafes, mühür kâğıdı,
## parmaklıkların ardında canavarın gözleri. Dünyanın çok üstünde kurulur (y=7000).

var beast_id = "kurama"
var talk_item := {}
var exit_item := {}
var rig: BeastRig


## Kontrol dövüşü için zihnin derinliği: kafessiz, ufku sisle kaybolan geniş su düzlüğü (2026-12-08 kullanıcı: "demirleri kaldır,
## arena büyük olsun, kaçabileyim"). Koridordan çok uzakta kurulur; canavar gerçek boyunda (On Kuyruk 150 m) içine sığar.
const ARENA_R := 300.0
const ARENA_Z := 5000.0
var _arena: Node3D = null


func arena_center() -> Vector3:
	return global_position + Vector3(0, 0, ARENA_Z)


func build_arena() -> Vector3:
	if _arena != null:
		return arena_center()
	_arena = Node3D.new()
	_arena.name = "MindArena"
	add_child(_arena)
	_arena.position = Vector3(0, 0, ARENA_Z)
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(ARENA_R * 16.0, 40.0, ARENA_R * 16.0)   # düşülecek kenar yok: sisin ardında kilometrelerce sürer
	cs.shape = bx
	b.add_child(cs)
	b.position = Vector3(0, -20.0, 0)   # kalın: dev savuruşlar oyuncuyu zeminin içinden geçirmesin
	_arena.add_child(b)
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ARENA_R * 16.0, ARENA_R * 16.0)
	w.mesh = pm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.06, 0.14, 0.14)
	wm.metallic = 0.0
	wm.roughness = 0.85   # parlak su ışıkları dikey sütun gibi yansıtıyordu
	w.material_override = wm
	w.position = Vector3(0, 0.02, 0)
	_arena.add_child(w)
	var ch: Color = BeastModels.INFO.get(beast_id, {}).get("chakra", Color(1, 0.4, 0.1))
	for i in 5:
		var l := OmniLight3D.new()
		var a := TAU * i / 5.0
		l.light_color = Color(0.5, 0.75, 0.7) if i % 2 == 0 else ch
		l.light_energy = 2.2
		l.omni_range = ARENA_R * 0.9
		l.omni_attenuation = 0.6
		l.position = Vector3(cos(a) * ARENA_R * 0.45, 70.0, sin(a) * ARENA_R * 0.45)
		_arena.add_child(l)
	return arena_center()


func spawn_point() -> Vector3:
	return global_position + Vector3(0, 1.0, 40.0)


func _ready() -> void:
	var g = global_position
	talk_item = {"pos": g + Vector3(0, 1, -42), "radius": 10.0, "kind": "beast_talk", "label": "Canavarla konuş"}
	exit_item = {"pos": g + Vector3(0, 1, 52), "radius": 6.0, "kind": "mind_exit", "label": "Zihin dünyasından çık"}
	var wall = Color(0.16, 0.2, 0.18)
	var mb = MB.new()
	# zemin (çarpışmalı) + su
	_static_box(Vector3(0, -0.5, 0), Vector3(44, 1, 130))
	mb.add("box", Vector3(0, -0.5, 9), Vector3(44, 1, 114), Color(0.08, 0.1, 0.1))
	# kafesin ardı: canavarın karanlık hücresi (kanon: kafes devasa bir karanlığa açılır) — geniş, yüksek, kapalı
	mb.add("box", Vector3(0, -0.5, -90), Vector3(142, 1, 84), Color(0.05, 0.06, 0.06))
	for sx in [-1.0, 1.0]:
		mb.add("box", Vector3(71 * sx, 30, -90), Vector3(1, 62, 84), wall.darkened(0.55))
		mb.add("box", Vector3(46.5 * sx, 30, -48.5), Vector3(48, 62, 1), wall.darkened(0.3))   # kafes duvarının iki yanı
	mb.add("box", Vector3(0, 46.5, -48.5), Vector3(46, 31, 1), wall.darkened(0.3))   # kafesin üstü
	mb.add("box", Vector3(0, 61, -90), Vector3(142, 1, 84), wall.darkened(0.6))
	mb.add("box", Vector3(0, 30, -132), Vector3(142, 62, 1), Color(0.02, 0.02, 0.03))
	# duvarlar, tavan, borular
	for sx in [-1.0, 1.0]:
		mb.add("box", Vector3(22.5 * sx, 15, 9), Vector3(1, 32, 114), wall)   # kapalı koridor: hiçbir yandan gökyüzü görünmez
		_static_box(Vector3(22.5 * sx, 15, 0), Vector3(1, 32, 130))
		for i in 3:
			mb.add("cyl", Vector3(19 * sx, 26 - i * 3.0, 0), Vector3(1.4 - i * 0.2, 128, 1.4 - i * 0.2), Color(0.25, 0.28, 0.24), Vector3(90, 0, 0), 10)
		for z in range(-60, 61, 12):
			mb.add("box", Vector3(21.5 * sx, 8, z), Vector3(1.2, 16, 1.2), wall.darkened(0.3))
	mb.add("box", Vector3(0, 31.5, 9), Vector3(46, 1, 114), wall.darkened(0.4))
	mb.add("box", Vector3(0, 15, 65.5), Vector3(46, 32, 1), wall)

	# tavan + iki uç duvar katı (2026-11-29 Discord: çıkış ışığının ardından koridordan çıkıp 7000 m aşağı düşülüyordu)
	_static_box(Vector3(0, 31.5, 0), Vector3(46, 1, 130))
	_static_box(Vector3(0, 15, 65.5), Vector3(46, 32, 1))
	_static_box(Vector3(0, 15, -48.0), Vector3(44, 32, 1.2))   # kafesin kendisi katı: parmaklık aralarından canavarın karanlığına geçilmez
	# kafes: kalın parmaklıklar + yatay kirişler
	for x in range(-20, 21, 3):
		if absf(x) < 2:
			continue
		mb.add("cyl", Vector3(x, 15, -48), Vector3(0.9, 32, 0.9), Color(0.35, 0.3, 0.22), Vector3.ZERO, 10)
		_static_box(Vector3(x, 15, -48), Vector3(0.9, 32, 0.9))
	for y in [4.0, 16.0, 28.0]:
		mb.add("box", Vector3(0, y, -48), Vector3(44, 0.8, 1.2), Color(0.3, 0.26, 0.2))
	# ortadaki kapı ve mühür kâğıdı
	mb.add("box", Vector3(-1.2, 15, -48), Vector3(1.2, 32, 1.4), Color(0.4, 0.34, 0.25))
	mb.add("box", Vector3(1.2, 15, -48), Vector3(1.2, 32, 1.4), Color(0.4, 0.34, 0.25))
	mb.add("box", Vector3(0, 15, -47.2), Vector3(2.4, 6, 0.1), Color(0.95, 0.93, 0.85))
	var mi = MeshInstance3D.new()
	mi.mesh = mb.build(Props.toon())
	add_child(mi)
	var lb = Label3D.new()
	lb.text = "封"
	lb.font_size = 220
	lb.modulate = Color(0.75, 0.05, 0.05)
	lb.position = Vector3(0, 15, -47.1)
	lb.rotation.y = PI
	lb.pixel_size = 0.012
	add_child(lb)
	# su yüzeyi
	var w = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(44, 114)
	w.mesh = pm
	var wm = StandardMaterial3D.new()
	wm.albedo_color = Color(0.08, 0.18, 0.18, 0.75)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.metallic = 0.4
	wm.roughness = 0.05
	w.material_override = wm
	w.position = Vector3(0, 0.05, 9)
	add_child(w)
	# kafesin ardında canavar (karanlıkta, sadece gözler ve hatlar)
	rig = BeastModels.build(beast_id, 42.0 if beast_id != "raiju" else 14.0)
	add_child(rig)
	rig.position = Vector3(0, -10, -78)
	rig.rotation.y = PI   # kafese (oyuncuya) dönük; gövdenin çoğu karanlıkta, baş ve gözler parmaklıkların ardında
	rig.remove_colliders()
	_fit_rig()
	# soluk ışıklar + çıkış ışığı
	for z in [30.0, 0.0, -30.0]:
		var l = OmniLight3D.new()
		l.light_color = Color(0.5, 0.75, 0.7)
		l.light_energy = 1.2
		l.omni_range = 26.0
		l.position = Vector3(0, 20, z)
		add_child(l)
	var cl = OmniLight3D.new()
	var ch: Color = BeastModels.INFO.get(beast_id, {}).get("chakra", Color(1, 0.4, 0.1))
	cl.light_color = ch
	cl.light_energy = 3.0
	cl.omni_range = 50.0
	cl.position = Vector3(0, 18, -62)
	add_child(cl)
	var ex = OmniLight3D.new()
	ex.light_color = Color(1, 1, 0.95)
	ex.light_energy = 3.0
	ex.omni_range = 12.0
	ex.position = Vector3(0, 3, 58)
	add_child(ex)


## Canavar kafesin ARDINDA kalsın (2026-11-29: Kurama'nın kafası parmaklıkların önüne taşıyordu): modelin gerçek sınırı
## ölçülür; karanlık hücreye (genişlik 140, tavan 60) sığmıyorsa küçülür, en ön noktası kafesten (z=-48) 3 m geride, tepesi tavanın altında.
func _fit_rig() -> void:
	var ab := _rig_aabb()
	if ab.size == Vector3.ZERO:
		return
	var k := minf(1.0, minf(136.0 / maxf(ab.size.x, 0.01), 56.0 / maxf(ab.size.y, 0.01)))
	if k < 1.0:
		rig.scale *= k
		ab = _rig_aabb()
	var front := ab.end.z   # kafese (+Z) en yakın nokta
	rig.position.z += (-51.0) - front
	var top := ab.end.y
	if top > 57.0:
		rig.position.y -= top - 57.0
	rig.position.x -= ab.get_center().x


## Canavar modelinin bu sahnenin uzayındaki sınır kutusu (bütün görünen ağlar)
func _rig_aabb() -> AABB:
	var out := AABB()
	var first := true
	var inv := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var xf: Transform3D = (inv * mi.global_transform) if is_inside_tree() else _local_xf(mi)
		var b: AABB = xf * mi.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out


func _local_xf(n: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != self:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## Zihin dünyasının kendi ortamı (kanon: göksüz, karanlık, su basmış kanalizasyon; koyu yeşil sis, loş ışık). Kamera bunu kullanır.
static func env() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.008, 0.016, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.25, 0.42, 0.38)
	e.ambient_light_energy = 0.75
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.12, 0.1)
	e.fog_density = 0.009
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return e


func _static_box(pos: Vector3, size: Vector3) -> void:
	var b = StaticBody3D.new()
	b.collision_layer = 1
	var cs = CollisionShape3D.new()
	var bx = BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	b.add_child(cs)
	b.position = pos
	add_child(b)
