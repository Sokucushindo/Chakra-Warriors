# Ölçülen eklemler (_j.json) -> BodyMech anahtarları (kendi sistemimin dilinde). Hareketi oyunda BodyMech kurar:
# kalça konumu/dönüşü, leğen eğimi, göğüs dönüş/eğilme, baş, ayak bileği hedefi + topuk + ayak yönü, diz dönüşü, el yönü+uzanma, dirsek.
# python tokeys.py ad f0 f1 adim_kare [hit_kare]  -> godot/data/anim/<ad>.json + _tmp/vp/<ad>_canon.json (karakter oranında eklemler)
import sys, json, math, numpy as np

import argparse
ap = argparse.ArgumentParser()
ap.add_argument("name"); ap.add_argument("--src", default=None); ap.add_argument("--out", default=None)
ap.add_argument("--f0", type=int, default=-1); ap.add_argument("--f1", type=int, default=-1); ap.add_argument("--step", type=int, default=4)
ap.add_argument("--eff", default="ankR"); ap.add_argument("--fw", default="feet"); ap.add_argument("--spd", type=float, default=1.0)
ap.add_argument("--hitf", type=int, default=-1); ap.add_argument("--noroot", action="store_true"); ap.add_argument("--loop", action="store_true"); ap.add_argument("--fwoff", type=float, default=-8.0)
ap.add_argument("--stance", action="store_true"); ap.add_argument("--thit", type=float, default=0.0); ap.add_argument("--tlen", type=float, default=0.0); ap.add_argument("--rec", type=float, default=1.0); ap.add_argument("--bin", type=float, default=0.0); ap.add_argument("--bout", type=float, default=0.0)
args = ap.parse_args()
name = args.name
stp = args.step
d = json.load(open("D:/Naruto 3D Game/_tmp/vp/%s_j.json" % (args.src or name)))
fps = d["fps"]
I = {n: i for i, n in enumerate(d["names"])}
A0 = np.array(d["J"], float)
# --- etkin bölüm (otomatik): vuran uzuv + kalça hızı eşiği; öncesinde 0.12 sn, sonunda vücut durunca 0.12 sn
EFF = args.eff
ref = {"wriL": "shoL", "wriR": "shoR", "ankL": "pelv", "ankR": "pelv"}.get(EFF, "pelv")
vel = np.linalg.norm(np.gradient(A0[:, I[EFF]], axis=0), axis=1) * fps
body = np.linalg.norm(np.gradient(A0[:, [I[n] for n in ("ankL", "ankR", "wriL", "wriR", "pelv", "headF")]], axis=0), axis=2).max(1) * fps
reach = np.linalg.norm(A0[:, I[EFF]] - A0[:, I[ref]], axis=1)
mv = np.where(body > 0.35)[0]   # tüm vücut: dönüşte önce basan ayak / kalça kımıldar, tekme ayağı sonra
on = mv[0] if len(mv) else 0
on = int(on)
hit0 = args.hitf if args.hitf >= 0 else int(on + np.argmax(reach[on:on + int(fps * 1.6)]))
st_ = np.where(body[hit0:] < 0.25)[0]
settle = int(hit0) + int(st_[st_ > int(0.15 * fps)][0] if len(st_[st_ > int(0.15 * fps)]) else len(body) - hit0 - 1)
f0 = args.f0 if args.f0 >= 0 else max(0, on - int(0.12 * fps))
f1 = args.f1 if args.f1 >= 0 else min(len(A0), settle + int(0.12 * fps))
hitf = hit0
print("bolum %d-%d (%.2f sn) vurus %d (%.2f sn sonra)" % (f0, f1, (f1 - f0) / fps, hitf, (hitf - f0) / fps))
A = A0[f0:f1]
N = A.shape[0]
# hafif zaman yumuşatma (işaretleyici titremesi), 5 kare üçgen
k = np.array([1, 2, 3, 2, 1], float); k /= k.sum()
B = A.copy()
for i in range(2, N - 2):
	B[i] = np.tensordot(k, A[i - 2:i + 3], axes=(0, 0))
A = B
j = lambda n: A[:, I[n]]

# --- karakter oranları (dinlenme pozu, yetişkin metre; tbm.gd REST)
OUR_TH, OUR_SH, OUR_AY, OUR_HJ, OUR_FL = 0.389, 0.457, 0.106, 0.951, 0.158
OUR_ARM = 0.22 + 0.25
th = np.median(np.linalg.norm(j("hipR") - j("kneeR"), axis=1))
sh = np.median(np.linalg.norm(j("kneeR") - j("ankR"), axis=1))
K = (OUR_TH + OUR_SH) / (th + sh)
# yer: ayak bileği merkezinin en düşük yüksekliği (düz basış)
gnd_ank = np.percentile(np.concatenate([j("ankL")[:, 1], j("ankR")[:, 1]]), 3)

# --- model çerçevesi: köken başlangıçta iki bilek ortası (yerde), +Z rakip yönü = tekme yönü (vuruş karesinde kalça->tekme bileği)
hi = hitf - f0
if args.fw == "hit":
	dvec = (j(EFF) - j("pelv"))[hi]
else:
	# duruş çizgisi: arka bilekten ön bileğe (sol önde duruş) — bütün adımlar aynı duruşa göre hizalanır
	dvec = (j("ankL") - j("ankR"))[0]
	if args.fw == "pelv":   # düz duran kişi (darbe tepkisi kayıtları): kalçanın baktığı yön
		dvec = (j("pelvFw") - j("pelv"))[0]
fw = np.array([dvec[0], 0, dvec[2]]); fw /= np.linalg.norm(fw)
if args.fw != "hit":
	# rakip ayak çizgisinin ~8° sağında (ölçüm: direkt -7/-14, döner tekme -8, itme +8; baş -10..-30): tüm adımlar aynı yöne
	a0 = math.atan2(fw[0], fw[2]) + math.radians(args.fwoff)
	fw = np.array([math.sin(a0), 0, math.cos(a0)])
left = np.cross(np.array([0, 1.0, 0]), fw)   # Y x Z = X: sol
o = (j("ankL")[0] + j("ankR")[0]) / 2
o[1] = 0
R = np.stack([left, [0, 1.0, 0], fw])       # dünya -> model satırları
def M(p):
	return (p - o) @ R.T
C = {n: M(j(n)) for n in I}
# ölçek: yatay ve yükseklik bacak oranıyla; yükseklik yerden
for n in C:
	C[n][:, [0, 2]] *= K
	C[n][:, 1] = OUR_AY + (C[n][:, 1] - gnd_ank) * K

# KÖK İZİ: hareket sonunda ayaklar başka yerde (dönüşte basan ayak parmak ucunda döner, tekme ayağı yeni yere basar).
# Bitiş ayak ortası - başlangıç ayak ortası = D; hareket penceresinde yumuşak rampa ile anahtarlardan çıkarılır ve oyunda
# karakterin dünya konumuna eklenir (dünyada sonuç kayıtla birebir, bitişte duruş karakterin altında).
mid = (C["ankL"] + C["ankR"]) / 2
D = mid[-1] - mid[0]; D[1] = 0.0
mv = np.linalg.norm(np.diff(np.stack([C[n] for n in ("ankL", "ankR", "pelv")], 1), axis=0), axis=2).sum(1)
act = np.where(mv > 0.004)[0]
ta, tb = (act[0], act[-1] + 1) if len(act) else (0, N - 1)
u = np.clip((np.arange(N) - ta) / max(1, tb - ta), 0, 1)
ramp = u * u * (3 - 2 * u)
RT = ramp[:, None] * D[None, :] * (0.0 if args.noroot else 1.0)
for n in C:
	C[n] = C[n] - RT
print("kok kaymasi", D.round(3), "pencere %.2f-%.2f" % (ta / fps, tb / fps))


def nrm(v):
	return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def deg(x):
	return np.degrees(x)


def unwrap(a):
	return np.degrees(np.unwrap(np.radians(a)))


# --- leğen: hy / pp / pr  (Basis(UP,hy)*Basis(RIGHT,pp)*Basis(BACK,pr))
pf = nrm(C["pelvFw"] - C["pelv"])
pu = nrm(C["pelvUp"] - C["pelv"])
pl = np.cross(pu, pf)
hy = unwrap(deg(np.arctan2(pf[:, 0], pf[:, 2])))
def roty(v, a):
	a = np.radians(a)[:, None]
	x, y, z = v[:, 0:1], v[:, 1:2], v[:, 2:3]
	# Ry(-a) uygula
	return np.concatenate([x * np.cos(a) - z * np.sin(a), y, x * np.sin(a) + z * np.cos(a)], axis=1)
pf2 = roty(pf, hy)
pl2 = roty(pl, hy)
pp = deg(np.arctan2(-pf2[:, 1], pf2[:, 2]))
# Rx(-pp) lat
a = np.radians(pp)
lx, ly, lz = pl2[:, 0], pl2[:, 1] * np.cos(a) + pl2[:, 2] * np.sin(a), -pl2[:, 1] * np.sin(a) + pl2[:, 2] * np.cos(a)
pr = deg(np.arctan2(ly, lx))

# --- göğüs: Rx(ln)*Rz(rl)*Ry(cy)
tu = nrm(C["thUp"] - C["chest"])
tf = nrm(C["thFw"] - C["chest"])
tl = np.cross(tu, tf)
ln = deg(np.arctan2(tu[:, 2], tu[:, 1]))
LN_CAL = float(__import__("os").environ.get("LN_CAL", "-10"))   # göğüs işaretleyici ekseni ile karakterin göğüs kemiği arası (ölçüm: benim 7.8° fazla öne)
rl = deg(np.arcsin(np.clip(-tu[:, 0], -1, 1)))
# Ry = Rz(-rl) Rx(-ln) C  -> X sütunu
def rx(v, a):
	a = np.radians(a)
	return np.stack([v[:, 0], v[:, 1] * np.cos(a) - v[:, 2] * np.sin(a), v[:, 1] * np.sin(a) + v[:, 2] * np.cos(a)], 1)
def rz(v, a):
	a = np.radians(a)
	return np.stack([v[:, 0] * np.cos(a) - v[:, 1] * np.sin(a), v[:, 0] * np.sin(a) + v[:, 1] * np.cos(a), v[:, 2]], 1)
xl = rz(rx(tl, -ln), -rl)
cy = unwrap(deg(np.arctan2(-xl[:, 2], xl[:, 0])))
# cy hy'ye en yakın tura
cy = cy + 360.0 * np.round((hy - cy) / 360.0)

# --- baş
hf = nrm(C["headF"] - C["headB"])
hdy = unwrap(deg(np.arctan2(hf[:, 0], hf[:, 2])))
hdy = hdy + 360.0 * np.round((cy - hdy) / 360.0)
hdp = deg(np.arctan2(-hf[:, 1], np.linalg.norm(hf[:, [0, 2]], axis=1)))
hdp = hdp - np.median(hdp[:5]) + 4.0   # başlangıçta nötr bakış (BodyMech varsayılanı 4)

# --- ayaklar: bilek hedefi (topuk yerdeyken), topuk kalkışı, ayak yönü
foot = {}
for s, p in (("L", "l"), ("R", "r")):
	hv = C["toe" + s] - C["heel" + s]
	fy = unwrap(deg(np.arctan2(hv[:, 0], hv[:, 2])))
	fy = fy + 360.0 * np.round((hy - fy) / 360.0)
	ang = deg(np.arctan2(-(hv[:, 1]), np.linalg.norm(hv[:, [0, 2]], axis=1)))   # + topuk yukarıda
	ay_ = C["ank" + s][:, 1]
	flatm = ay_ < np.min(ay_) + 0.006
	base = np.median(ang[flatm])     # düz basışta (bilek en alçakta) işaretleyici farkı
	h = ang - base
	A_ = C["ank" + s]
	fwv = np.stack([np.sin(np.radians(fy)), np.zeros(N), np.cos(np.radians(fy))], 1)
	hr = np.radians(np.maximum(h, 0))[:, None]
	flat = A_ - fwv * OUR_FL * (1 - np.cos(hr)) - np.array([0, 1.0, 0]) * OUR_FL * np.sin(hr)
	# her ayağın kendi yer referansı (işaretleyici yerleşimi iki bilekte farklı: sağ bilek merkezi 5 cm yüksek çıkıyor)
	key = flat - np.array([0, OUR_AY + (np.min(ay_) - OUR_AY), 0])
	key[:, 1] = np.maximum(key[:, 1], 0.0)
	foot[p] = (key, fy, h)

# --- diz dönüşü (BodyMech _leg ile aynı nötr tanım)
def rot_between(a, b):
	v = np.cross(a, b); c = np.dot(a, b)
	if np.linalg.norm(v) < 1e-8: return np.eye(3)
	vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
	return np.eye(3) + vx + vx @ vx * (1 / (1 + c))
kr = {}
for s, p in (("L", "l"), ("R", "r")):
	out = []
	for i in range(N):
		S = C["hip" + s][i]; Kn = C["knee" + s][i]; An = C["ank" + s][i]
		dn = An - S; dn /= np.linalg.norm(dn)
		a_ = np.radians(hy[i])
		PBf = np.array([math.sin(a_), 0, math.cos(a_)])
		nk = rot_between(np.array([0, -1.0, 0]), dn) @ PBf if np.dot([0, -1, 0], dn) > -0.98 else PBf
		nk = nk - dn * np.dot(nk, dn); nk /= np.linalg.norm(nk)
		ak = Kn - S; ak = ak - dn * np.dot(ak, dn)
		if np.linalg.norm(ak) < 0.02: out.append(0.0); continue
		ak /= np.linalg.norm(ak)
		sa = math.degrees(math.atan2(np.dot(np.cross(nk, ak), dn), np.dot(nk, ak)))
		out.append(-sa)   # pole = Basis(dn, -krot) * neutral
	kr[p] = np.clip(np.array(out), -60, 60)

# --- kollar: omuzdan yön + uzanma, dirsek yönü göğüs çerçevesinde
def chest_basis(i):
	return np.stack([tl[i], tu[i], tf[i]], 1)   # sütunlar: sol, yukarı, ön
arm = {}
for s, p in (("L", "l"), ("R", "r")):
	sh_ = C["sho" + s]; el_ = C["elb" + s]; wr_ = C["wri" + s]
	ln_m = np.median(np.linalg.norm(el_ - sh_, axis=1) + np.linalg.norm(wr_ - el_, axis=1))
	r = nrm(wr_ - sh_)
	e = np.clip(np.linalg.norm(wr_ - sh_, axis=1) / ln_m, 0.15, 0.99)
	ev = []
	bw = []
	for i in range(N):
		dn = r[i]
		v = el_[i] - sh_[i]; v = v - dn * np.dot(v, dn)
		bw.append(np.linalg.norm(v))   # dirseğin çizgiden uzaklığı: büküm belirginliği
		v = v / max(np.linalg.norm(v), 1e-6)
		ev.append(v)   # model uzayı (em)
	ev = np.array(ev); bw = np.array(bw)
	# kol düzken dirsek yönü belirsiz (çizgiye 1-2 cm): büküm belirgin karelere ağırlık veren zaman ortalaması (takla atmasın)
	sm = np.zeros_like(ev)
	for i in range(N):
		lo, hi_ = max(0, i - 8), min(N, i + 9)
		w = (bw[lo:hi_] ** 2)[:, None] * np.exp(-((np.arange(lo, hi_) - i) / 5.0) ** 2)[:, None]
		sm[i] = (ev[lo:hi_] * w).sum(0) / max(w.sum(), 1e-9)
	sm = sm / np.maximum(np.linalg.norm(sm, axis=1, keepdims=True), 1e-6)
	arm[p] = (r, e, sm)

# OMUZ KUŞAĞI: omuz ekleminin göğüs çerçevesindeki kayması (duruştaki hâline göre) -> köprücük öne çıkma / kalkma açısı
shg = {}
for s_, p in (("L", "l"), ("R", "r")):
	q = np.array([chest_basis(i).T @ (C["sho" + s_][i] - C["neck"][i]) for i in range(N)])
	q0 = np.median(q[:max(3, int(0.08 * fps))], axis=0)
	dq = q - q0
	shg[p] = (deg(np.arctan2(dq[:, 2], 0.15)), deg(np.arctan2(dq[:, 1], 0.15)))
# hip anahtarı: kalça eklemleri ortası, dinlenmeye göre
pel = C["pelv"].copy()
hipk = pel - np.array([0, OUR_HJ, 0])
hipk[:, 2] -= 0.004

def v3(x):
	return [round(float(x[0]), 4), round(float(x[1]), 4), round(float(x[2]), 4)]

# ZİNCİR NOKTASI: vuruştan sonra vuran uzuv duruştaki uzaklığına döndüğü an (|r - r0| < %25 * |r_vurus - r0|)
rr = np.linalg.norm(A[:, I[EFF]] - A[:, I[ref]], axis=1)
r0 = rr[0]
rec_i = N - 1
for q in range(hi, N):
	if abs(rr[q] - r0) < 0.25 * abs(rr[hi] - r0):
		rec_i = q; break
# zaman eşlemesi: toparlanma (rec_i sonrası) args.rec kat hızlı
tw = np.array([i if i <= rec_i else rec_i + (i - rec_i) / args.rec for i in range(N)], float) / fps / args.spd
if args.thit > 0 and args.tlen > 0:
	# OYUN TEMPOSU (kural anim-own-rules): vuruşa kadar olan kısım thit'e, sonrası (tlen - thit)'e sıkışır
	h0 = tw[hi]; e0 = tw[N - 1]
	tw = np.where(tw <= h0, tw / max(h0, 1e-6) * args.thit, args.thit + (tw - h0) / max(e0 - h0, 1e-6) * (args.tlen - args.thit))
keys = []
idx = list(range(0, N, stp))
if idx[-1] != N - 1: idx.append(N - 1)
for i in idx:
	kk = {"t": round(float(tw[i]), 4), "m": True, "rt": v3(RT[i]),
		"hip": v3(hipk[i]), "hy": round(float(hy[i]), 2), "pp": round(float(pp[i]), 2), "pr": round(float(pr[i]), 2),
		"cy": round(float(cy[i]), 2), "ln": round(float(ln[i] + LN_CAL), 2), "rl": round(float(rl[i]), 2),
		"hdy": round(float(hdy[i]), 2), "hdp": round(float(hdp[i]), 2)}
	for p in ("l", "r"):
		kk[p + "f"] = v3(foot[p][0][i]); kk[p + "fy"] = round(float(foot[p][1][i]), 2); kk[p + "fh"] = round(float(foot[p][2][i]), 2)
		kk[p + "kr"] = round(float(kr[p][i]), 2)
		r, e, ev = arm[p]
		kk[p + "h"] = {"r": v3(r[i]), "e": round(float(e[i]), 3), "em": v3(ev[i])}
		kk[p + "sp"] = round(float(np.clip(shg[p][0][i], -25, 35)), 1); kk[p + "se"] = round(float(np.clip(shg[p][1][i], -15, 30)), 1)
	keys.append(kk)
if args.stance:
	# DURUŞ AYAKLARI: kayıttaki kişi düz (paralel ayak) duruyor; ayaklar dövüş duruşundaki yerinden başlar, attığı adımlar oradan
	# (ayak başına sabit kayma + ayak yönü farkı; gövde ve adımların kendisi kayıttan)
	IK0 = json.load(open("D:/Naruto 3D Game/godot/data/anim/idle_bounce.json"))["keys"][:-1]
	for p in ("lf", "rf"):
		m = np.mean([k[p] for k in IK0], axis=0)
		off = np.array(m) - np.array(keys[0][p]); off[1] = 0.0
		my = float(np.mean([k[p + "y"] for k in IK0]))
		oy = my - keys[0][p + "y"]
		for kk in keys:
			kk[p] = [round(float(kk[p][q] + off[q]), 4) for q in range(3)]
			kk[p + "y"] = round(kk[p + "y"] + oy, 3)
if args.bin > 0 or args.bout > 0:
	# DURUŞ BAĞLANTISI: başta / sonda ölçülmüş bekleme duruşunun ortalamasına yumuşak geçiş (aynı kişinin hazır duruşu kayıttan
	# kayda 10-60° oynuyor; zincirde sıçramasın). Ortadaki hareket ve vuruş birebir kayıt.
	IK = json.load(open("D:/Naruto 3D Game/godot/data/anim/idle_bounce.json"))["keys"][:-1]
	ANG = ("hy", "cy", "hdy", "lfy", "rfy")
	def mean_of(path):
		vals = []
		for k in IK:
			v = k
			for q in path: v = v[q]
			vals.append(v)
		return np.mean(np.array(vals, float), axis=0)
	def walk(k, path=()):
		for n, v in list((k if not path else k).items()):
			pass
	T = keys[-1]["t"]
	for kk in keys:
		t = kk["t"]
		a_in = 1.0 - min(1.0, t / args.bin) if args.bin > 0 else 0.0
		a_out = 1.0 - min(1.0, (T - t) / args.bout) if args.bout > 0 else 0.0
		a = max(a_in, a_out)
		a = a * a * (3 - 2 * a)
		if a <= 0: continue
		for n, v in list(kk.items()):
			if n in ("t", "m", "rt"): continue
			if isinstance(v, (int, float)) and not isinstance(v, bool):
				r = float(mean_of((n,)))
				if n in ANG: r += 360.0 * round((v - r) / 360.0)
				kk[n] = round(v + (r - v) * a, 3)
			elif isinstance(v, list):
				r = mean_of((n,))
				kk[n] = [round(v[q] + (r[q] - v[q]) * a, 4) for q in range(3)]
			elif isinstance(v, dict):
				for q, w in list(v.items()):
					r = mean_of((n, q))
					if isinstance(w, list):
						rr = [w[c] + (r[c] - w[c]) * a for c in range(3)]
						if q in ("r", "em"):
							ln_ = max(1e-6, sum(x * x for x in rr) ** 0.5); rr = [x / ln_ for x in rr]
						v[q] = [round(x, 4) for x in rr]
					else:
						v[q] = round(w + (float(r) - w) * a, 4)
if args.loop:
	# DÖNGÜ: son anahtar ilkine eşit olsun; kalan fark (konum, açı) zamanla doğrusal dağıtılır -> dikiş görünmez
	def num(x): return isinstance(x, (int, float)) and not isinstance(x, bool)
	k0, kn = keys[0], keys[-1]
	T = kn["t"]
	for kk in keys:
		u = kk["t"] / T
		for n, v in list(kk.items()):
			if n in ("t", "m", "rt"): continue
			if num(v):
				kk[n] = round(v - (kn[n] - k0[n]) * u, 3)
			elif isinstance(v, list):
				kk[n] = [round(v[q] - (kn[n][q] - k0[n][q]) * u, 4) for q in range(3)]
			elif isinstance(v, dict):
				for q, w in list(v.items()):
					if num(w): v[q] = round(w - (kn[n][q] - k0[n][q]) * u, 4)
					else: v[q] = [round(w[c] - (kn[n][q][c] - k0[n][q][c]) * u, 4) for c in range(3)]
# TEMAS: vuruş anında vuran uzvun başlangıç kökünden uzaklığı (öne / yükseklik); yumrukta bilekten 8 cm ileri boğum
EP = C[EFF][hi] + RT[hi]
out_eff = {"eff": EFF, "eff_fw": round(float(EP[2] + (0.08 if EFF.startswith("wri") else 0.0)), 3), "eff_y": round(float(EP[1]), 3)}
print("temas", out_eff)
out = {**out_eff, "len": round(float(tw[N - 1]), 4), "hit": round(float(tw[hi]), 4), "chain": round(float(tw[rec_i]), 4), "bm": True, "src": d["src"], "keys": keys}
json.dump(out, open("D:/Naruto 3D Game/godot/data/anim/%s.json" % (args.out or name), "w"))
# karakter oranında kanonik eklemler (karşılaştırma için)
json.dump({"fps": fps, "names": list(I.keys()), "J": np.stack([C[n] for n in I], 1).round(4).tolist(), "hit": hi, "spd": args.spd}, open("D:/Naruto 3D Game/_tmp/vp/%s_canon.json" % (args.out or name), "w"))
print("anahtar", len(keys), "sure %.2f vurus %.2f olcek %.3f" % (out["len"], out["hit"], K))
for i in idx[::6]:
	print("t=%.2f hy=%6.1f pp=%5.1f pr=%5.1f cy=%6.1f ln=%5.1f rl=%5.1f hdy=%6.1f | rf=%s rfh=%4.0f rfy=%6.1f rkr=%4.0f | lf=%s lfh=%3.0f lfy=%6.1f" % (
		i / fps, hy[i], pp[i], pr[i], cy[i], ln[i], rl[i], hdy[i], np.round(foot["r"][0][i], 2), foot["r"][2][i], foot["r"][1][i], kr["r"][i], np.round(foot["l"][0][i], 2), foot["l"][2][i], foot["l"][1][i]))
