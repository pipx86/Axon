import secrets
import subprocess
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


PAGE = Path(__file__).resolve().parents[1] / 'prototype' / 'index.html'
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


if __name__ == '__main__':
    address = private_address()
    if not address:
        sys.exit('Не найдена частная сеть. Подключи ПК к домашней сети и проверь профиль сети в Windows.')
    with ThreadingHTTPServer((address, 0), Preview) as server:
        print('Подключи iPhone к той же сети и открой в Safari:')
        print(f'http://{address}:{server.server_port}{ROUTE}', flush=True)
        print('Для остановки нажми Ctrl+C или закрой это окно.', flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
