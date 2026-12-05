# İtilme olaylarını bul: önce DURAN kişi (0.6 sn göğüs hızı < 0.35), sonra göğüs ani ivme; itme yönü = ilk 0.25 sn göğüs kayması (gövde çerçevesi)
import json, numpy as np, sys
out = []
for nm in sys.argv[1:]:
	d = json.load(open(nm + "_j.json")); J = np.array(d["J"]); I = {n: i for i, n in enumerate(d["names"])}; fps = d["fps"]
	ch = J[:, I["chest"]]; pv = J[:, I["pelv"]]
	fw = J[:, I["pelvFw"]] - pv; fw[:, 1] = 0; fw /= np.linalg.norm(fw, axis=1, keepdims=True)
	lat = np.cross([0, 1, 0], fw)
	v = np.gradient(ch, axis=0) * fps
	sp = np.linalg.norm(v[:, [0, 2]], axis=1)
	a = np.gradient(v, axis=0) * fps
	ah = np.linalg.norm(a[:, [0, 2]], axis=1)
	pre = int(0.6 * fps)
	last = -999
	for i in range(pre, len(J) - int(2 * fps)):
		if i - last < 1.5 * fps: continue
		if sp[i - pre:i - 2].max() < 0.35 and ah[i] > 6.0 and sp[i + 3] > 0.8:
			j = i + int(0.25 * fps)
			dp = ch[j] - ch[i]; dp[1] = 0
			f, l = fw[i - 3], lat[i - 3]
			fx, lx = float(dp @ f), float(dp @ l)
			ang = np.degrees(np.arctan2(lx, fx))   # 0 = öne savrulur (arkadan itildi), 180 = geriye (önden)
			# toparlanma: göğüs hızı tekrar < 0.3 olduğu an
			k = i + 3
			while k < len(J) - 1 and sp[k] > 0.3 and k - i < 4 * fps: k += 1
			out.append((nm, i, round(ang), round(float(np.hypot(fx, lx)), 2), round((k - i) / fps, 2), round(float(J[i, I["headF"], 1]), 2)))
			last = i
for o in out:
	print("%-26s kare %5d  savrulma yonu %4d  kayma %.2f  toparlanma %.2f sn  bas %.2f" % o)
json.dump(out, open("pushev.json", "w"))
