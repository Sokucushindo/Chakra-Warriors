# en.json'a çeviri ekle/güncelle (satır başına bir kayıt biçimini korur): python tools/i18n_add.py pairs.json  ([[tr, en], ...])
import json, sys
p = "D:/Naruto 3D Game/godot/data/i18n/en.json"
b = open(p, "rb").read(); crlf = b"\r\n" in b
s = b.decode("utf-8").replace("\r\n", "\n")
cur = json.loads(s)
pairs = json.load(open(sys.argv[1], encoding="utf-8"))
lines = s.rstrip().split("\n")
assert lines[-1].strip() == "}"
add = []
for tr, en in pairs:
	if tr in cur:
		key = json.dumps(tr, ensure_ascii=False) + ":"
		for i, l in enumerate(lines):
			if l.lstrip().startswith(key):
				end = "," if l.rstrip().endswith(",") else ""
				lines[i] = key + " " + json.dumps(en, ensure_ascii=False) + end
				break
	else:
		add.append(json.dumps(tr, ensure_ascii=False) + ": " + json.dumps(en, ensure_ascii=False))
if add:
	if not lines[-2].rstrip().endswith(","):
		lines[-2] = lines[-2].rstrip() + ","
	lines = lines[:-1] + [a + "," for a in add[:-1]] + [add[-1], "}"]
out = "\n".join(lines) + "\n"
json.loads(out)
if crlf: out = out.replace("\n", "\r\n")
open(p, "wb").write(out.encode("utf-8"))
print("eklendi", len(add), "guncellendi", len(pairs) - len(add))
