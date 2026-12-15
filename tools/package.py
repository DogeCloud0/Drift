"""Build the three source/controller downloads and checksum list on macOS."""
from pathlib import Path
import hashlib, subprocess, zipfile, os
root=Path(__file__).resolve().parents[1]
os.chdir(root)
out=root/'downloads'
apk=out/'Drift-Android.apk'
if not apk.exists(): raise SystemExit('Copy a verified signed APK into downloads first.')
mac=Path('apps/macos/Drift.app')
subprocess.run(['codesign','--verify','--strict',str(mac)],check=True)
files=[apk]
for name,platform in [('Drift-macOS','macos'),('Drift-Windows','windows'),('Drift-iOS-source','ios')]:
    folder=Path('apps')/platform
    names=subprocess.check_output(['git','ls-files','-z','--',str(folder)]).decode().split('\0')
    paths=[Path(n) for n in names if n]
    if folder/'README.md' not in paths: raise SystemExit('Stage source files first')
    if platform=='macos': paths.extend(p for p in mac.rglob('*') if p.is_file())
    target=out/(name+'.zip')
    with zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED) as z:
        for p in sorted(paths):
            if p.is_symlink() or p.suffix.lower() in ('.p12','.key','.a','.ipa','.mobileprovision','.jks','.pem') or (p.suffix.lower()=='.plist' and p.name!='Info.plist'):
                raise SystemExit('Unexpected package input: '+str(p))
            z.write(p,name+'/'+p.relative_to(folder).as_posix())
        if platform!='ios':
            z.writestr(name+'/LICENSE.txt',Path('LICENSE.md').read_text().split('## Other components')[0])
    files.append(target)
(out/'SHA256SUMS').write_text(''.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.name+'\n' for p in sorted(files)))
