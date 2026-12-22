"""Generate Android/iOS shells with the local Flutter SDK, retaining the app source."""
from pathlib import Path
import os, shutil, subprocess, tempfile, sys
from xml.etree import ElementTree as ET
import plistlib
root = Path(__file__).resolve().parents[1]
executable = 'flutter.bat' if os.name == 'nt' else 'flutter'
project_flutter = root / '.fvm' / 'flutter_sdk' / 'bin' / executable
flutter = str(project_flutter) if project_flutter.is_file() else shutil.which('flutter')
if not flutter:
    sys.exit('Install Flutter stable (3.38+ recommended) and add it to PATH.')
with tempfile.TemporaryDirectory() as temp:
    target = Path(temp) / 'masroufi'
    subprocess.run([flutter,'create','--platforms=android,ios','--org','com.masroufi','--project-name','masroufi','--no-pub',str(target)],check=True)
    for name in ['android','ios','.metadata']:
        dest = root / name
        if not dest.exists():
            source=target/name
            if source.is_dir(): shutil.copytree(source,dest)
            else: shutil.copy2(source,dest)
manifest = root/'android/app/src/main/AndroidManifest.xml'
ns='http://schemas.android.com/apk/res/android'
ET.register_namespace('android',ns)
tree=ET.parse(manifest); element=tree.getroot()
if not any(e.get('{'+ns+'}name')=='android.permission.INTERNET' for e in element.findall('uses-permission')):
    element.insert(0,ET.Element('uses-permission',{'{'+ns+'}name':'android.permission.INTERNET'}))
app=element.find('application'); app.set('{'+ns+'}label','مصروفي')
# Avoid exporting local financial records via Android automatic backups.
app.set('{'+ns+'}allowBackup','false')
tree.write(manifest,encoding='utf-8',xml_declaration=True)
# Copy bundled logo sizes to the generated launcher icon locations.
import json
icons=root/'scripts/icons'
for density,size in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    file=root/f'android/app/src/main/res/mipmap-{density}/ic_launcher.png'
    if file.parent.exists(): shutil.copy2(icons/f'{size}.png',file)
catalog=root/'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for item in json.loads((catalog/'Contents.json').read_text())['images']:
    if 'filename' not in item: continue
    size=round(float(item['size'].split('x')[0])*float(item.get('scale','1x').rstrip('x')))
    icon=icons/f'{size}.png'
    if icon.exists(): shutil.copy2(icon,catalog/item['filename'])
plist=root/'ios/Runner/Info.plist'
with plist.open('rb') as f: values=plistlib.load(f)
values['CFBundleDisplayName']='مصروفي'
with plist.open('wb') as f: plistlib.dump(values,f)
subprocess.run([flutter,'pub','get'],cwd=root,check=True)
print('Native projects generated. Run flutter analyze, flutter test, then flutter run.')
