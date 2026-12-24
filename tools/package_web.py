"""Package the built Flutter release for LAN or the password-protected pilot."""

import argparse
import json
import re
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

from preview import ROOT, WEB


LAUNCH = r'''@echo off
chcp 65001 >nul
py -3 -X utf8 "%~dp0tools\preview.py" --flutter
if errorlevel 1 pause
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pilot', action='store_true', help='Собрать пакет для закрытого HTTPS-теста')
    parser.add_argument('--focus', action='store_true', help='Добавить независимую пробу /focus/ в пилот')
    args = parser.parse_args()
    pilot = args.pilot
    if args.focus and not pilot:
        parser.error('--focus requires --pilot')
    version = json.loads((WEB / 'version.json').read_text(encoding='utf-8'))
    build = f'{version["version"]}+{version["build_number"]}'
    manifest = (ROOT / 'app' / 'pubspec.yaml').read_text(encoding='utf-8').splitlines()
    if f'version: {build}' not in manifest:
        raise SystemExit('Версия сборки устарела. Сначала собери Flutter Web.')
    files = ['index.html', 'version.json', 'manifest.json', 'favicon.png', 'flutter.js',
             'flutter_bootstrap.js', 'main.dart.js', 'flutter_service_worker.js']
    required = [
        'assets/FontManifest.json', 'assets/AssetManifest.bin.json', 'assets/NOTICES',
        'assets/assets/grain.png', 'assets/assets/stamps.webp', 'assets/assets/post.webp',
        'assets/assets/debates.json',
        'assets/assets/sounds/press.wav', 'assets/assets/sounds/leaf.wav',
        'assets/assets/sounds/CC0.txt',
        'assets/assets/fonts/IBMPlexMono-OFL.txt', 'assets/assets/fonts/Onest-OFL.txt',
        'assets/assets/fonts/Oswald-OFL.txt',
        'canvaskit/canvaskit.js', 'canvaskit/canvaskit.wasm',
        'canvaskit/chromium/canvaskit.js', 'canvaskit/chromium/canvaskit.wasm',
    ]

    def require(folder, name):
        path = folder / name
        if not path.is_file() or path.is_symlink() or not path.stat().st_size:
            raise SystemExit(f'Нет {name} или файл пуст. Собери Flutter Web с --no-web-resources-cdn.')

    roots = [(WEB, 'web' if pilot else 'app/build/web')]
    if args.focus:
        roots.append((WEB.parent / 'focus', 'web/focus'))
    for root, _ in roots:
        for name in files + required:
            require(root, name)
        fonts = json.loads((root / 'assets/FontManifest.json').read_text(encoding='utf-8'))
        for family in fonts:
            for font in family['fonts']:
                require(root, f'assets/{font["asset"]}')
        icons = json.loads((root / 'manifest.json').read_text(encoding='utf-8'))['icons']
        for icon in icons:
            require(root, icon['src'])
        base = '/focus/' if root != WEB else '/'
        if f'<base href="{base}">' not in (root / 'index.html').read_text(encoding='utf-8'):
            raise SystemExit(f'Проверь --base-href {base} для {root}')

    kind = 'Pilot-Focus' if args.focus else 'Pilot' if pilot else 'Web'
    target = ROOT / 'build' / f'Axon-{build}-{kind}.zip'
    target.parent.mkdir(exist_ok=True)
    with ZipFile(target, 'w', compression=ZIP_DEFLATED) as bundle:
        if pilot:
            for name in ('access.mjs', 'wrangler.jsonc', 'check.mjs', 'visits.mjs',
                         'entries.mjs', 'opponent.mjs', 'stats.mjs', 'report.js', 'panels.js', 'pages.css',
                         'owner.html', 'join.html'):
                bundle.write(ROOT / 'tools' / 'pilot' / name, name)
            bundle.write(ROOT / 'tools' / 'pilot' / 'meter.js', 'web/meter.js')
        else:
            bundle.writestr('Axon.cmd', LAUNCH.replace('\n', '\r\n'))
            bundle.write(ROOT / 'tools' / 'preview.py', 'tools/preview.py')
        for root, prefix in roots:
            for folder in ['assets', 'icons', 'canvaskit']:
                for path in sorted((root / folder).rglob('*')):
                    relative = path.relative_to(root)
                    if any(part.startswith('.') for part in relative.parts):
                        continue
                    if path.is_file() and not path.is_symlink() and path.suffix not in {'.symbols', '.map'}:
                        bundle.write(path, f'{prefix}/{relative.as_posix()}')
            for name in files:
                destination = f'{prefix}/{name}'
                if pilot and name == 'index.html':
                    # WebKit can request installation metadata without Basic Auth.
                    html = (root / name).read_bytes()
                    bundle.writestr(destination, re.sub(rb'<link rel="manifest"[^>]*>', b'', html))
                else:
                    bundle.write(root / name, destination)
    print(target)


if __name__ == '__main__':
    main()
