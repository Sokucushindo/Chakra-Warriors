extends RefCounted
## ÖRNEK / ŞABLON (oyuna bağlı değil): konoha_b klasöründeki her bina dosyası bu imzayla tek bir static build verir.
## x, n: bina merkezi (yerel; n = kuzey), dn: ön cephenin baktığı yön (-1 güney, +1 kuzey). b.yoff'a DOKUNMA (yerleştiren ayarlar).


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var yaw := 0.0 if dn < 0.0 else 180.0
	b.box(Vector3(x, 0.25, n), Vector3(12.6, 0.5, 9.6), Color(0.7, 0.68, 0.66), yaw)
	b.box(Vector3(x, 0.5 + 3.0, n), Vector3(12.0, 6.0, 9.0), Color(0.9, 0.84, 0.72), yaw)
	b.roof(Vector3(x, 6.5 + 1.2, n), Vector3(13.4, 2.4, 10.4), Color(0.82, 0.3, 0.22), yaw)
	b.box(Vector3(x, 1.6, n + dn * 4.55), Vector3(1.6, 2.2, 0.12), Color(0.3, 0.19, 0.12), yaw, false)   # kapı
