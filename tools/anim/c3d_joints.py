# C3D (Plug-in-Gait işaretleyicileri) -> eklem merkezleri, Y yukarı metre. Ortak eklem biçimi (video kaynakları da buna çevrilir).
# python c3d_joints.py dosya.c3d cikti_adi [mirror=1] [f0] [f1]
# çıktı _tmp/vp/<ad>_j.json: {"fps", "names", "J": [kare][eklem][3]}
import sys, json, numpy as np, ezc3d

NAMES = ["hipL", "hipR", "kneeL", "kneeR", "ankL", "ankR", "heelL", "heelR", "toeL", "toeR",
	"shoL", "shoR", "elbL", "elbR", "wriL", "wriR", "finL", "finR", "headF", "headB", "headL", "headR", "neck", "chest", "pelv", "pelvUp", "pelvFw", "thUp", "thFw"]


def fill(a):
	# eksik (nan) işaretleyiciyi zamanda doğrusal doldur
	n = a.shape[0]
	for j in range(a.shape[1]):
		for c in range(3):
			v = a[:, j, c]
			ok = ~np.isnan(v)
			if ok.sum() == 0: continue
			a[:, j, c] = np.interp(np.arange(n), np.where(ok)[0], v[ok])
	return a


def nrm(v):
	return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def perp(v, ax):
	return v - ax * np.sum(v * ax, axis=-1, keepdims=True)


def main():
	src, name = sys.argv[1], sys.argv[2]
	mirror = len(sys.argv) > 3 and sys.argv[3] == "1"
	c = ezc3d.c3d(src)
	L = [l.split(":")[-1] for l in c["parameters"]["POINT"]["LABELS"]["value"]]
	P = c["data"]["points"][:3].transpose(2, 1, 0).astype(float) / 1000.0   # kare, işaretleyici, xyz (Z yukarı)
	P[np.all(P == 0, axis=2)] = np.nan
	f0 = int(sys.argv[4]) if len(sys.argv) > 4 else 0
	f1 = int(sys.argv[5]) if len(sys.argv) > 5 else P.shape[0]
	P = fill(P[f0:f1])
	# Y yukarı: (x, y, z)_vicon -> (x, z, -y)
	P = np.stack([P[..., 0], P[..., 2], -P[..., 1]], axis=-1)
	I = {n: i for i, n in enumerate(L)}
	if mirror:
		P[..., 0] *= -1.0
		sw = {}
		for n in L:
			if n[0] == "L" and ("R" + n[1:]) in I: sw[n] = "R" + n[1:]
			elif n[0] == "R" and ("L" + n[1:]) in I: sw[n] = "L" + n[1:]
		I = {sw.get(n, n): i for n, i in I.items()}
	g = lambda n: P[:, I[n]]
	N = P.shape[0]
	J = {}
	# leğen (Harrington 2007): köken ASIS ortası
	asis = (g("LFWT") + g("RFWT")) / 2
	psis = (g("LBWT") + g("RBWT")) / 2
	lat = nrm(g("LFWT") - g("RFWT"))            # sola
	ant = nrm(perp(asis - psis, lat))           # öne
	up = np.cross(lat, ant)                     # sağ el: x sol, y yukarı, z ön -> lat x ant = yukarı? kontrol aşağıda
	if np.mean(up[:, 1]) < 0: up = -up
	PW = np.linalg.norm(g("LFWT") - g("RFWT"), axis=1, keepdims=True)
	PD = np.linalg.norm(asis - psis, axis=1, keepdims=True)
	for s, sg in (("L", 1.0), ("R", -1.0)):
		J["hip" + s] = asis + ant * (-0.24 * PD - 0.0099) + up * (-0.30 * PW - 0.0109) + lat * sg * (0.33 * PW + 0.0073)
	J["pelv"] = (J["hipL"] + J["hipR"]) / 2
	J["pelvUp"] = J["pelv"] + up * 0.1
	J["pelvFw"] = J["pelv"] + ant * 0.1
	for s in ("L", "R"):
		hip = J["hip" + s]
		kne = g(s + "KNE")
		ank = g(s + "ANK")
		thl = nrm(perp(g(s + "THI") - (hip + kne) / 2, nrm(kne - hip)))   # uyluk dış yanı (çubuk işaretleyici)
		kc = kne - thl * 0.055
		shl = nrm(perp(g(s + "SHN") - (kc + ank) / 2, nrm(ank - kc)))
		ac = ank - shl * 0.04
		J["knee" + s] = kc
		J["ank" + s] = ac
		J["heel" + s] = g(s + "HEE")
		J["toe" + s] = g(s + "TOE")
	# göğüs kafesi
	top = (g("C7") + g("CLAV")) / 2
	bot = (g("T10") + g("STRN")) / 2
	tup = nrm(top - bot)
	tfw = nrm(perp(g("CLAV") + g("STRN") - g("C7") - g("T10"), tup))
	J["thUp"] = (top + bot) / 2 + tup * 0.1
	J["thFw"] = (top + bot) / 2 + tfw * 0.1
	J["neck"] = top
	J["chest"] = (top + bot) / 2
	for s in ("L", "R"):
		sho = g(s + "SHO") - tup * 0.05
		J["sho" + s] = sho
		elb = g(s + "ELB")
		wr = (g(s + "WRA") + g(s + "WRB")) / 2
		upl = nrm(perp(g(s + "UPA") - (sho + elb) / 2, nrm(elb - sho)))
		J["elb" + s] = elb - upl * 0.03
		J["wri" + s] = wr
		J["fin" + s] = g(s + "FIN")
	J["headF"] = (g("LFHD") + g("RFHD")) / 2
	J["headB"] = (g("LBHD") + g("RBHD")) / 2
	J["headL"] = (g("LFHD") + g("LBHD")) / 2
	J["headR"] = (g("RFHD") + g("RBHD")) / 2
	fps = float(c["parameters"]["POINT"]["RATE"]["value"][0])
	A = np.stack([J[n] for n in NAMES], axis=1)
	json.dump({"fps": fps, "names": NAMES, "J": A.round(5).tolist(), "src": src, "mirror": mirror},
		open("D:/Naruto 3D Game/_tmp/vp/" + name + "_j.json", "w"))
	print(name, "kare", N, "fps", fps)


main()
