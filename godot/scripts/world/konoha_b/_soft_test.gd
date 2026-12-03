extends RefCounted
## Deneme (oyuna bağlı değil): solda eski pah (add_bevel 0.03), ortada add_soft seg 1, sağda add_soft seg 2


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var col := Color(0.9, 0.8, 0.7)
	var roof := Color(0.85, 0.45, 0.2)
	for k in 3:
		var cx := x - 14.0 + k * 14.0
		var wp := b.w(Vector3(cx, 3.0, n))
		var mb: MB = b._mb(wp, 10.0)
		var bas := Basis.IDENTITY
		if k == 0:
			mb.add_bevel(wp, Vector3(10, 6, 8), 0.03, col, bas)
			mb.add_bevel(b.w(Vector3(cx, 6.4, n)), Vector3(11, 0.8, 9), 0.03, roof, bas)
			mb.add_bevel(b.w(Vector3(cx - 3, 1.5, n - 4.3)), Vector3(0.6, 3.0, 0.6), 0.02, Color(0.4, 0.25, 0.15), bas)
		else:
			mb.add_soft(wp, Vector3(10, 6, 8), 0.25, col, bas, k)
			mb.add_soft(b.w(Vector3(cx, 6.4, n)), Vector3(11, 0.8, 9), 0.3, roof, bas, k)
			mb.add_soft(b.w(Vector3(cx - 3, 1.5, n - 4.3)), Vector3(0.6, 3.0, 0.6), 0.12, Color(0.4, 0.25, 0.15), bas, k)
