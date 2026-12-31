#!/usr/bin/env python3
"""Proxy local (SOMENTE para previews web do Painel Hail Games no sandbox).

O navegador não consegue chamar api.supabase.com direto (CORS); este proxy
repassa as requisições para a Management API REAL do Supabase com os headers
de autorização intactos e devolve a resposta com headers CORS. Nada é
simulado — os dados são os reais do projeto do dono.

Uso: python3 cors_proxy.py 127.0.0.1 8091
"""
import http.server
import urllib.request
import urllib.error
import sys

UPSTREAM = 'https://api.supabase.com'

HOP_HEADERS = {
    'connection', 'keep-alive', 'proxy-authenticate', 'proxy-authorization',
    'te', 'trailers', 'transfer-encoding', 'upgrade', 'host',
    'content-length', 'origin', 'referer', 'user-agent', 'accept-encoding',
}


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def _cors(self):
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Headers', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS')

    def do_OPTIONS(self):
        self.send_response(204)
        self._cors()
        self.send_header('Content-Length', '0')
        self.end_headers()

    def _relay(self, method):
        length = int(self.headers.get('Content-Length') or 0)
        body = self.rfile.read(length) if length else None
        url = UPSTREAM + self.path
        req = urllib.request.Request(url, data=body, method=method)
        for k, v in self.headers.items():
            if k.lower() in HOP_HEADERS:
                continue
            req.add_header(k, v)
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                payload = resp.read()
                self.send_response(resp.status)
                for k, v in resp.headers.items():
                    if k.lower() in HOP_HEADERS or k.lower().startswith('access-control'):
                        continue
                    self.send_header(k, v)
                self._cors()
                self.send_header('Content-Length', str(len(payload)))
                self.end_headers()
                if method != 'HEAD':
                    self.wfile.write(payload)
        except urllib.error.HTTPError as e:
            payload = e.read()
            self.send_response(e.code)
            for k, v in e.headers.items():
                if k.lower() in HOP_HEADERS or k.lower().startswith('access-control'):
                    continue
                self.send_header(k, v)
            self._cors()
            self.send_header('Content-Length', str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
        except Exception as e:  # noqa: BLE001
            msg = str(e).encode()
            self.send_response(502)
            self._cors()
            self.send_header('Content-Length', str(len(msg)))
            self.end_headers()
            self.wfile.write(msg)

    def do_GET(self):
        self._relay('GET')

    def do_POST(self):
        self._relay('POST')

    def do_PUT(self):
        self._relay('PUT')

    def do_DELETE(self):
        self._relay('DELETE')

    def log_message(self, fmt, *args):  # silencia ruído
        sys.stderr.write('%s %s\n' % (self.command, self.path))


if __name__ == '__main__':
    host, port = sys.argv[1] if len(sys.argv) > 1 else '127.0.0.1', int(sys.argv[2] if len(sys.argv) > 2 else 8091)
    http.server.ThreadingHTTPServer((host, port), Handler).serve_forever()
