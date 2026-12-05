import json, numpy as np, cv2, sys
ev = json.load(open("pushev.json"))
SEG = [("hipL","hipR"),("hipL","kneeL"),("kneeL","ankL"),("hipR","kneeR"),("kneeR","ankR"),("ankL","toeL"),("ankR","toeR"),("shoL","shoR"),("shoL","elbL"),("elbL","wriL"),("shoR","elbR"),("elbR","wriR"),("neck","headF"),("pelv","neck")]
W = 170; rows = []
cache = {}
for nm, i, ang, kay, top, bas in ev:
	if nm not in cache:
		d = json.load(open(nm + "_j.json")); cache[nm] = (np.array(d["J"]), {n: k for k, n in enumerate(d["names"])}, d["fps"])
	J, I, fps = cache[nm]
	pv = J[i, I["pelv"]]; fw = J[i - 3, I["pelvFw"]] - J[i - 3, I["pelv"]]; fw[1] = 0; fw /= np.linalg.norm(fw); lat = np.cross([0, 1, 0], fw)
	cells = []
	for k in range(8):
		f = i - 3 + int(k * 0.2 * fps)
		img = np.full((W, W * 2, 3), 30, np.uint8)
		for vi in range(2):
			def P(p):
				q = p - pv
				x = q @ (fw if vi == 0 else lat)
				return (int(vi * W + W / 2 + x * 55), int(W - 10 - p[1] * 55))
			for a, b in SEG:
				col = (0, 140, 255) if a.endswith("L") or b.endswith("L") else (235, 235, 235)
				cv2.line(img, P(J[f, I[a]]), P(J[f, I[b]]), col, 2, cv2.LINE_AA)
		cv2.putText(img, "%.1f" % ((f - i) / fps), (4, 12), 0, 0.35, (200, 200, 200), 1)
		cells.append(img)
	row = np.hstack(cells)
	cv2.putText(row, "%s %d yon %d" % (nm[-8:], i, ang), (4, W - 2), 0, 0.4, (0, 255, 0), 1)
	rows.append(row)
cv2.imwrite("pushsheet.jpg", np.vstack(rows))
