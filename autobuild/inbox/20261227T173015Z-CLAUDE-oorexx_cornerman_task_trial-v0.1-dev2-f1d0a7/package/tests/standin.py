"""A stand-in for the model, behind the real Claude Code. It thinks nothing: it asks for the tools of a script, one a turn.
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 Dec 2026, after the desktop package's standin_model.py. Python because it is a web server for a test only.
usage: standin.py PORT SCRIPT.json LOG     SCRIPT: [[tool pattern, arguments] or null (the turn ends here), ...]
@A and @F in an argument are the attempt and the fence that the last claim answered."""
import json,re,sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
TEXT='A stand-in answer; no model wrote it.'
class H(BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(self,*a): pass
    def out(self,b,ct='application/json'):
        b=b.encode(); self.send_response(200); self.send_header('content-type',ct); self.send_header('content-length',str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_HEAD(self): self.out('')
    def do_GET(self): self.out('{"data":[],"models":[]}')
    def do_POST(self):
        d=json.loads(self.rfile.read(int(self.headers.get('content-length',0))) or '{}'); S=json.load(open(sys.argv[2]))
        if 'count_tokens' in self.path: return self.out('{"input_tokens":10}')
        names=[t['name'] for t in d.get('tools',[])]; res=[]; ends=0
        for m in d.get('messages',[]):
            if isinstance(m['content'],list):
                res+=[c for c in m['content'] if c.get('type')=='tool_result']; ends+=sum(1 for c in m['content'] if m['role']=='assistant' and c.get('type')=='text' and c['text']==TEXT)
            elif m['role']=='assistant' and m['content']==TEXT: ends+=1
        n=len(res)+ends; said=json.dumps([r.get('content') for r in res])
        with open(sys.argv[3],'a') as f: f.write(json.dumps({'model':d.get('model'),'tools':names,'late':[t['name'] for t in d.get('tools',[]) if t.get('defer_loading')],'at':n,'last':json.dumps(res[-1].get('content'))[:3000] if res else ''})+'\n')
        with open(sys.argv[3]+'.asked','a') as f: f.write(json.dumps([t for t in d.get('tools',[]) if not t['name'].startswith('mcp__')])+json.dumps(d.get('messages'))+'\n')
        if not d.get('stream'): return self.out(json.dumps({'id':'m','type':'message','role':'assistant','model':d.get('model'),'content':[{'type':'text','text':'ok'}],'stop_reason':'end_turn','stop_sequence':None,'usage':{'input_tokens':1,'output_tokens':1}}))
        step=S[n] if names and n<len(S) else None
        ev=[('message_start',{'message':{'id':'m%d'%n,'type':'message','role':'assistant','model':d['model'],'content':[],'stop_reason':None,'stop_sequence':None,'usage':{'input_tokens':5,'output_tokens':1}}})]
        if step:
            a=json.dumps(step[1])
            for k,w in (('@A','attempt'),('@F','fence')):
                f=re.findall(r'\\*"%s\\*": *\\*"?([^",}\\]+)'%w,said); a=a.replace(k,f[-1] if f else '0')
            t=next((x for x in names if re.fullmatch(step[0],x)),'none'); b={'type':'tool_use','id':'tu%d'%n,'name':t,'input':{}}; delta={'type':'input_json_delta','partial_json':a}; stop='tool_use'
        else: b={'type':'text','text':''}; delta={'type':'text_delta','text':TEXT}; stop='end_turn'
        ev+=[('content_block_start',{'index':0,'content_block':b}),('content_block_delta',{'index':0,'delta':delta}),('content_block_stop',{'index':0}),('message_delta',{'delta':{'stop_reason':stop,'stop_sequence':None},'usage':{'output_tokens':5}}),('message_stop',{})]
        self.out(''.join('event: %s\ndata: %s\n\n'%(e,json.dumps(dict(x,type=e))) for e,x in ev),'text/event-stream')
ThreadingHTTPServer(('127.0.0.1',int(sys.argv[1])),H).serve_forever()
