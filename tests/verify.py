"""Run real Lua modules against mocks and validate a copy of a GS database."""
from pathlib import Path
import argparse, hashlib, json, shutil, sqlite3, subprocess, tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'src/CanalSpan'
p = argparse.ArgumentParser()
p.add_argument('--database', type=Path, help='Optional loaded Gathering Storm DebugGameplay.sqlite (read only)')
p.add_argument('--lua', type=Path, default=ROOT/'node_modules/fengari-node-cli/src/lua-cli.js')
p.add_argument('--report', type=Path)
p.add_argument('--bridge', type=Path, help='Optional installed BridgeSpan v53 or v54 directory for the 24 adapter combinations')
args = p.parse_args()
report = {'lua': [], 'database': str(args.database) if args.database else None, 'files': {}, 'skipped': []}
node = shutil.which('node')
assert node and args.lua.is_file(), 'Node and fengari-node-cli are required'
for filename, sentinel in [('test_canals.lua', 'CS_TESTS_PASS'), ('test_engineering.lua','CS_ENGINEERING_PASS'), ('test_ui_engineering.lua','CS_ENGINEERING_UI_PASS'), ('test_ui_production.lua', 'CS_PRODUCTION_PASS'), ('test_ui_addon.lua', 'CS_UI_ADDON_PASS'), ('test_ui_picker.lua', 'CS_PICKER_PASS'), ('test_ui_start.lua','CS_START_UI_PASS')]:
    extra = []
    if filename == 'test_ui_addon.lua':
        if not args.bridge:
            report['skipped'].append('BridgeSpan adapter combinations: pass --bridge to enable')
            continue
        assert args.bridge.is_dir(), 'BridgeSpan directory not found'
        extra = [args.bridge.resolve().as_posix().rstrip('/')+'/']
    out = subprocess.run([node, str(args.lua), str(ROOT/'tests'/filename), *extra], cwd=ROOT,
                         capture_output=True, text=True, encoding='utf8')
    # Fengari can print a Lua failure while returning exit code zero.
    assert out.returncode == 0 and sentinel in out.stdout and not out.stderr, out.stdout + out.stderr
    report['lua'].append(next(s for s in out.stdout.splitlines() if sentinel in s))
if args.database:
    with tempfile.TemporaryDirectory(prefix='canalspan-verify-') as temp:
        target = Path(temp)/'gameplay.sqlite'
        shutil.copy2(args.database, target)
        c = sqlite3.connect(target)
        assert c.execute("SELECT name FROM sqlite_master WHERE name='Districts_XP2'").fetchone(), 'A Gathering Storm database is required'
        counter = iter(range(2000000000, 2100000000))
        c.create_function('Make_Hash', 1, lambda _: next(counter))
        c.execute("DELETE FROM Projects WHERE ProjectType GLOB 'PROJECT_CS_REPAIR_*'")
        c.execute("DELETE FROM Buildings WHERE BuildingType GLOB 'BUILDING_CS_REPAIR_*'")
        c.execute("DELETE FROM Types WHERE Type GLOB 'PROJECT_CS_REPAIR_*' OR Type GLOB 'BUILDING_CS_REPAIR_*'")
        for table in ('District_ValidTerrains', 'Districts_XP2', 'Districts'):
            c.execute(f"DELETE FROM {table} WHERE DistrictType GLOB 'DISTRICT_CS_CANAL_*' OR DistrictType IN ('DISTRICT_CS_WORKSITE_SEGMENT','DISTRICT_CS_LONG_CANAL','DISTRICT_CS_LONG_CANAL_SEGMENT')")
        c.execute("DELETE FROM Types WHERE Type GLOB 'DISTRICT_CS_CANAL_*' OR Type IN ('DISTRICT_CS_WORKSITE_SEGMENT','DISTRICT_CS_LONG_CANAL','DISTRICT_CS_LONG_CANAL_SEGMENT')")
        native = c.execute("SELECT * FROM Districts WHERE DistrictType='DISTRICT_CANAL'").fetchone()
        native_xp2 = c.execute("SELECT * FROM Districts_XP2 WHERE DistrictType='DISTRICT_CANAL'").fetchone()
        replacements = c.execute('SELECT * FROM DistrictReplaces ORDER BY CivUniqueDistrictType').fetchall()
        buildings = c.execute('SELECT * FROM Buildings ORDER BY BuildingType').fetchall()
        xp2 = c.execute('SELECT * FROM Buildings_XP2 ORDER BY BuildingType').fetchall()
        before_fk = set(c.execute('PRAGMA foreign_key_check'))
        c.executescript((SOURCE/'Data.sql').read_text(encoding='utf8'))
        c.executescript((SOURCE/'Completed.sql').read_text(encoding='utf8'))
        assert c.execute("SELECT * FROM Districts_XP2 WHERE DistrictType='DISTRICT_CANAL'").fetchone() == native_xp2
        assert c.execute('SELECT * FROM DistrictReplaces ORDER BY CivUniqueDistrictType').fetchall() == replacements
        # Completed tiles must remain eligible for real unit pillage. The zero
        # player cap, rather than InternalOnly, gates direct human/AI starts.
        assert c.execute("SELECT InternalOnly,RequiresPopulation,Maintenance,MaxPerPlayer FROM Districts WHERE DistrictType='DISTRICT_CS_LONG_CANAL_SEGMENT'").fetchone()==(0,0,0,0)
        assert c.execute("SELECT Canal FROM Districts_XP2 WHERE DistrictType='DISTRICT_CS_LONG_CANAL_SEGMENT'").fetchone()==(1,)
        assert c.execute("SELECT * FROM Districts WHERE DistrictType='DISTRICT_CANAL'").fetchone() == native
        assert c.execute('SELECT * FROM Buildings ORDER BY BuildingType').fetchall() == buildings
        assert c.execute('SELECT * FROM Buildings_XP2 ORDER BY BuildingType').fetchall() == xp2
        assert set(c.execute('PRAGMA foreign_key_check')) <= before_fk
        base = c.execute("SELECT Cost,PrereqTech,PrereqCivic,CostProgressionModel,CostProgressionParam1 FROM Districts WHERE DistrictType='DISTRICT_CANAL'").fetchone()
        entry = c.execute("SELECT PrereqTech,PrereqCivic FROM Districts WHERE DistrictType='DISTRICT_CS_LONG_CANAL'").fetchone()
        assert entry == base[1:3], 'The public Long Canal must use the native unlock'
        extra_unlocks = c.execute("""
            SELECT DistrictType FROM Districts
            WHERE DistrictType GLOB 'DISTRICT_CS_*' AND DistrictType <> 'DISTRICT_CS_LONG_CANAL'
              AND (PrereqTech IS NOT NULL OR PrereqCivic IS NOT NULL)
        """).fetchall()
        assert not extra_unlocks, f'Internal canal types exposed as unlocks: {extra_unlocks}'
        assert c.execute("SELECT COUNT(*) FROM Districts WHERE DistrictType GLOB 'DISTRICT_CS_CANAL_*'").fetchone()[0] == 12
        for n in (2, 3):
            for d in range(6):
                row = c.execute('SELECT Cost,PrereqTech,PrereqCivic,CostProgressionModel,CostProgressionParam1 FROM Districts WHERE DistrictType=?', (f'DISTRICT_CS_CANAL_{n}_D{d}',)).fetchone()
                assert row == (base[0]*n, None, None, *base[3:])
        assert c.execute("SELECT InternalOnly,RequiresPopulation,Maintenance FROM Districts WHERE DistrictType='DISTRICT_CS_WORKSITE_SEGMENT'").fetchone()==(1,0,0)
        assert c.execute("SELECT Canal FROM Districts_XP2 WHERE DistrictType='DISTRICT_CS_WORKSITE_SEGMENT'").fetchone()==(0,)
        assert c.execute("SELECT COUNT(*) FROM Districts WHERE (DistrictType GLOB 'DISTRICT_CS_CANAL_*' OR DistrictType='DISTRICT_CS_LONG_CANAL') AND MaxPerPlayer=0 AND InternalOnly=0").fetchone()==(13,)
        report['data'] = {'construction_types': 12, 'human_entry_types':1, 'native_new_start_gate_types':13, 'internal_model_types':2, 'independent_completed_type':True, 'base_cost': base[0], 'native_canal_and_wonders_unchanged': True, 'new_foreign_key_errors': 0}
        c.executescript((SOURCE/'Repair.sql').read_text(encoding='utf8'))
        assert c.execute("SELECT COUNT(*) FROM Projects WHERE ProjectType GLOB 'PROJECT_CS_REPAIR_*'").fetchone()[0]==108
        assert c.execute("SELECT COUNT(*) FROM Buildings WHERE BuildingType GLOB 'BUILDING_CS_REPAIR_*'").fetchone()[0]==108
        for n in (1,2,3):
            assert c.execute('SELECT DISTINCT Cost FROM Projects WHERE ProjectType GLOB ?', (f'PROJECT_CS_REPAIR_{n}_S*',)).fetchall()==[((base[0]*n*40+99)//100,)]
        assert c.execute("SELECT * FROM Buildings WHERE BuildingType NOT GLOB 'BUILDING_CS_REPAIR_*' ORDER BY BuildingType").fetchall()==buildings
        assert set(c.execute('PRAGMA foreign_key_check'))<=before_fk
        report['data']['repair_projects']=108
        c.close()
else:
    report['skipped'].append('Gathering Storm database validation: pass --database to enable')
with tempfile.TemporaryDirectory(prefix='canalspan-syntax-') as temp:
    syntax = Path(temp)/'syntax.lua'
    syntax.write_text('\n'.join(f'assert(loadfile("{f.as_posix()}"))' for f in SOURCE.glob('*.lua'))+'\nprint("CS_SYNTAX_PASS")', encoding='utf8')
    out = subprocess.run([node, str(args.lua), str(syntax)], capture_output=True, text=True, encoding='utf8')
    assert out.returncode == 0 and 'CS_SYNTAX_PASS' in out.stdout and not out.stderr, out.stdout+out.stderr
    report['lua'].append('CS_SYNTAX_PASS')
icons = sqlite3.connect(':memory:')
icons.executescript('CREATE TABLE IconDefinitions(Name TEXT PRIMARY KEY,"Index" INTEGER,Atlas TEXT);INSERT INTO IconDefinitions VALUES(\'ICON_DISTRICT_CANAL\',7,\'BASE\');')
icons.executescript((SOURCE/'Icons.sql').read_text(encoding='utf8'))
assert icons.execute('SELECT COUNT(*) FROM IconDefinitions').fetchone()[0] == 16
icons.executescript((SOURCE/'RepairIcons.sql').read_text(encoding='utf8'))
assert icons.execute('SELECT COUNT(*) FROM IconDefinitions').fetchone()[0]==124
for f in SOURCE.rglob('*'):
    if f.suffix in ('.xml', '.artdef', '.modinfo', '.dep'):
        ET.parse(f)
art = ET.parse(SOURCE/'ArtDefs/Districts.artdef')
district_art = next(e for e in art.findall('./m_RootCollections/Element')
                    if e.find('m_CollectionName').get('text') == 'District')
names = [e.find('m_Name').get('text') for e in district_art.findall('Element')]
assert names.count('DISTRICT_CS_LONG_CANAL_SEGMENT') == 1
assert 'DISTRICT_CANAL' not in names, 'Do not replace the original Canal art definition'
manifest = ET.parse(SOURCE/'CanalSpan.modinfo')
assert not manifest.findall('./InGameActions/ReplaceUIScript'), 'CanalSpan must decorate the active UI, not replace it'
imports = {e.text for e in manifest.findall('./InGameActions/ImportFiles/File')}
assert {'ToolTipLoader_CanalSpanUI.lua', 'CanalSpan_ProductionList.lua'} <= imports
for element in manifest.findall('./Files/File'):
    f = SOURCE / element.text
    assert f.is_file(), element.text
    report['files'][element.text] = hashlib.sha256(f.read_bytes()).hexdigest()
report['manifest_version'] = manifest.getroot().get('version')
report['scope'] = 'Offline logic/database validation; not rendering, pathfinding or multiplayer proof.'
if args.report:
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2)+'\n', encoding='utf8')
print(json.dumps({k:v for k,v in report.items() if k != 'files'}, ensure_ascii=False, indent=2))
