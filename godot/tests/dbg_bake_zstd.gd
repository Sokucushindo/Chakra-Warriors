extends Node
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	var ps = ResourceLoader.load("res://data/bake/suna_0914f1b206fc.scn")
	for lv in [3, 9, 15]:
		ProjectSettings.set_setting("compression/formats/zstd/compression_level", lv)
		var t0 := Time.get_ticks_msec()
		var p := "D:/Naruto 3D Game/_tmp/zs_%d.scn" % lv
		ResourceSaver.save(ps, p, ResourceSaver.FLAG_COMPRESS)
		var t1 := Time.get_ticks_msec()
		var sz := FileAccess.get_file_as_bytes(p).size()
		var t2 := Time.get_ticks_msec()
		var r = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
		print("ZS düzey %d: %.1f MB, kayıt %d ms, yükleme %d ms" % [lv, sz / 1048576.0, t1 - t0, Time.get_ticks_msec() - t2])
	get_tree().quit()
