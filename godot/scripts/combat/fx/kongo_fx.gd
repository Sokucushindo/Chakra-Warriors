extends RefCounted
## KONGŌNYOI (Enma'nın dönüştüğü asa) — Blender modeli ve her vuruşa özel klibi. Ön ucu gerçekten uzar (uç kemiği ilerler, başlık
## bozulmaz); 5. vuruşta asanın ucundan Enma'nın kolu çıkar, rakibi boğazından yakalayıp sahibine çeker. Oyuncu ve yapay zekâ aynı.
const GLB := "res://assets/weapons/kongonyoi/kongonyoi.glb"
const ARM := ["kol_1", "kol_2", "kol_3", "el", "parmak_1", "parmak_2", "el_ucu", "bas_1"]
const FPS := 30.0
static var _mat: ShaderMaterial


static func _skin(src: Material) -> ShaderMaterial:
	if _mat == null:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/beast.gdshader")
		m.set_shader_parameter("clean", true)
		m.set_shader_parameter("sat_fix", 0.72)
		m.set_shader_parameter("shadow_tint", Color(0.8, 0.77, 0.85))
		if src is BaseMaterial3D and src.albedo_texture != null:
			m.set_shader_parameter("use_tex", true)
			m.set_shader_parameter("tex", src.albedo_texture)
		_mat = m
	return _mat


## Eldeki silah düğümü: iskeletli model, boşta uzamamış ve kol içeride
static func node() -> Node3D:
	var n: Node3D = (load(GLB) as PackedScene).instantiate()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.set_surface_override_material(0, _skin(mi.mesh.surface_get_material(0)))
		(mi as MeshInstance3D).extra_cull_margin = 6.0   # uzayan uç ilk kutunun dışına çıkar
	var ap := _ap(n)
	ap.play("durgun")
	ap.seek(0.0, true)
	return n


static func _ap(n: Node) -> AnimationPlayer:
	var l := n.find_children("*", "AnimationPlayer", true, false)
	return l[0] if not l.is_empty() else null


## Kın / simge / jutsu için sabit örgü: yalnız asanın kendisi (kol üçgenleri alınmaz)
static func mesh() -> ArrayMesh:
	var n: Node3D = (load(GLB) as PackedScene).instantiate()
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var a: Array = mi.mesh.surface_get_arrays(0)
	var bad := {}
	var sk := mi.skin
	var skel: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	for b in sk.get_bind_count():
		var bn := String(sk.get_bind_name(b))
		if bn == "":
			bn = skel.get_bone_name(sk.get_bind_bone(b))
		if bn in ARM:
			bad[b] = true
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var nv: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per: int = bones.size() / nv
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var w := 0.0
		for q in per:
			if bad.has(bones[idx[t] * per + q]):
				w += ws[idx[t] * per + q]
		if w < 0.5:
			out.append_array([idx[t], idx[t + 1], idx[t + 2]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
		arr[k] = a[k]
	arr[Mesh.ARRAY_INDEX] = out
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, _skin(mi.mesh.surface_get_material(0)))
	n.free()
	return m


static func rod(who) -> Node3D:
	var m = who.get("model") if who != null and is_instance_valid(who) else null
	if m == null or m.get("weapons") == null:
		return null
	for w in m.weapons:
		if String(w["id"]) == "kongo_asa" and is_instance_valid(w["node"]):
			return w["node"]
	return null


## Adım başı: asanın aynı klibi gövdeyle eş zamanlı oynar (uzama, göz, kol klibin içinde)
static func start(who: Node3D, i: int) -> void:
	var n := rod(who)
	if n == null:
		return
	var ap := _ap(n)
	var spd: float = who.model.overlay.key_spd
	ap.play("asa_kombo_%d" % (i + 1), 0.05, spd)
	Sfx.play("whoosh", who.global_position + Vector3.UP, 0.62 if i in [4, 5] else 0.82, 0.5)
	if i == 5:
		Sfx.play("metal", who.global_position + Vector3.UP, 0.6, 0.35)


static func strike(who: Node3D, i: int, dmg: float, f: Vector3) -> void:
	var n := rod(who)
	if n == null:
		return
	match i:
		4:   # Enma'nın eli boğazı kavradı: 21-30. kareler arasında sahibine çeker, 35'te bırakır
			var spd: float = maxf(0.1, who.model.overlay.key_spd)
			var tg := _front(who, f, 4.6)
			Sfx.play("punch", who.global_position + f * 2.5, 0.7, 0.8)
			if tg == null:
				return
			var sz: float = float((tg.get("arch") as Dictionary).get("size", 1.0)) if tg.get("arch") is Dictionary else 1.0
			if tg.has_method("apply_status"):
				tg.apply_status("bind", 17.0 / FPS / spd)
			if sz >= 2.0:
				return   # dev yaratık sahibine çekilmez, yalnız tutulur
			var wr: WeakRef = weakref(tg)
			var wo: WeakRef = weakref(who)
			who.get_tree().create_timer(3.0 / FPS / spd).timeout.connect(func():
				var t = wr.get_ref()
				var o = wo.get_ref()
				if t == null or o == null:
					return
				var d: Vector3 = o.global_position - t.global_position
				d.y = 0.0
				var go: float = clampf(d.length() - 1.5, 0.0, 2.2)
				if "velocity" in t:
					t.velocity = d.normalized() * go / (9.0 / FPS / spd) + Vector3.UP * t.velocity.y)
		5:   # uzamış asanın geniş süpürüşü: menzil boyu yatay yay
			Combat.hit_zone(who, who.global_position, f, 3.6, 75.0, 1.6, {"dmg": dmg * 0.45, "knock": 12.0, "kind": "heavy", "melee": true, "attacker": who})
			Sfx.play("boom", who.global_position + f * 2.0, 1.3, 0.35)


static func _front(who: Node3D, f: Vector3, r: float) -> Node3D:
	var best: Node3D = null
	var bd := r
	for e in who.get_tree().get_nodes_in_group("fighters"):
		if e == who or not is_instance_valid(e) or not Combat.hostile(who, e):
			continue
		var d: Vector3 = e.global_position - who.global_position
		if absf(d.y) > 2.5:
			continue
		d.y = 0.0
		if d.length() < bd and d.normalized().dot(f) > 0.6:
			bd = d.length()
			best = e
	return best


## Jutsular için: ön ucu m metre uzatır (baş bozulmaz)
static func extend(n: Node3D, m: float) -> void:
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var b := sk.find_bone("uc_on")
	var ap := _ap(n)
	if ap != null and ap.is_playing():
		ap.stop(true)
	sk.set_bone_pose_position(b, sk.get_bone_rest(b).origin + Vector3(0, m, 0))


## Yapay zekâ sahibinin eline geçer: silahı asayla değişir, süre bitince kendi silahı geri gelir
static func arm_npc(who: Node3D, on: bool, prev = null) -> Variant:
	var m = who.get("model")
	if m == null or not is_instance_valid(m):
		return prev
	var lk: Dictionary = m.look
	var was := [lk.get("weapon_r"), lk.get("weapon_l")]
	var now: Array = ["kongo_asa", null] if on else prev
	for d in ([lk, who.look] if who.get("look") is Dictionary else [lk]):
		d["weapon_r"] = now[0]
		d["weapon_l"] = now[1]
	for w in m.weapons:
		for q in ["node", "hand", "sheath"]:
			if is_instance_valid(w.get(q)):
				(w[q] as Node3D).queue_free()
	m.weapons.clear()
	m._weapons()
	m._place_weapons()
	m.stance = m._stance_for_look()
	m.guard_kind = m._guard_for_look()
	m._g_axes = {}
	m.set_drawn(true, false)
	return was


## İsabet noktası: asanın vuran yarısı boyunca rakibe değen ilk nokta (hiçbiri değmiyorsa uç)
static func contact(model: Node, eff: String) -> Vector3:
	var who = model.get_parent()
	var n := rod(who)
	if n == null:
		return Vector3.INF
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var bn: String = {"rod_arka": "uc_arka", "rod_el": "el_ucu"}.get(eff, "uc_on")
	var b: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bn))
	var tip: Vector3 = b.origin if bn == "el_ucu" else b * Vector3(0, 0.3, 0)
	var g: Vector3 = n.global_position
	for q in 7:
		var p: Vector3 = tip.lerp(g, float(q) / 7.0)
		if Combat.touching(who, p, Combat.CONTACT_R):
			return p
	return tip
