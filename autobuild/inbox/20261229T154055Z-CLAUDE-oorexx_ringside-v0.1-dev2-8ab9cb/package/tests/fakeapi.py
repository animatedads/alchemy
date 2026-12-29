#!/usr/bin/env python3
"""fakeapi.py PORT SAID HEARD - plays the Messages API: each request gets the next line of SAID as a tool call; the second answer is cut off.  Claude (Opus 5.6)"""
import json, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
lines = [json.loads(l) for l in open(sys.argv[2]) if l.strip()]; n = [0, 0]
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_POST(self):
        q = json.loads(self.rfile.read(int(self.headers['Content-Length']))); n[1] += 1
        with open(sys.argv[3], 'a') as f: f.write(f"KEY {self.headers.get('x-api-key')} tools {len(q['tools'])} messages {len(q['messages'])}\n")
        if n[1] == 2: c, stop = [{'type': 'text', 'text': 'I was goi'}], 'max_tokens'
        elif n[0] < len(lines):
            i = dict(lines[n[0]]); n[0] += 1; c, stop = [{'type': 'tool_use', 'id': f't{n[0]}', 'name': i.pop('tool'), 'input': i}], 'tool_use'
        else: c, stop = [{'type': 'text', 'text': 'Done.'}], 'end_turn'
        b = json.dumps({'content': c, 'stop_reason': stop, 'usage': {'input_tokens': 10, 'output_tokens': 5}}).encode()
        self.send_response(200); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
HTTPServer(('127.0.0.1', int(sys.argv[1])), H).serve_forever()
