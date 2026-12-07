extends SkeletonModifier3D
## Test: sol kolu yana kaldırır (eldiven / el yakın çekimi için avuç uyluktan ayrılır)
var ang := 55.0
var allp := []   # tüm kemiklerin değiştirilmiş global pozu (sızıntı ölçümü)
var gp := {}   # kaldırılmış pozda kemik konumları (iskelet uzayı)
func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if OS.get_environment("REST") != "":
		sk.reset_bone_poses()
		for bn in ["LeftHand", "LeftMiddleProximal", "LeftIndexProximal", "LeftLittleProximal"]:
			gp[bn] = sk.get_bone_global_pose(sk.find_bone(bn)).origin
		return
	var HN := OS.get_environment("HAND") if OS.get_environment("HAND") != "" else "Left"
	var b := sk.find_bone(HN + "UpperArm")
	if b < 0:
		return
	var p := sk.get_bone_parent(b)
	var pg: Transform3D = sk.get_bone_global_pose(p)
	var g: Transform3D = sk.get_bone_global_pose(b)
	var R := Basis(Vector3(0, 0, 1), deg_to_rad(ang if HN == "Left" else -ang))
	var ng := Transform3D(R * g.basis, g.origin)
	var loc := pg.affine_inverse() * ng
	sk.set_bone_pose_rotation(b, loc.basis.get_rotation_quaternion())
	for sd in ["Left", "Right"]:
		for bn in ["Hand", "MiddleProximal", "IndexProximal", "LittleProximal"]:
			gp[sd + bn] = sk.get_bone_global_pose(sk.find_bone(sd + bn)).origin
	allp.resize(sk.get_bone_count())
	for i in sk.get_bone_count():
		allp[i] = sk.get_bone_global_pose(i)
