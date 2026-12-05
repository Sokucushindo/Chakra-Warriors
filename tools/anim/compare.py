# Gerçek (ölçüm) - benim (oyun) karşılaştırması: eklem başına fark (cm) + üst üste iskelet (yan/ön/üst) + oyun görüntüsü -> mp4
# python compare.py ad TAG [adim] -> _tmp/vp/cmp_<TAG>.mp4, cmp_<TAG>.jpg (seyrek tabaka), konsola hata tablosu
import sys, json, numpy as np, cv2, os

name, tag = sys.argv[1], sys.argv[2]
step = sys.argv[3] if len(sys.argv) > 3 else "0"
BM = "D:/Naruto 3D Game/_tmp/bm/"
VP = "D:/Naruto 3D Game/_tmp/vp/"
cn = json.load(open(VP + name + "_canon.json"))
CJ = np.array(cn["J"]); CI = {n: i for i, n in enumerate(cn["names"])}; fps = cn["fps"]
BONES = ["LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot", "LeftToes", "RightToes", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "Neck", "Head", "Hips", "UpperChest"]
MAP = {"hipL": "LeftUpperLeg", "hipR": "RightUpperLeg", "kneeL": "LeftLowerLeg", "kneeR": "RightLowerLeg", "ankL": "LeftFoot", "ankR": "RightFoot",
	"shoL": "LeftUpperArm", "shoR": "RightUpperArm", "elbL": "LeftLowerArm", "elbR": "RightLowerArm", "wriL": "LeftHand", "wriR": "RightHand", "neck": "Neck"}
mine = []
for line in open(BM + "out_%s.txt" % tag, encoding="utf-8", errors="ignore"):
	if line.startswith("JD %s " % step):
		p = line.split()
		t = float(p[2])
		pts = [list(map(float, q.split(","))) for q in p[3].strip(";").split(";")]
		mine.append((t, {b: np.array(pts[i]) for i, b in enumerate(BONES)}))
print("kare", len(mine))
err_rows = []
for t, M in mine:
	f = min(len(CJ) - 1, int(round(t * fps)))
	e = {n: np.linalg.norm(CJ[f, CI[n]] - M[b]) * 100 for n, b in MAP.items()}
	err_rows.append((t, e))
names = list(MAP.keys())
print("ortalama fark (cm):", " ".join("%s=%.1f" % (n, np.mean([r[1][n] for r in err_rows])) for n in names))
print("en kotu kareler:")
worst = sorted(err_rows, key=lambda r: -max(r[1].values()))[:6]
for t, e in worst:
	k = max(e, key=e.get)
	print("  t=%.2f en buyuk %s %.1f cm | ort %.1f" % (t, k, e[k], np.mean(list(e.values()))))
for t, e in err_rows[::6]:
	print("t=%.2f ort %.1f  " % (t, np.mean(list(e.values()))) + " ".join("%s %.0f" % (n, e[n]) for n in names))

# --- oran bağımsız: uzuv YÖNÜ farkı (derece) — kemik boyları farklı olsa da poz aynıysa 0
SEGD = {"uylukL": ("hipL", "kneeL"), "uylukR": ("hipR", "kneeR"), "baldirL": ("kneeL", "ankL"), "baldirR": ("kneeR", "ankR"),
	"kolL": ("shoL", "elbL"), "kolR": ("shoR", "elbR"), "onkolL": ("elbL", "wriL"), "onkolR": ("elbR", "wriR"),
	"govde": ("pelv", "neck"), "omuz": ("shoR", "shoL"), "legen": ("hipR", "hipL")}
MAPX = dict(MAP); MAPX["pelv"] = "Hips"
def dirv(P, a, b):
	v = P(b) - P(a); return v / max(np.linalg.norm(v), 1e-6)
CH = json.load(open("D:/Naruto 3D Game/godot/data/anim/%s.json" % name)).get("chain", 99.0)
ang_rows = []
for t, M in mine:
	if t < 0.13 or t > CH: continue   # baştaki duruş geçişi ve zincir sonrası (hızlandırılmış toparlanma) birebir kayıt değil
	f = min(len(CJ) - 1, int(round(t * fps)))
	cP = lambda n: CJ[f, CI[n]]
	mP = lambda n: (M["LeftUpperLeg"] + M["RightUpperLeg"]) / 2 if n == "pelv" else M[MAPX[n]]
	ang_rows.append((t, {k: np.degrees(np.arccos(np.clip(np.dot(dirv(cP, *v), dirv(mP, *v)), -1, 1))) for k, v in SEGD.items()}))
print("uzuv yonu farki (derece, ort/en cok):", " ".join("%s=%.0f/%.0f" % (k, np.mean([r[1][k] for r in ang_rows]), np.max([r[1][k] for r in ang_rows])) for k in SEGD))
import os as _o
if _o.environ.get("DETAY"):
	for t, e in ang_rows:
		print("  t=%.2f " % t + " ".join("%s=%.0f" % (k, e[k]) for k in _o.environ["DETAY"].split(",")))
# oranlar
f0 = 0
print("oran: gercek govde %.3f omuz gen %.3f kol %.3f | benim govde %.3f omuz gen %.3f kol %.3f" % (
	np.linalg.norm((CJ[f0, CI["shoL"]] + CJ[f0, CI["shoR"]]) / 2 - CJ[f0, CI["pelv"]]), np.linalg.norm(CJ[f0, CI["shoL"]] - CJ[f0, CI["shoR"]]),
	np.linalg.norm(CJ[f0, CI["shoL"]] - CJ[f0, CI["elbL"]]) + np.linalg.norm(CJ[f0, CI["elbL"]] - CJ[f0, CI["wriL"]]),
	np.linalg.norm((mine[0][1]["LeftUpperArm"] + mine[0][1]["RightUpperArm"]) / 2 - (mine[0][1]["LeftUpperLeg"] + mine[0][1]["RightUpperLeg"]) / 2),
	np.linalg.norm(mine[0][1]["LeftUpperArm"] - mine[0][1]["RightUpperArm"]),
	np.linalg.norm(mine[0][1]["LeftUpperArm"] - mine[0][1]["LeftLowerArm"]) + np.linalg.norm(mine[0][1]["LeftLowerArm"] - mine[0][1]["LeftHand"])))

# --- çizim
SEG = [("hipL", "hipR"), ("hipL", "kneeL"), ("kneeL", "ankL"), ("hipR", "kneeR"), ("kneeR", "ankR"), ("shoL", "shoR"), ("shoL", "elbL"), ("elbL", "wriL"),
	("shoR", "elbR"), ("elbR", "wriR"), ("neck", "head")]
def cpts(f):
	d = {n: CJ[f, CI[n]] for n in names}
	d["head"] = (CJ[f, CI["headF"]] + CJ[f, CI["headB"]]) / 2
	d["hip"] = (d["hipL"] + d["hipR"]) / 2
	d["sho"] = (d["shoL"] + d["shoR"]) / 2
	return d
def mpts(M):
	d = {n: M[b] for n, b in MAP.items()}
	d["head"] = M["Head"] + np.array([0, 0.09, 0])
	d["hip"] = (d["hipL"] + d["hipR"]) / 2
	d["sho"] = (d["shoL"] + d["shoR"]) / 2
	return d
VIEWS = [("YAN (sag)", lambda p: (-p[2], p[1])), ("ON (rakip)", lambda p: (-p[0], p[1])), ("UST", lambda p: (-p[0], -p[2]))]
W = 300
def panel(c, m, vi, label):
	img = np.full((W, W, 3), 30, np.uint8)
	pr = VIEWS[vi][1]
	sc = W / 2.6
	def P(p):
		x, y = pr(p)
		oy = 0.0 if vi < 2 else 0.0
		return (int(W / 2 + x * sc), int(W - 15 - y * sc) if vi < 2 else int(W / 2 - y * sc))
	if vi < 2:
		cv2.line(img, (0, W - 15), (W, W - 15), (80, 80, 80), 1)
	for d, col, th in ((c, (235, 235, 235), 3), (m, (0, 140, 255), 2)):
		for a, b in SEG + [("hip", "sho")]:
			cl = col if not (a.endswith("L") or b.endswith("L")) else tuple(int(x * 0.65) for x in col)
			cv2.line(img, P(d[a]), P(d[b]), cl, th, cv2.LINE_AA)
		cv2.circle(img, P(d["head"]), 9, col, th, cv2.LINE_AA)
	# rakip yönü oku (+Z)
	cv2.putText(img, VIEWS[vi][0], (5, 16), 0, 0.45, (200, 200, 200), 1)
	cv2.putText(img, label, (5, W - 2), 0, 0.4, (200, 200, 200), 1)
	return img
frames = []
for idx, (t, M) in enumerate(mine):
	f = min(len(CJ) - 1, int(round(t * fps)))
	c = cpts(f); m = mpts(M)
	e = err_rows[idx][1]
	lab = "t=%.2f  fark ort %.0f cm" % (t, np.mean(list(e.values())))
	row = [panel(c, m, v, lab if v == 0 else "beyaz=gercek turuncu=ben") for v in range(3)]
	gi = []
	for v in range(2):
		fn = BM + "%s_%s_%02d_%d.jpg" % (tag, step, idx, v)
		if os.path.exists(fn):
			g = cv2.imread(fn); g = cv2.resize(g, (int(g.shape[1] * W / g.shape[0]), W)); gi.append(g)
	frames.append(np.hstack(gi + row))
h, w = frames[0].shape[:2]
vw = cv2.VideoWriter(VP + "cmp_%s.mp4" % tag, cv2.VideoWriter_fourcc(*"mp4v"), 30, (w, h))
for fr in frames: vw.write(fr)
vw.release()
sel = frames[::max(1, len(frames) // 12)][:12]
cv2.imwrite(VP + "cmp_%s.jpg" % tag, np.vstack(sel), [cv2.IMWRITE_JPEG_QUALITY, 82])
print("video", VP + "cmp_%s.mp4" % tag, w, h)
