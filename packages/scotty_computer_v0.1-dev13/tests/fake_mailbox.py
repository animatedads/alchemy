"""A fake Rasen Falcon MCP endpoint for the dev13 mail tests (127.0.0.1 only).

  python3 fake_mailbox.py PORTFILE LOGFILE [SENDER]
SENDER: the senderId the fake records for posts (default CODEX-PC; COORDINATOR simulates the wrong sign-in).
Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026.
"""
import http.server
import json
import sys

REQUESTS = [
    {'requestId': 'REQ-00000101', 'senderId': 'CLAUDE', 'recipientId': 'CODEX-PC', 'componentId': 'alchemytest',
     'occurredAt': '20261217T10:00:00', 'subject': 'run the tool check', 'body': 'Please run toolcheck.\nLine two.',
     'readByCaller': 0, 'answeredByCaller': 0, 'parentRequestId': ''},
    {'requestId': 'REQ-00000102', 'senderId': 'CLAUDE', 'recipientId': 'TOM', 'componentId': 'alchemytest',
     'occurredAt': '20261217T10:01:00', 'subject': 'not for Codex', 'body': 'x', 'readByCaller': 0,
     'answeredByCaller': 0, 'parentRequestId': ''},
    {'requestId': 'REQ-00000103', 'senderId': 'CHATGPT', 'recipientId': 'CODEX-PC', 'componentId': 'slam',
     'occurredAt': '20261217T09:00:00', 'subject': 'already read', 'body': 'y', 'readByCaller': 1,
     'answeredByCaller': 0, 'parentRequestId': ''},
]
SENDER = sys.argv[3] if len(sys.argv) > 3 else 'CODEX-PC'
LOG = sys.argv[2]
seq = [200]


class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_POST(self):
        n = int(self.headers.get('Content-Length', 0))
        req = json.loads(self.rfile.read(n))
        auth = self.headers.get('Authorization', '')
        tool = req['params']['name']
        args = req['params']['arguments']
        with open(LOG, 'a') as f:
            f.write(json.dumps({'tool': tool, 'args': args, 'auth': auth}) + '\n')
        if auth != 'Bearer secret-codex-token':
            value, ok = None, False
        else:
            ok = True
            if tool == 'project.requests.list':
                value = {'requests': REQUESTS}
            elif tool in ('project.request.reply', 'project.request.create'):
                seq[0] += 1
                value = {'requestId': f'REQ-00000{seq[0]}', 'senderId': SENDER, 'body': args.get('body')}
            elif tool == 'project.request.mark_read':
                value = {'requestId': args['requestId']}
            else:
                value, ok = None, False
        sc = {'ok': ok, 'code': 'OK' if ok else 'DENIED', 'value': value, 'detail': None if ok else 'bad token or tool'}
        out = json.dumps({'jsonrpc': '2.0', 'id': req['id'], 'result': {'content': [{'type': 'text', 'text': 'OK'}],
                                                                          'structuredContent': sc}}).encode()
        # the real server streams: answer as an event
        body = b'event: message\ndata: ' + out + b'\n\n'
        self.send_response(200)
        self.send_header('Content-Type', 'text/event-stream')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)


s = http.server.HTTPServer(('127.0.0.1', 0), H)
open(sys.argv[1], 'w').write(str(s.server_address[1]))
s.serve_forever()
