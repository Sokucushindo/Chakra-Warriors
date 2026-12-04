extends "res://scripts/actors/eat_anim.gd"
## Ayakta sokak yemeği (2026-12-05): tezgâhtan alınan yemeği elde tutup yer. EatAnim'in kol IK'si / kemik okuması / parmak kavrayışı
## kullanılır; yalnız akış farklı: "Itadakimasu!" -> her lokmada yemek ağza kalkar, ısırılan parça kaybolur (ya da tek parça küçülür),
## yemek inip çiğnenir -> "Gochisōsama!". Kap türü yemekte (kestane, takoyaki) kap sol elde, sağ el parçayı ağza götürür.
## Yemek modeli StreetFood.parts ile tezgâhtakiyle aynı.

const SF = preload("res://scripts/core/street_food.gd")
const T_IN := 0.8
const T_BITE2 := 1.25
const T_OUT := 0.7

var food := "onigiri"
var mode := "stick"
var bites := 3
var holder: Node3D          # sağ el (stick / hand) ya da sol el (cup) çerçevesi
var hand_piece: Node3D      # cup: sağ elde taşınan parça
var pick_n: Node3D
var piece_nodes: Array = []
var piece_tops: Array = []
var eaten := 0
var rising := false
var piece_ctr: Array = []
var cap_nodes := {}
const HOLD_SC := 1.25   # elde okunur boy (anime el oranı)


static func start_food(player: Node3D, id: String) -> Node:
	var old = player.get_node_or_null("EatAnim")
	if old:
		old.queue_free()
	var e = load("res://scripts/actors/street_eat.gd").new()
	e.name = "EatAnim"
	e.f = player
	e.model = player.get("model")
	e.food = id
	var inf: Array = SF.info(id)
	e.mode = String(inf[3])
	e.bites = int(inf[4])
	e.total = T_IN + e.bites * T_BITE2 + T_OUT
	player.add_child(e)
	return e


func _ready() -> void:
	_make_props()
	if model:
		model.overlay.probe.clear()
		model.overlay.probe_bones = ["LeftHand", "RightHand", "Head", "LeftUpperArm", "RightUpperArm"]
	model.overlay.set_pose("cast", 1.0)
	f.input_locked = total + 0.3
	f.velocity = Vector3.ZERO
	Combat.popup_text(f.global_position + Vector3.UP * 2.0, "Itadakimasu!", Color(1.0, 0.85, 0.5))


func _mk(prims: Array, mat) -> MeshInstance3D:
	var m := MB.new()
	for pr in prims:
		SF.add_prim(m, Transform3D.IDENTITY, pr)
	var mi := MeshInstance3D.new()
	mi.mesh = m.build(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _make_props() -> void:
	var root = f.get_tree().current_scene
	var mat = Props.toon()
	var d: Dictionary = SF.parts(food)
	holder = Node3D.new()
	root.add_child(holder)
	if not (d["base"] as Array).is_empty():
		holder.add_child(_mk(d["base"], mat))
	for pc in d["pieces"]:
		var n := _mk(pc, mat)
		holder.add_child(n)
		piece_nodes.append(n)
		piece_tops.append(SF.top_of(pc))
		var c := Vector3.ZERO
		for pr in pc:
			c += pr[1]
		piece_ctr.append(c / maxf(1.0, pc.size()))
	for ci in d["caps"]:
		var cn := _mk(d["caps"][ci], mat)
		cn.visible = false
		holder.add_child(cn)
		cap_nodes[int(ci)] = cn
	if mode == "cup":
		hand_piece = Node3D.new()
		root.add_child(hand_piece)
		if not (d["pick"] as Array).is_empty():
			pick_n = _mk(d["pick"], mat)
			hand_piece.add_child(pick_n)
	# EatAnim._end bunları temizler
	bowl = holder
	sticks = hand_piece


## şu an ağza değecek uç (yenmemiş en üst parça)
func _top_now() -> float:
	if mode == "hand" and piece_nodes.size() == 1:
		return piece_tops[0]
	for i in piece_nodes.size():
		if (piece_nodes[i] as Node3D).visible:
			return piece_tops[i]
	return 0.1


func _process(dt: float) -> void:
	if not is_instance_valid(f) or model == null:
		_end()
		return
	if not hold:
		t += dt
	if model.current != "idle":
		model.play("idle", 0.2)
	var lift := 0.0
	var chew := 0.0
	if t < T_IN:
		lift = 0.0
	elif t < T_IN + bites * T_BITE2:
		var bt := t - T_IN
		var i := int(bt / T_BITE2)
		var k := fmod(bt, T_BITE2) / T_BITE2
		rising = k < 0.36
		# kaldır (0-0.3), ısır (0.3-0.45), indir (0.45-0.7), çiğne (0.7-1)
		if k < 0.3:
			lift = smoothstep(0.0, 0.3, k)
		elif k < 0.45:
			lift = 1.0
		elif k < 0.7:
			lift = 1.0 - smoothstep(0.45, 0.7, k)
		else:
			chew = sin((k - 0.7) / 0.3 * TAU * 2.0)
		if i != _bite_idx and k > 0.36:
			_bite_idx = i
			_bite(i)
	else:
		if t >= total:
			Combat.popup_text(f.global_position + Vector3.UP * 2.1, "Gochisōsama!", Color(1.0, 0.85, 0.5))
			_end()
			return
	var pose := _p_stand(lift, chew)
	pose["fL"] = []
	pose["fR"] = []
	model.overlay.fist["Right"] = 0.85
	model.overlay.fist["Left"] = 0.55 if mode == "cup" else 0.0
	model.overlay.cast_pose = pose
	_place2(lift)
	_hand_ok = true
	_msg_t -= dt
	if _msg_t <= 0.0:
		_msg_t = 1.0
		Hud.msg("%s yiyorsun... (%d sn)" % [String(SF.info(food)[0]), ceili(total - t)], Color(1.0, 0.8, 0.45), 1.1)


func _bite(i: int) -> void:
	eaten = i + 1
	if mode == "hand" and piece_nodes.size() == 1 or (piece_nodes.size() < bites and mode != "cup"):
		# tek parça (ya da az parça): her lokmada küçül, son lokmada biter
		var n: Node3D = piece_nodes[mini(i * piece_nodes.size() / bites, piece_nodes.size() - 1)]
		var left := 1.0 - float(i + 1) / bites
		n.scale = Vector3.ONE * maxf(0.001, lerpf(0.45, 1.0, left)) if left > 0.0 else Vector3.ONE * 0.001
		if left <= 0.0:
			for p in piece_nodes:
				p.visible = false
	elif i < piece_nodes.size():
		(piece_nodes[i] as Node3D).visible = false
	for ci in cap_nodes:   # ısırık yüzü: yeni en üst parçada görünür
		(cap_nodes[ci] as Node3D).visible = int(ci) == i + 1
	Sfx.play("bite", f.global_position + Vector3.UP * 1.5, randf_range(0.9, 1.15), 0.5)
	var said := ["Mmm!", "Nefis!", "Ham!", "Mmmh!"]
	if food in ["senbei", "kushikatsu"]:
		said = ["Kıtır!", "Kıtır kıtır!", "Mmm!"]
	elif food in ["takoyaki", "nikuman", "yaki_imo", "oden", "onsen_manju"]:
		said = ["Hah, sıcak!", "Mmm!", "Fuu fuu...", "Nefis!"]
	elif food == "bo_ame":
		said = ["Slurp!", "Mmm!", "Tatlı..."]
	Combat.popup_text(_mouth() + Vector3.UP * 0.25, said[i % said.size()], Color(1, 0.9, 0.6))


## ayakta poz: sağ el yemekle göğüs önünden ağza; cup: sol el kabı göğüs önünde tutar
func _p_stand(lift: float, chew: float) -> Dictionary:
	var fd: Vector3 = f.face_dir()
	var right := fd.cross(Vector3.UP).normalized()
	var s: float = model.age_scale
	var mouth := _mouth()
	var chest := _real("Head") + Vector3.DOWN * 0.3 * s + fd * 0.32 * s
	var arms := []
	var dir := _dir_now(lift)
	if mode == "cup":
		var cup := chest - right * 0.07 * s + Vector3.DOWN * 0.04 * s
		arms.append_array(_ik("Left", cup))
		var src := cup + Vector3.UP * 0.12 * s + right * 0.04 * s
		arms.append_array(_ik("Right", src.lerp(mouth + fd * 0.05 * s + Vector3.DOWN * 0.1 * s, lift)))
	else:
		var rest := chest + right * 0.1 * s
		var bite := mouth + fd * 0.06 * s - dir * _top_now() * s * HOLD_SC
		arms.append_array(_ik("Right", rest.lerp(bite, lift)))
	return {"arms": arms, "fL": [], "fR": [], "spine": 3.0 + lift * 3.0, "neck": 6.0 - lift * 10.0 + chew * 3.0}


## yemeğin ekseni: dinlenirken yukarı-öne, ısırırken dik (uç ağza)
func _dir_now(lift: float) -> Vector3:
	var fd: Vector3 = f.face_dir()
	return (Vector3.UP + fd * 0.35).normalized().lerp((Vector3.UP - fd * 0.2).normalized(), lift).normalized()


func _place2(lift: float) -> void:
	var fd: Vector3 = f.face_dir()
	var s: float = model.age_scale
	var rh := _hand_now("Right")
	var lh := _hand_now("Left")
	if mode == "cup":
		var right := fd.cross(Vector3.UP).normalized()
		holder.global_transform = Transform3D(Basis(right, Vector3.UP, -fd).scaled(Vector3.ONE * s * HOLD_SC), lh + fd * 0.07 * s + Vector3.UP * 0.07 * s + right * 0.02 * s)   # külah / kayık avuçta
		hand_piece.global_transform = Transform3D(Basis(right, Vector3.UP, -fd).scaled(Vector3.ONE * s * HOLD_SC), rh + fd * 0.03 * s)
		# kaldırırken sıradaki parça kaptan alınıp çöpün ucunda ağza gider; ısırılınca kaybolur (_bite)
		if rising and lift > 0.12 and eaten < piece_nodes.size():
			var pn: Node3D = piece_nodes[eaten]
			if pn.get_parent() != hand_piece:
				pn.get_parent().remove_child(pn)
				hand_piece.add_child(pn)
				pn.position = Vector3(0, 0.11, 0) - piece_ctr[eaten]
		return
	var dir := _dir_now(lift)
	var z := (-fd - dir * (-fd).dot(dir)).normalized()
	var x := dir.cross(z).normalized()
	holder.global_transform = Transform3D(Basis(x, dir, z).scaled(Vector3.ONE * s * HOLD_SC), rh + fd * 0.035 * s + Vector3.DOWN * 0.01 * s)
