# -*- coding: utf-8 -*-
"""en.json'a çeviri ekle: python tools/add_en.py dosya.json  (dosya: {"Türkçe": "English"}); var olanlara dokunmaz."""
import json, sys
src = json.load(open(sys.argv[1], encoding="utf-8"))
fn = "godot/data/i18n/en.json"
raw = open(fn, "rb").read().decode("utf-8"); nl = "\r\n" if "\r\n" in raw else "\n"
cur = json.loads(raw)
add = [k for k in src if k not in cur]
if add:
    body = raw[:raw.rstrip().rfind("}")].rstrip()
    if not body.endswith(","): body += ","
    raw = body + nl + ("," + nl).join(json.dumps(k, ensure_ascii=False) + ": " + json.dumps(src[k], ensure_ascii=False) for k in add) + nl + "}" + nl
    json.loads(raw)
    open(fn, "wb").write(raw.encode("utf-8"))
print("eklendi", len(add), "/", len(src))
