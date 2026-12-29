#!/usr/bin/env python3
"""library.py PORT [SAVE-WORD [inline]] - a small product to be documented: a shelf of books in memory. POST /empty empties it.
SAVE-WORD is what the button to save is called, so that a test can make a new version of the product; inline: the question is asked by onsubmit=, which browser dev24 passes over (REQ-00016965).
The hidden field k is there because browser dev24 does not send a form that has only a button (reported to lane cornerman-browser).  Claude (Opus 5.6)"""
import html, sys, urllib.parse
from http.server import BaseHTTPRequestHandler, HTTPServer
save = sys.argv[2] if len(sys.argv) > 2 else 'Put on the shelf'; shelf = []; told = ['']
QUESTION = 'Take this book off the shelf?'; inline = len(sys.argv) > 3
ask = f'onsubmit="return confirm(\'{QUESTION}\')"' if inline else 'class="ask"'
script = '' if inline else '<script>document.querySelectorAll("form.ask").forEach(function(f){f.addEventListener("submit",function(e){if(!confirm("' + QUESTION + '"))e.preventDefault()})})</script>'
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, body):
        b = ('<!doctype html><html lang="en"><head><meta charset="utf-8"><title>The shelf</title></head><body>' + body + script + '</body></html>').encode()
        self.send_response(200); self.send_header('Content-Type', 'text/html; charset=utf-8'); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        t, told[0] = told[0], ''; rows = ''
        for i, (n, w) in enumerate(shelf):
            rows += (f'<li><h3>{html.escape(n)}</h3><p>{html.escape(w)}</p><form method="post" action="/lend/{i}"><input type="hidden" name="k" value="1"><button>Lend</button></form>'
                     f'<form method="post" action="/drop/{i}" {ask}><input type="hidden" name="k" value="1"><button>Take away</button></form></li>')
        self.out(f'<h1>The shelf</h1><p>{t}</p><form method="post" action="/add"><label for="n">Title</label><input id="n" name="n"><label for="w">Writer</label><input id="w" name="w">'
                 f'<button>{save}</button></form><h2>{len(shelf)} on the shelf</h2>' + (f'<ul>{rows}</ul>' if rows else '<p>The shelf is empty.</p>'))
    def do_POST(self):
        f = urllib.parse.parse_qs(self.rfile.read(int(self.headers.get('Content-Length', 0))).decode()); p = self.path.split('/')
        if p[1] == 'add': shelf.append((f.get('n', [''])[0], f.get('w', [''])[0])); told[0] = 'The book is on the shelf.'
        elif p[1] == 'empty': shelf.clear(); told[0] = ''
        elif p[1] == 'lend': told[0] = 'Lent: ' + html.escape(shelf[int(p[2])][0])
        elif p[1] == 'drop': shelf.pop(int(p[2])); told[0] = 'The book is gone.'
        self.send_response(303); self.send_header('Location', '/'); self.send_header('Content-Length', '0'); self.end_headers()
HTTPServer(('127.0.0.1', int(sys.argv[1])), H).serve_forever()
