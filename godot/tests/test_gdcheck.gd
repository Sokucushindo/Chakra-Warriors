extends Node
## Sözdizimi denetimi: tüm betikleri yükler (derleme hatası varsa motor "Parse Error" yazar) ve çıkar. Oyun başlatılmaz.
## Kullanım: python tools/gdcheck.py   (testleri de denetlemek için: python tools/gdcheck.py tests)
var main: Node
func _ready() -> void:
	var t_start = Time.get_ticks_msec()
	var files: Array[String] = []
	var stack = ["res://scripts"]
	if "--gdc-tests" in OS.get_cmdline_user_args():
		stack.append("res://tests")   # eski testler bozuk olabilir: yalnız istenince
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gdc-file="):   # tek dosya (ör. koşulacak test betiği)
			files.append(a.substr(11))
		elif a.begins_with("--gdc-list="):   # yalnız bu dosyalar (gdcheck.py: değişenler + onlara bağlı olanlar)
			stack.clear()
			for l in FileAccess.get_file_as_string(a.substr(11)).split("\n", false):
				files.append(l.strip_edges())
	while not stack.is_empty():
		var d: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(d):
			stack.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				files.append(d + "/" + f)
	for p in files:
		var t1 := Time.get_ticks_msec()
		var s = load(p)
		if OS.has_environment("GDC_PROF") and Time.get_ticks_msec() - t1 > 150:
			print("GDCPROF %d ms %s" % [Time.get_ticks_msec() - t1, p])
		if s == null or not (s is GDScript) or not (s as GDScript).can_instantiate():
			print("GDCHECK HATA ", p)
	print("GDCHECK betik=%d acilis=%d ms yukleme=%d ms" % [files.size(), t_start, Time.get_ticks_msec() - t_start])
	get_tree().quit()
