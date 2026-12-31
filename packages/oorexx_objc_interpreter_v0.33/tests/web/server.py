import http.server, time, socketserver
class H(http.server.BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(self,*a): pass
    def out(self,st,body=b'',ct='text/plain; charset=utf-8',extra=()):
        self.send_response(st)
        if ct: self.send_header('Content-Type',ct)
        for k,v in extra: self.send_header(k,v)
        self.send_header('Content-Length',str(len(body))); self.end_headers()
        if self.command!='HEAD': self.wfile.write(body)
    def do(self):
        n=int(self.headers.get('Content-Length') or 0); b=self.rfile.read(n); p,_,q=self.path.partition('?')
        if p=='/hello': return self.out(200,b'hello web',extra=[('X-Served','yes')])
        if p=='/json': return self.out(200,b'{"name":"tea","price":2.35,"tags":["a","b"]}','application/json')
        if p=='/echo':
            l=[self.command+' '+self.path]+sorted('%s: %s'%(k.title(),v) for k,v in self.headers.items() if k.lower().startswith('x-') or k.lower() in('content-type','cookie','authorization'))
            return self.out(200,('\n'.join(l)+'\n').encode()+b)
        if p=='/login': return self.out(200,b'in',extra=[('Set-Cookie','sid=abc123; Path=/; HttpOnly'),('Set-Cookie','deep=1; Path=/deep')])
        if p=='/redirect': return self.out(302,b'moved',extra=[('Location','/hello')])
        if p=='/after': return self.out(303,b'',extra=[('Location','/echo?after')])
        if p=='/loop': return self.out(302,b'',extra=[('Location','/loop')])
        if p=='/slow': time.sleep(3); return self.out(200,b'late')
        if p=='/big': return self.out(200,b'0123456789'*20000,'application/octet-stream')
        if p=='/empty': return self.out(204,b'',None)
        self.out(404,b'not here')
    do_GET=do_POST=do_PUT=do_DELETE=do_HEAD=do_PATCH=do
class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True
S(('127.0.0.1',8099),H).serve_forever()
