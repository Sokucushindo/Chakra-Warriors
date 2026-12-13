extends RefCounted
## Model verisini ekran kartından geri OKUMADAN almak: surface_get_arrays her çağrıda ana akışı ekran kartının işini
## bitirmesini beklemeye zorluyordu (NPC kurulumunda her yerde FPS çöküşü). Oyunun ürettiği modeller verisini "_arr"
## meta'sına iliştirir; okunması gereken başka modeller bir kez okunup saklanır.


## Yüzey dizileri: DERİN kopya (paketli diziler paylaşılır: çağıran köşeleri yerinde değiştirince saklanan veri bozuluyor,
## yüz varyantları "Invalid array format" ile kurulamıyordu). Saklama kilitli: arka plan işi (yüz / saç) ile ana akış aynı anda yazar.
static var _mx := Mutex.new()
static func get_arrays(m: Mesh, si: int = 0) -> Array:
	if m == null:
		return []
	_mx.lock()
	var memo: Array = m.get_meta("_arr", []) if m.has_meta("_arr") else []
	if si < memo.size() and memo[si] is Array and not (memo[si] as Array).is_empty():
		var c: Array = (memo[si] as Array).duplicate(true)
		_mx.unlock()
		return c
	_mx.unlock()
	var a: Array = m.surface_get_arrays(si)
	_mx.lock()
	memo = m.get_meta("_arr", []) if m.has_meta("_arr") else []
	if memo.size() <= si:
		memo.resize(si + 1)
	memo[si] = a
	m.set_meta("_arr", memo)
	_mx.unlock()
	return a.duplicate(true)


## SurfaceTool.commit yerine: aynı modeli kurar ve verisini iliştirir
static func commit(st: SurfaceTool, into: ArrayMesh = null) -> ArrayMesh:
	var arrs := st.commit_to_arrays()
	var m := into if into != null else ArrayMesh.new()
	var si := m.get_surface_count()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	_mx.lock()
	var memo: Array = m.get_meta("_arr", []) if m.has_meta("_arr") else []
	if memo.size() <= si:
		memo.resize(si + 1)
	memo[si] = arrs
	m.set_meta("_arr", memo)
	_mx.unlock()
	return m


## Diske yalın kayıt (2026-12-12): model dosyası veriyi iki kez taşıyordu (çizilen yüzey + iliştirilmiş ham diziler) -> paketteki
## pişmiş saç / kıyafet kayıtları 1.8 GB. Yalnız ham diziler yazılır; yüklemede yüzey o dizilerden kurulur (aynı model).
static func save_lean(m: ArrayMesh, path: String, flags := ResourceSaver.FLAG_COMPRESS) -> int:
	_mx.lock()
	var memo: Array = m.get_meta("_arr", []) if m.has_meta("_arr") else []
	_mx.unlock()
	var ok := memo.size() == m.get_surface_count() and m.get_surface_count() > 0 and m.get_blend_shape_count() == 0
	if ok:
		for e in memo:
			if not (e is Array) or (e as Array).is_empty():
				ok = false
	if not ok:
		return ResourceSaver.save(m, path, flags)
	var c := ArrayMesh.new()
	for mk in m.get_meta_list():
		c.set_meta(mk, m.get_meta(mk))
	var mats := []
	for si in m.get_surface_count():
		mats.append(m.surface_get_material(si))
	c.set_meta("_lean", mats)
	return ResourceSaver.save(c, path, flags)


static func load_lean(path: String, cache_mode := ResourceLoader.CACHE_MODE_IGNORE):
	var m = ResourceLoader.load(path, "", cache_mode)
	if m is ArrayMesh and m.has_meta("_lean") and m.get_surface_count() == 0:
		var memo: Array = m.get_meta("_arr", [])
		var mats: Array = m.get_meta("_lean", [])
		for si in memo.size():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, memo[si])
			if si < mats.size() and mats[si] is Material:
				m.surface_set_material(si, mats[si])
		m.remove_meta("_lean")
	return m
