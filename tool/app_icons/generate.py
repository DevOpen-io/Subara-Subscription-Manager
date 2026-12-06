#!/usr/bin/env python3
"""Generates every platform asset for the selectable app icons.

!! NEVER REMOVE OR RENAME AN ID THAT HAS SHIPPED !!
An icon id is the Android activity-alias name and the iOS alternate icon name
stored on users' devices. Removing/renaming one leaves a device pointing at a
component that no longer exists (Android self-heals to the default icon on the
next start; iOS falls back to the primary icon), and may drop the user's
home-screen shortcut. Retire an icon by hiding it from the picker, not by
deleting its id. (Pre-release ids can change freely.)

SINGLE SOURCES OF TRUTH
  - tool/app_icons/App_Logo_1024.png       the default icon master (opaque)
  - tool/app_icons/App_Logo_foreground.png Android adaptive foreground cutout
  - ios/Runner/Assets.xcassets/AppIcon_<id>.appiconset/icon.png
                                           the stored 1024 art of every other
                                           icon (the only committed copy)
  - tool/app_icons/icons.json              registry (id, section, order)

HOW TO ADD AN ICON VARIANT
  1. Put a 1024x1024 opaque PNG (no alpha) at tool/app_icons/src/<id>.png.
     <id> = lowercase letters/digits, e.g. "disco". It is moved into the iOS
     appiconset by the generator, so src/ stays empty. Hand-made art for the
     "fun" section is delivered in docs/mascot/ (create the folder if needed);
     copy it to src/<id>.png.
  2. Add {"id": "<id>", "section": "colors|textures|bold|fun"} to
     tool/app_icons/icons.json (order = order in the picker).
  3. Add `app_icon.names.<id>` to assets/translations/en.json and tr.json.
  4. Run:  python3 tool/app_icons/generate.py   (needs Pillow + numpy)
     It rewrites, idempotently:
       - assets/App_Logo.png (256px in-app logo) and the default iOS icon sizes
       - assets/app_icons/<id>.png                       picker preview
       - android .../drawable-nodpi/ic_alt_<id>.png      adaptive background
       - android .../mipmap-anydpi-v26/ic_alt_<id>.xml   adaptive icon
       - android .../mipmap-xxhdpi/ic_alt_<id>.png       pre-Android-8 icon
       - android .../drawable-nodpi/ic_launcher_monochrome.png (themed icon,
         derived from the foreground) and mipmap-anydpi-v26/ic_launcher.xml
       - the block between the "app-icon-aliases" markers in
         AndroidManifest.xml (one <activity-alias> per icon; the default alias
         keeps the historical name .MainActivity)
       - ios/Runner/Assets.xcassets/AppIcon_<id>.appiconset
       - ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES in project.pbxproj
       - lib/models/app_icon_variants.dart               Dart registry
  5. `flutter test` and a device build. Do not edit generated outputs by hand.

Do not run flutter_launcher_icons after this without re-running the script: it
rewrites ic_launcher.xml with an inset foreground and no monochrome layer.
"""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
TOOL = ROOT / 'tool/app_icons'
SRC = TOOL / 'src'
MASTER = TOOL / 'App_Logo_1024.png'
FOREGROUND = TOOL / 'App_Logo_foreground.png'
RES = ROOT / 'android/app/src/main/res'
MANIFEST = ROOT / 'android/app/src/main/AndroidManifest.xml'
XCASSETS = ROOT / 'ios/Runner/Assets.xcassets'
DEFAULT_SET = XCASSETS / 'AppIcon.appiconset'
PBXPROJ = ROOT / 'ios/Runner.xcodeproj/project.pbxproj'
SECTIONS = ['colors', 'textures', 'bold', 'fun']

# Cat colours used to build the one-colour themed (monochrome) icon.
EYE, CORAL, CREAM = (64, 34, 62), (251, 125, 95), (251, 238, 223)


def appiconset(i):
    return XCASSETS / f'AppIcon_{i}.appiconset'


def load_source(entry):
    """1024 art for [entry]; an inbox file in src/ is moved to its home."""
    i = entry['id']
    if i == 'default':
        return Image.open(MASTER).convert('RGB')
    inbox = SRC / f'{i}.png'
    home = appiconset(i) / 'icon.png'
    if inbox.exists():
        img = Image.open(inbox).convert('RGB')
        assert img.size == (1024, 1024), (i, img.size)
        home.parent.mkdir(exist_ok=True)
        img.save(home, optimize=True)
        inbox.unlink()
        return img
    return Image.open(home).convert('RGB')


def android_background(img):
    """432px adaptive layer: art fills the visible 72dp, edges extended."""
    inner = img.resize((288, 288), Image.LANCZOS)
    pad = (432 - 288) // 2
    arr = np.pad(np.array(inner), ((pad, pad), (pad, pad), (0, 0)), mode='edge')
    return Image.fromarray(arr)


def monochrome():
    """Single-colour cat for Android 13+ themed icons (alpha = shape).

    Coral body opaque, cream (belly/inner ears) translucent, eyes/mouth cut out.
    """
    fg = Image.open(FOREGROUND).convert('RGBA')
    a = np.array(fg).astype(float)
    rgb, alpha = a[..., :3], a[..., 3] / 255.0
    cols = np.array([EYE, CORAL, CREAM], float)
    near = np.argmin(((rgb[:, :, None, :] - cols) ** 2).sum(3), axis=2)
    level = np.array([0.0, 1.0, 0.45])[near]
    out = np.zeros(alpha.shape + (4,), np.uint8)
    out[..., :3] = 255
    out[..., 3] = np.clip(level * alpha * 255, 0, 255).astype(np.uint8)
    img = Image.fromarray(out).filter(ImageFilter.GaussianBlur(1.2))
    # Blur only softens alpha; keep colour channels white.
    arr = np.array(img)
    arr[..., :3] = 255
    return Image.fromarray(arr).resize((432, 432), Image.LANCZOS)


def alias_xml(entry):
    i, default = entry['id'], entry['id'] == 'default'
    name = '.MainActivity' if default else f'.AppIcon_{i}'
    icon = '@mipmap/ic_launcher' if default else f'@mipmap/ic_alt_{i}'
    return f'''        <activity-alias
            android:name="{name}"
            android:targetActivity=".MainActivityImpl"
            android:enabled="{'true' if default else 'false'}"
            android:exported="true"
            android:icon="{icon}">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity-alias>
'''


def main():
    icons = json.loads((TOOL / 'icons.json').read_text())['icons']
    ids = [e['id'] for e in icons]
    assert ids[0] == 'default' and len(set(ids)) == len(ids)
    (ROOT / 'assets/app_icons').mkdir(exist_ok=True)
    (RES / 'drawable-nodpi').mkdir(exist_ok=True)

    master = Image.open(MASTER).convert('RGB')
    assert master.size == (1024, 1024)
    master.resize((256, 256), Image.LANCZOS).save(ROOT / 'assets/App_Logo.png', optimize=True)
    for f in DEFAULT_SET.glob('*.png'):
        n = Image.open(f).size[0]
        master.resize((n, n), Image.LANCZOS).save(f)

    monochrome().save(RES / 'drawable-nodpi/ic_launcher_monochrome.png', optimize=True)
    (RES / 'mipmap-anydpi-v26/ic_launcher.xml').write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '  <background android:drawable="@color/ic_launcher_background"/>\n'
        '  <foreground android:drawable="@drawable/ic_launcher_foreground"/>\n'
        '  <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>\n'
        '</adaptive-icon>\n')

    for e in icons:
        i = e['id']
        assert re.fullmatch(r'[a-z][a-z0-9]*', i), i
        assert e['section'] in SECTIONS, e
        img = load_source(e)
        assert img.size == (1024, 1024), (i, img.size)
        img.resize((192, 192), Image.LANCZOS).save(ROOT / f'assets/app_icons/{i}.png', optimize=True)
        if i == 'default':
            continue
        android_background(img).save(RES / f'drawable-nodpi/ic_alt_{i}.png', optimize=True)
        img.resize((144, 144), Image.LANCZOS).save(RES / f'mipmap-xxhdpi/ic_alt_{i}.png', optimize=True)
        (RES / f'mipmap-anydpi-v26/ic_alt_{i}.xml').write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            f'  <background android:drawable="@drawable/ic_alt_{i}"/>\n'
            '  <foreground android:drawable="@android:color/transparent"/>\n'
            '  <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>\n'
            '</adaptive-icon>\n')
        d = appiconset(i)
        d.mkdir(exist_ok=True)
        (d / 'Contents.json').write_text(json.dumps({
            'images': [{'filename': 'icon.png', 'idiom': 'universal',
                        'platform': 'ios', 'size': '1024x1024'}],
            'info': {'author': 'xcode', 'version': 1}}, indent=2) + '\n')

    # Stale outputs of ids removed from icons.json (pre-release only, see top).
    for f in RES.glob('*/ic_alt_*'):
        if f.stem[len('ic_alt_'):] not in ids:
            f.unlink()
    for f in (ROOT / 'assets/app_icons').glob('*.png'):
        if f.stem not in ids:
            f.unlink()
    for d in XCASSETS.glob('AppIcon_*.appiconset'):
        if d.name[len('AppIcon_'):-len('.appiconset')] not in ids:
            for f in d.iterdir():
                f.unlink()
            d.rmdir()

    m = MANIFEST.read_text()
    block = ''.join(alias_xml(e) for e in icons)
    m = re.sub(
        r'(<!-- app-icon-aliases:start[^\n]*-->\n).*?([ \t]*<!-- app-icon-aliases:end -->)',
        lambda g: g.group(1) + block + g.group(2), m, flags=re.S)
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
