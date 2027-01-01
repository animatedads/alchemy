"""The ooRexx known_api.cls through the real curl, to a server on this machine: python3 curl_check.py FOLDER
FOLDER holds a derived known_api.cls.  No call leaves the machine.  Claude (Opus 5.6), 1 Jan 2027."""
import http.server
import json
import os
import subprocess
import sys
import tempfile
import threading

seen = []


class Supplier(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers['Content-Length']))
        running = subprocess.run(['ps', '-eo', 'args'], capture_output=True, text=True).stdout
        seen.append((self.path, self.headers['X-Key'], body, 'top-secret' in running or 'zebra' in running))
        if self.path == '/moved':
            self.send_response(302)
            self.send_header('Location', '/stolen')
            self.end_headers()
            return
        self.send_response(401 if self.path == '/no' else 200)
        self.end_headers()
        self.wfile.write(b'x' * 3000000 if self.path == '/big' else json.dumps({'text': json.loads(body)['q']}, indent=1).encode())

    def log_message(self, *args):
        pass


server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Supplier)
threading.Thread(target=server.serve_forever, daemon=True).start()
script = os.path.join(tempfile.mkdtemp(), 'ask.rex')
with open(script, 'w', encoding='utf-8') as out:
    out.write("""parse arg base
curl = .Curl~new
given = .directory~new
given["q"] = 'zebra "x" \\ $(id) `id` %%PATH%% @file' || "0a"x || "\u00e9"
key = .array~of('X-Key: top-secret "k" \\')
say jsonRead(curl~post(base"/ok", key, jsonText(given)))["text"] == given["q"]
do path over .array~of("/moved", "/no", "/big")
  say why(curl, base || path, key, jsonText(given))
end
say why(curl, "http://127.0.0.1:1/x", key, jsonText(given))
::routine why
  use arg curl, url, key, body
  signal on syntax
  curl~post(url, key, body)
  return "answered"
syntax:
  return condition("O")~message
::requires '%s'
""" % os.path.join(os.path.abspath(sys.argv[1]), 'known_api.cls'))
env = dict(os.environ, NO_PROXY='127.0.0.1', no_proxy='127.0.0.1')
said = subprocess.run(['rexx', script, 'http://127.0.0.1:%d' % server.server_port], capture_output=True, text=True, env=env).stdout.splitlines()
wanted = ['1', 'refused the question (302)', 'refused the question (401)', 'too long an answer', 'could not be reached']
good = (len(said) == len(wanted) and all(part in line for part, line in zip(wanted, said))
        and [one[0] for one in seen] == ['/ok', '/moved', '/no', '/big']
        and all(one[1] == 'top-secret "k" \\' and not one[3] for one in seen))
print('PASS curl: 5 answers, no key in the process list, no redirect followed' if good else 'FAIL curl: ' + repr(said) + repr([one[:2] + one[3:] for one in seen]))
sys.exit(0 if good else 1)
