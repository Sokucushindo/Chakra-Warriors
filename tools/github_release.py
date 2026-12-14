## GitHub release: python tools/github_release.py "notlar"
## VERSION'daki sürümle release açar ve ChakraWarriors_vX.Y.Z.zip'i yükler (kimlik: git credential / Git Credential Manager).
import subprocess, json, urllib.request, urllib.error, sys, os

os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
out = subprocess.run(['git', 'credential', 'fill'], input='protocol=https\nhost=github.com\n\n', capture_output=True, text=True).stdout
tok = dict(l.split('=', 1) for l in out.splitlines() if '=' in l).get('password')
if not tok:
    sys.exit('GitHub kimliği yok (önce bir kez git push ile giriş yap)')
H = {'Authorization': 'token ' + tok, 'Accept': 'application/vnd.github+json'}
repo = 'Sokucushindo/Chakra-Warriors'
tag = 'v' + open('VERSION').read().strip()
zipn = 'ChakraWarriors_%s.zip' % tag
notes = sys.argv[1] if len(sys.argv) > 1 else ''
body = {'tag_name': tag, 'target_commitish': 'main', 'name': 'Chakra Warriors ' + tag,
        'body': notes + '\n\nDownload: ChakraWarriorsLauncher.exe (installs the game and keeps it updated automatically) or ' + zipn +
                ' (unzip it and run ChakraWarriorsLauncher.exe or ChakraWarriors.exe inside the ChakraWarriors folder).'}
req = urllib.request.Request('https://api.github.com/repos/%s/releases' % repo, data=json.dumps(body).encode(), headers=H, method='POST')
try:
    r = json.load(urllib.request.urlopen(req))
except urllib.error.HTTPError as e:
    sys.exit('release hata %s %s' % (e.code, e.read()[:300]))
up = r['upload_url'].split('{')[0] + '?name=' + zipn
# curl -T ile akışla (2026-12-14: read() 1.4 GB'ı belleğe alıp bellek darlığında öldü, urllib akışı sonda 408 aldı)
cp = subprocess.run(['curl', '-sS', '-X', 'POST', '-T', zipn, '-H', 'Authorization: token ' + tok, '-H', 'Content-Type: application/zip', up],
                    capture_output=True, text=True)
a = json.loads(cp.stdout or '{}')
print('OK', r['html_url'], a.get('state'), a.get('size'), cp.stderr[-300:])
# launcher ayrıca: yeni oyuncu yalnız bu küçük exe'yi indirir, oyunu o kurar ve günceller (tools/build_launcher.py)
ln = os.path.join('launcher', 'bin', 'ChakraWarriorsLauncher.exe')
req = urllib.request.Request(r['upload_url'].split('{')[0] + '?name=ChakraWarriorsLauncher.exe', data=open(ln, 'rb').read(),
                             headers=dict(H, **{'Content-Type': 'application/vnd.microsoft.portable-executable'}), method='POST')
a = json.load(urllib.request.urlopen(req, timeout=600))
print('OK launcher', a['state'], a['size'])
