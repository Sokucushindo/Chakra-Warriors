"""Tüm GDScript dosyalarını derleyip hata var mı bakar (oyunu başlatmaz, pencere açmaz).
  python tools/gdcheck.py        -> oyun betikleri; hata yoksa 0, varsa hataları yazar ve 1 döner
  python tools/gdcheck.py tests  -> test betikleri de (eskimiş testler hata verebilir)
  python tools/gdcheck.py full   -> artımlı denetimi kapatır, her betiği yükler
Artımlı: son temiz denetimden (_tmp/.gdcheck_full) beri değişen / silinen betikler ve onlara adıyla ya da yoluyla bağlı
betikler yüklenir; otomatik yüklenen sistemler zaten her açılışta derlenir. Değişiklik yoksa Godot hiç açılmaz.
Her .gd değişikliğinden sonra, test / ölçüm koşusundan ÖNCE çalıştır."""
import os, re, subprocess, sys, time
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
exe = os.path.join(ROOT, "tools", "Godot_v4.7.2-stable_win64_console.exe")
t0 = time.time()
SCR = os.path.join(ROOT, "godot", "scripts")
STAMP = os.path.join(ROOT, "_tmp", ".gdcheck_full")
LIST = os.path.join(ROOT, "_tmp", "gdcheck_list.txt")


def res(f):
    return "res://" + os.path.relpath(f, os.path.join(ROOT, "godot")).replace(os.sep, "/")


allf = sorted(os.path.join(d, f) for d, _, fs in os.walk(SCR) for f in fs if f.endswith(".gd"))
extra = []
if "full" not in sys.argv and "tests" not in sys.argv and os.path.exists(STAMP):
    st = os.path.getmtime(STAMP)
    eski = set(open(STAMP, encoding="utf-8").read().split()) - {""}
    changed = [f for f in allf if os.path.getmtime(f) > st or res(f) not in eski]
    gone = sorted(eski - {res(f) for f in allf})
    if not changed and not gone and not any(a.startswith("--gdc-file=") for a in sys.argv[1:]):
        print("gdcheck: TEMİZ, değişen betik yok, 0 sn")
        sys.exit(0)
    keys = []
    for f in changed:
        keys.append(re.escape(res(f)))
        m = re.search(r"^class_name\s+(\w+)", open(f, encoding="utf-8", errors="replace").read(), re.M)
        if m:
            keys.append(r"\b%s\b" % m.group(1))
    for g in gone:
        keys.append(re.escape(g))
        keys.append(r"\b%s\b" % re.escape(os.path.splitext(os.path.basename(g))[0]))   # sınıf adı bilinmiyor: dosya adıyla da ara
    rx = re.compile("|".join(keys)) if keys else None
    sec = list(changed)
    if rx:
        for f in allf:
            if f not in sec and rx.search(open(f, encoding="utf-8", errors="replace").read()):
                sec.append(f)
    with open(LIST, "w", encoding="utf-8") as lf:
        lf.write("\n".join(res(f) for f in sec))
    extra = ["--gdc-list=" + LIST]
    print("gdcheck artımlı: %d değişen, %d silinen, %d betik yüklenecek" % (len(changed), len(gone), len(sec)))
try:
    r = subprocess.run([exe, "--log-file", os.path.join(ROOT, "_tmp", "test_godot.log"), "--headless", "--path", os.path.join(ROOT, "godot"), "--", "--test=res://tests/test_gdcheck.gd"] + (["--gdc-tests"] if "tests" in sys.argv else []) + [a for a in sys.argv[1:] if a.startswith("--gdc-file=")] + extra,
                       capture_output=True, timeout=180, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    out = (r.stdout + r.stderr).decode("utf-8", "replace")
except subprocess.TimeoutExpired as e:
    out = ((e.stdout or b"") + (e.stderr or b"")).decode("utf-8", "replace") + "\nGDCHECK HATA zaman aşımı"
lines = out.splitlines()
bad = []
for i, l in enumerate(lines):
    if re.search(r"Parse Error|Compile Error|Failed to load script|GDCHECK HATA", l):
        nxt = lines[i + 1].strip() if i + 1 < len(lines) else ""
        bad.append(l.strip() + ("  " + nxt if nxt.startswith("at:") else ""))
done = any(l.startswith("GDCHECK betik=") for l in lines)
seen = []
for b in bad:
    if b not in seen:
        seen.append(b)
seen.sort(key=lambda b: ("Could not resolve class" in b) or ("Could not parse global class" in b) or ("depended scripts" in b) or ("Failed to load script" in b) or b.startswith("GDCHECK HATA"))   # asıl hata başa
for b in seen[:40]:
    print(b)
if not done:
    print("GDCHECK tamamlanmadı (test betiği çalışmadı)")
print("gdcheck: %s, %d hata, %.0f sn" % ("TEMİZ" if not seen and done else "HATA VAR", len(seen), time.time() - t0))
if not seen and done:
    with open(STAMP, "w", encoding="utf-8") as sf:
        sf.write("\n".join(res(f) for f in allf))
    os.utime(STAMP, (t0, t0))   # denetim sırasında değişen betik bir sonrakinde yine denetlensin
sys.exit(0 if (not seen and done) else 1)
