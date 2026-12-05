import sys, glob, json, numpy as np, ezc3d, os
for f in sorted(glob.glob("../mocap/accad/*/*.c3d")):
	try:
		c = ezc3d.c3d(f)
	except Exception as e:
		print("HATA", f, e); continue
	L = [l.split(":")[-1] for l in c["parameters"]["POINT"]["LABELS"]["value"]]
	P = c["data"]["points"][:3].transpose(2, 1, 0) / 1000.0
	I = {n: i for i, n in enumerate(L)}
	if "LFWT" not in I: continue
	g = lambda n, fr: P[fr, I[n]]
	def info(fr):
		lat = g("LFWT", fr) - g("RFWT", fr); lat[2] = 0
		ant = (g("LFWT", fr) + g("RFWT", fr)) / 2 - (g("LBWT", fr) + g("RBWT", fr)) / 2; ant[2] = 0
		ant /= np.linalg.norm(ant)
		d = (g("LANK", fr) - g("RANK", fr))
		return "L-onde" if np.dot(d[:2], ant[:2]) > 0.08 else ("R-onde" if np.dot(d[:2], ant[:2]) < -0.08 else "paralel")
	n = P.shape[0]
	try:
		a, b = info(5), info(n - 5)
	except Exception as e:
		print("%-55s eksik isaretleyici %s" % (os.path.basename(f)[:55], e)); continue
	print("%-55s %5.2f sn  bas:%s  son:%s" % (os.path.basename(f)[:55], n / 120.0, a, b))
