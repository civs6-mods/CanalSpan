"""Build the installable mod without a game installation or third-party assets."""
from pathlib import Path
import argparse, hashlib, json, xml.etree.ElementTree as ET, zipfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT/'src/CanalSpan'
parser = argparse.ArgumentParser()
parser.add_argument('--output', type=Path, default=ROOT/'dist')
args = parser.parse_args()
manifest = ET.parse(SOURCE/'CanalSpan.modinfo').getroot()
version = json.loads((ROOT/'package.json').read_text(encoding='utf8'))['version']
assert manifest.get('version') == '12' and version == '0.6.0-preview', 'Review release mapping when upgrading'
files = {}
for name in ['CanalSpan.modinfo']+[e.text for e in manifest.findall('./Files/File')]:
    path = (SOURCE/name).resolve()
    assert path.is_relative_to(SOURCE.resolve()) and path.is_file(), name
    entry = 'CanalSpan/'+path.relative_to(SOURCE.resolve()).as_posix()
    assert entry not in files, entry
    files[entry] = path.read_bytes()
files['CanalSpan/README.md'] = (ROOT/'docs/package-readme.md').read_bytes()
args.output.mkdir(parents=True,exist_ok=True)
archive = args.output/f'CanalSpan-{version}.zip'
temporary = archive.with_suffix('.zip.partial')
with zipfile.ZipFile(temporary,'w',compression=zipfile.ZIP_DEFLATED) as z:
    for name,data in sorted(files.items()):
        info = zipfile.ZipInfo(name, date_time=(1980,1,1,0,0,0))
        info.compress_type = zipfile.ZIP_DEFLATED
        info.external_attr = 0o100644 << 16
        z.writestr(info,data)
with zipfile.ZipFile(temporary) as z:
    assert z.testzip() is None and set(z.namelist()) == set(files)
    for name,data in files.items(): assert z.read(name) == data,name
temporary.replace(archive)
print(json.dumps({'archive':str(archive),'files':len(files),'sha256':hashlib.sha256(archive.read_bytes()).hexdigest()},indent=2))
