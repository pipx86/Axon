"""Package the built Flutter release for a private Windows LAN test."""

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
    target = ROOT / 'build' / f'Axon-{build}-Web.zip'
    target.parent.mkdir(exist_ok=True)
    with ZipFile(target, 'w', compression=ZIP_DEFLATED) as bundle:
        bundle.writestr('Axon.cmd', LAUNCH.replace('\n', '\r\n'))
        bundle.write(ROOT / 'tools' / 'preview.py', 'tools/preview.py')
        for folder in ['assets', 'icons', 'canvaskit']:
            for path in sorted((WEB / folder).rglob('*')):
                if path.is_file() and not path.is_symlink() and path.suffix not in {'.symbols', '.map'}:
                    files.append(path.relative_to(WEB).as_posix())
        for name in files:
            bundle.write(WEB / name, f'app/build/web/{name}')
    print(target)


if __name__ == '__main__':
    main()
