"""Offline release checks. Run with Python 3.9+."""
from pathlib import Path
import hashlib,sys,zipfile,re,subprocess,os,shutil,tempfile,json
from xml.etree import ElementTree as ET
root=Path(__file__).resolve().parents[1]
os.chdir(root)
sys.dont_write_bytecode=True
sys.path.insert(0,str(root/'apps/windows'))
from route import gpx, coords
if not __debug__: raise SystemExit('Run without Python optimization')
for f in ['Drift.code-workspace','.vscode/tasks.json']:
    json.loads(Path(f).read_text())
for f in [Path('README.md'),Path('LICENSE.md'),*Path('docs').glob('*.md'),*Path('apps').glob('*/README.md')]:
    for link in re.findall(r'\]\(([^)]+)\)',f.read_text()):
        if not link.startswith(('https://','http://','#')):
            assert (f.parent/link.split('#')[0]).exists(),(f,link)
expected={'Drift-Android.apk':'classes.dex','Drift-macOS.zip':'Drift.app/Contents/MacOS/Drift','Drift-Windows.zip':'Start.cmd','Drift-iOS-source.zip':'Drift.xcodeproj/project.pbxproj'}
for row in Path('downloads/SHA256SUMS').read_text().splitlines():
    digest,name=row.split()
    required=expected.pop(name)
    f=Path('downloads')/name
    assert hashlib.sha256(f.read_bytes()).hexdigest()==digest,name
    with zipfile.ZipFile(f) as z:
        assert z.testzip() is None
        assert any(p.endswith(required) for p in z.namelist()),name
        for p in z.namelist():
            assert not p.startswith('/') and '..' not in Path(p).parts
            assert not re.search(r'(?i)(\.p12|\.jks|\.key|\.mobileprovision|\.pem|\.ipa|\.a|\.xcuserstate|pairing.*\.plist)$',p),p
            if p.endswith('.plist'): assert Path(p).name=='Info.plist'
            assert not re.search(rb'(/Users/|BEGIN [A-Z ]*PRIVATE KEY|github_pat_|ghp_[A-Za-z0-9]{30})',z.read(p)),p
    print('OK',name)
assert not expected
route=ET.fromstring(gpx([(0,179.999),(0,-179.999)],10))
points=route.findall('.//{*}trkpt')
assert 20<len(points)<26 and all(abs(float(p.get('lon')))>179 for p in points)
for fn,args in [(coords,(91,0)),(gpx,([(1,1),(1,1)],1)),(gpx,([(0,0),(0,90)],1))]:
    try: fn(*args)
    except ValueError: continue
    raise AssertionError(args)
print('OK Windows GPX generation and validation')
compile(Path('apps/windows/drift.py').read_text(encoding='utf8'),'drift.py','exec')
if shutil.which("javac") and shutil.which("java") and subprocess.run(["javac","-version"],capture_output=True).returncode == 0:
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['javac','-d',tmp,'apps/android/src/Route.java','apps/android/tests/RouteTest.java'],check=True)
        subprocess.run(['java','-ea','-cp',tmp,'app.drift.mockgps.RouteTest'],check=True)
else: print('Skipped Android route tests (JDK missing)')
