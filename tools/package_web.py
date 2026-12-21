"""Package the built Flutter release for LAN or the password-protected pilot."""

import argparse
import json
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
    pilot = parser.parse_args().pilot
    version = json.loads((WEB / 'version.json').read_text(encoding='utf-8'))
    build = f'{version["version"]}+{version["build_number"]}'
    manifest = (ROOT / 'app' / 'pubspec.yaml').read_text(encoding='utf-8').splitlines()
    if f'version: {build}' not in manifest:
        raise SystemExit('Версия сборки устарела. Сначала собери Flutter Web.')
    files = ['index.html', 'version.json', 'manifest.json', 'favicon.png', 'flutter.js',
             'flutter_bootstrap.js', 'main.dart.js', 'flutter_service_worker.js']
    required = ['canvaskit/canvaskit.wasm', 'assets/FontManifest.json', 'assets/NOTICES']
    for name in files + required:
        if not (WEB / name).is_file():
            raise SystemExit(f'Нет {name}. Собери Flutter Web с --no-web-resources-cdn.')
    kind = 'Pilot' if pilot else 'Web'
    target = ROOT / 'build' / f'Axon-{build}-{kind}.zip'
    target.parent.mkdir(exist_ok=True)
    with ZipFile(target, 'w', compression=ZIP_DEFLATED) as bundle:
        if pilot:
            folder_name = 'web'
            for name in ('access.mjs', 'wrangler.jsonc'):
                bundle.write(ROOT / 'tools' / 'pilot' / name, name)
        else:
            folder_name = 'app/build/web'
            bundle.writestr('Axon.cmd', LAUNCH.replace('\n', '\r\n'))
            bundle.write(ROOT / 'tools' / 'preview.py', 'tools/preview.py')
        for folder in ['assets', 'icons', 'canvaskit']:
            for path in sorted((WEB / folder).rglob('*')):
                if path.is_file() and not path.is_symlink() and path.suffix not in {'.symbols', '.map'}:
                    files.append(path.relative_to(WEB).as_posix())
        for name in files:
            bundle.write(WEB / name, f'{folder_name}/{name}')
    print(target)


if __name__ == '__main__':
    main()
