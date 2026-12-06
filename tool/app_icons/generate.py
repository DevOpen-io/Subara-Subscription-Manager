#!/usr/bin/env python3
"""Generates every platform asset for the selectable app icons.

HOW TO ADD AN ICON VARIANT
  1. Drop a 1024x1024 opaque PNG (no alpha) at tool/app_icons/src/<id>.png.
     <id> = lowercase letters/digits, e.g. "disco". Hand-made art for the
     "fun" section lives in docs/mascot/; copy it into src/ under its id.
  2. Add {"id": "<id>", "section": "colours|textures|inspired|fun"} to
     tool/app_icons/icons.json (order = order in the picker).
  3. Add `appIcon.names.<id>` to assets/translations/en.json and tr.json.
  4. Run:  python3 tool/app_icons/generate.py   (needs Pillow + numpy)
     It rewrites, idempotently:
       - assets/app_icons/<id>.png                       picker preview
       - android .../drawable-nodpi/ic_alt_<id>.png      adaptive background
       - android .../mipmap-anydpi-v26/ic_alt_<id>.xml   adaptive icon
       - android .../mipmap-xxhdpi/ic_alt_<id>.png       pre-Android-8 icon
       - the block between the "app-icon-aliases" markers in
         AndroidManifest.xml (one <activity-alias> per icon)
       - ios/Runner/Assets.xcassets/AppIcon_<id>.appiconset
       - ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES in project.pbxproj
       - lib/models/app_icon_variants.dart               Dart registry
  5. `flutter test` and a device build. Do not edit generated outputs by hand.

The default icon (id "default") is the app's main launcher icon
(assets/App_Logo.png, flutter_launcher_icons); only its preview and the
default alias are generated here.
"""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'tool/app_icons/src'
RES = ROOT / 'android/app/src/main/res'
MANIFEST = ROOT / 'android/app/src/main/AndroidManifest.xml'
XCASSETS = ROOT / 'ios/Runner/Assets.xcassets'
PBXPROJ = ROOT / 'ios/Runner.xcodeproj/project.pbxproj'
SECTIONS = ['colours', 'textures', 'inspired', 'fun']


def source(entry):
    return ROOT / entry['source'] if 'source' in entry else SRC / f"{entry['id']}.png"


def android_background(img):
    """432px adaptive layer: art fills the visible 72dp, edges extended."""
    inner = img.convert('RGB').resize((288, 288), Image.LANCZOS)
    pad = (432 - 288) // 2
    arr = np.pad(np.array(inner), ((pad, pad), (pad, pad), (0, 0)), mode='edge')
    return Image.fromarray(arr)


def alias_xml(entry):
    i, default = entry['id'], entry['id'] == 'default'
    icon = '@mipmap/ic_launcher' if default else f'@mipmap/ic_alt_{i}'
    return f'''        <activity-alias
            android:name=".AppIcon_{i}"
            android:targetActivity=".MainActivity"
            android:enabled="{'true' if default else 'false'}"
            android:exported="true"
            android:icon="{icon}"
            android:label="Subara">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity-alias>
'''


def main():
    icons = json.loads((ROOT / 'tool/app_icons/icons.json').read_text())['icons']
    ids = [e['id'] for e in icons]
    assert ids[0] == 'default' and len(set(ids)) == len(ids)
    (ROOT / 'assets/app_icons').mkdir(exist_ok=True)
    for e in icons:
        i = e['id']
        assert re.fullmatch(r'[a-z][a-z0-9]*', i), i
        assert e['section'] in SECTIONS, e
        img = Image.open(source(e)).convert('RGB')
        assert img.size == (1024, 1024), (i, img.size)
        img.resize((192, 192), Image.LANCZOS).save(ROOT / f'assets/app_icons/{i}.png', optimize=True)
        if i == 'default':
            continue
        (RES / 'drawable-nodpi').mkdir(exist_ok=True)
        android_background(img).save(RES / f'drawable-nodpi/ic_alt_{i}.png', optimize=True)
        img.resize((144, 144), Image.LANCZOS).save(RES / f'mipmap-xxhdpi/ic_alt_{i}.png', optimize=True)
        (RES / f'mipmap-anydpi-v26/ic_alt_{i}.xml').write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            f'  <background android:drawable="@drawable/ic_alt_{i}"/>\n'
            '  <foreground android:drawable="@android:color/transparent"/>\n'
            '</adaptive-icon>\n')
        d = XCASSETS / f'AppIcon_{i}.appiconset'
        d.mkdir(exist_ok=True)
        img.save(d / 'icon.png', optimize=True)
        (d / 'Contents.json').write_text(json.dumps({
            'images': [{'filename': 'icon.png', 'idiom': 'universal',
                        'platform': 'ios', 'size': '1024x1024'}],
            'info': {'author': 'xcode', 'version': 1}}, indent=2) + '\n')

    # Stale alternates (removed from icons.json) are deleted.
    for f in RES.glob('*/ic_alt_*'):
        if f.stem[len('ic_alt_'):] not in ids:
            f.unlink()
    for d in XCASSETS.glob('AppIcon_*.appiconset'):
        if d.name[len('AppIcon_'):-len('.appiconset')] not in ids:
            for f in d.iterdir():
                f.unlink()
            d.rmdir()

    m = MANIFEST.read_text()
    block = ''.join(alias_xml(e) for e in icons)
    m = re.sub(
        r'(<!-- app-icon-aliases:start[^\n]*-->\n).*?(\s*<!-- app-icon-aliases:end -->)',
        lambda g: g.group(1) + block.rstrip('\n') + g.group(2), m, flags=re.S)
    MANIFEST.write_text(m)

    names = ' '.join(f'AppIcon_{i}' for i in ids if i != 'default')
    p = PBXPROJ.read_text()
    p = re.sub(r'\t+ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = [^\n]*\n', '', p)
    p = re.sub(r'(\t+)(ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n)',
               lambda g: f'{g.group(1)}{g.group(2)}{g.group(1)}ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = "{names}";\n', p)
    PBXPROJ.write_text(p)

    rows = ''.join(f"  AppIconVariant('{e['id']}', AppIconSection.{e['section']}),\n" for e in icons)
    (ROOT / 'lib/models/app_icon_variants.dart').write_text(
        '// GENERATED by tool/app_icons/generate.py from tool/app_icons/icons.json.\n'
        '// Do not edit by hand.\n'
        "import 'app_icon.dart';\n\n"
        f'const appIconVariants = <AppIconVariant>[\n{rows}];\n')
    print(f'{len(icons)} icons')


if __name__ == '__main__':
    main()
