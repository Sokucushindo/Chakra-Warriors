# python stick.py ad [adim] -> ad_stick.jpg : 3/4 açıdan çöp adam karelerı (sol bacak/kol mavi, sağ kırmızı), kare no yazılı
import sys, json, numpy as np
from PIL import Image, ImageDraw
nm = sys.argv[1]; st = int(sys.argv[2]) if len(sys.argv) > 2 else 12
d = json.load(open(nm + "_j.json")); N = d["names"]; J = np.array(d["J"]); ix = {n: i for i, n in enumerate(N)}
B = [("ankL","kneeL","L"),("kneeL","hipL","L"),("ankR","kneeR","R"),("kneeR","hipR","R"),("hipL","hipR","C"),("pelv","neck","C"),("neck","headF","C"),
	("shoL","elbL","L"),("elbL","wriL","L"),("shoR","elbR","R"),("elbR","wriR","R"),("shoL","shoR","C"),("ankL","toeL","L"),("ankR","toeR","R")]
fr = list(range(0, len(J), st)); W = 200; H = 260; cols = 10
img = Image.new("RGB", (W * cols, H * ((len(fr) + cols - 1) // cols)), (30, 30, 30)); dr = ImageDraw.Draw(img)
p0 = J[0, ix["pelv"]]
# kayıt Z yukarı mı Y yukarı mı: en büyük ortalama baş yüksekliği ekseni
up = int(np.argmax(np.abs(np.mean(J[:, ix["headF"]] - J[:, ix["ankL"]], axis=0))))
ax = [a for a in range(3) if a != up]
for k, f in enumerate(fr):
	ox = (k % cols) * W + W // 2; oy = (k // cols) * H + H - 20
	def P(n):
		v = J[f, ix[n]] - p0
		x = v[ax[0]] * 0.8 + v[ax[1]] * 0.5; y = v[up] + v[ax[1]] * 0.25 * 0
		return (ox + x * 110, oy - (J[f, ix[n]][up] - J[0, ix["ankL"]][up]) * 110)
	for a, b, s in B:
		dr.line([P(a), P(b)], fill={"L": (80, 140, 255), "R": (255, 90, 90), "C": (220, 220, 220)}[s], width=3)
	dr.text((ox - W // 2 + 4, oy - H + 24), str(f), fill=(255, 255, 0))
img.save(nm + "_stick.jpg", quality=75); print(nm, len(J), "kare")
