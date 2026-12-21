import argparse
import gzip
import mimetypes
import secrets
import shutil
import subprocess
import sys
from functools import lru_cache
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote


ROOT = Path(__file__).resolve().parents[1]
PAGE = ROOT / 'prototype' / 'index.html'
WEB = ROOT / 'app' / 'build' / 'web'
ROUTE = '/' + secrets.token_hex(4)


def private_address():
    # Ignore VPNs and public networks. Prefer Wi-Fi over wired Ethernet.
    script = r'''
    $ErrorActionPreference = 'Stop'
    $private = (Get-NetConnectionProfile | Where-Object NetworkCategory -eq Private).InterfaceIndex
    Get-NetAdapter -Physical | Where-Object { $_.ifIndex -in $private } |
        Sort-Object { $_.PhysicalMediaType -ne 'Native 802.11' } |
        ForEach-Object { Get-NetIPAddress -InterfaceIndex $_.ifIndex -AddressFamily IPv4 -AddressState Preferred } |
        Where-Object { -not $_.SkipAsSource -and $_.IPAddress -notlike '169.254.*' } |
        Select-Object -First 1 -ExpandProperty IPAddress
    '''
    return subprocess.check_output(['powershell.exe', '-NoProfile', '-Command', script], text=True).strip()


class Preview(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != ROUTE:
            self.send_error(404)
            return
        content = PAGE.read_bytes()
        self.send_response(200)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.send_header('Content-Length', str(len(content)))
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        self.wfile.write(content)


def _accepts_gzip(header):
    for entry in header.lower().split(','):
        coding, _, parameter = entry.partition(';')
        if coding.strip() == 'gzip':
            if not parameter:
                return True
            try:
                return float(parameter.strip().removeprefix('q=')) > 0
            except ValueError:
                return False
    return False


@lru_cache(maxsize=12)
def _compressed(file, revision):
    # Reuse the compressed bytes across phones, never across rebuilds.
    return gzip.compress(file.read_bytes(), compresslevel=5, mtime=0)


class FlutterPreview(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    compressible = {'.js', '.wasm', '.json', '.ttf', '.otf', '.html'}

    # Windows registry MIME associations can differ from browser expectations.
    types = {
        '.js': 'text/javascript',
        '.mjs': 'text/javascript',
        '.wasm': 'application/wasm',
        '.json': 'application/json',
        '.ttf': 'font/ttf',
        '.otf': 'font/otf',
        '.woff2': 'font/woff2',
        '.webp': 'image/webp',
    }

    def do_GET(self):
        path = unquote(self.path.partition('?')[0])
        if path == '/':
            path = '/index.html'
        parts = path[1:].split('/')
        if (not path.startswith('/') or any(c in path for c in '\\:\0')
                or any(not part or part.startswith('.') for part in parts)):
            self.send_error(404)
            return
        try:
            file = WEB.joinpath(*parts).resolve(strict=True)
            if WEB not in file.parents or not file.is_file():
                self.send_error(404)
                return
            stat = file.stat()
            suffix = file.suffix.lower()
            compress = suffix in self.compressible and stat.st_size >= 1024
            zipped = compress and _accepts_gzip(self.headers.get('Accept-Encoding', ''))
            tag = f'W/"{stat.st_mtime_ns:x}-{stat.st_size:x}"'
            tags = self.headers.get('If-None-Match', '').split(',')
            unchanged = any(t.strip() in (tag, '*') for t in tags)
            data = None
            if not unchanged and zipped:
                data = _compressed(file, tag)
        except (OSError, RuntimeError):
            self.send_error(404)
            return

        self.send_response(304 if unchanged else 200)
        # Revalidate even the engine: a new build can replace any file in place.
        self.send_header('Cache-Control', 'private, no-cache')
        self.send_header('ETag', tag)
        if compress:
            self.send_header('Vary', 'Accept-Encoding')
        if unchanged:
            self.end_headers()
            return
        mime = self.types.get(suffix) or mimetypes.guess_type(str(file))[0]
        self.send_header('Content-Type', mime or 'application/octet-stream')
        if data is not None:
            self.send_header('Content-Encoding', 'gzip')
        self.send_header('Content-Length', str(len(data) if data is not None else stat.st_size))
        self.end_headers()
        if self.command == 'GET':
            if data is not None:
                self.wfile.write(data)
            else:
                with file.open('rb') as stream:
                    shutil.copyfileobj(stream, self.wfile)

    do_HEAD = do_GET


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--flutter', action='store_true', help='Показать готовую сборку app/build/web')
    flutter = parser.parse_args().flutter
    if flutter and not (WEB / 'index.html').is_file():
        sys.exit('Нет сборки app/build/web. Запусти FlutterPreview.cmd.')

    address = private_address()
    if not address:
        sys.exit('Не найдена частная сеть. Подключи ПК к домашней сети и проверь профиль сети в Windows.')
    port, handler, route = (8080, FlutterPreview, '/') if flutter else (0, Preview, ROUTE)
    with ThreadingHTTPServer((address, port), handler, bind_and_activate=False) as server:
        # Windows allows a second listener on an occupied port with SO_REUSEADDR.
        server.allow_reuse_address = False
        try:
            server.server_bind()
            server.server_activate()
        except OSError as error:
            if flutter:
                sys.exit(f'Не удалось открыть порт {port}. Если Axon уже запущен, закрой предыдущее окно. {error}')
            sys.exit(f'Не удалось запустить сервер: {error}')
        print('Подключи iPhone к той же сети и открой в Safari:')
        print(f'http://{address}:{server.server_port}{route}', flush=True)
        print('Для остановки нажми Ctrl+C или закрой это окно.', flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
