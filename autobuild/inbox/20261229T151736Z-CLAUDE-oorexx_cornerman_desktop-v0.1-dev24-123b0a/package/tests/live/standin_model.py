"""Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. Python because it is an HTTP server for a test and nothing else.
A stand-in model behind the real agent programs: it speaks the three makers' HTTP APIs, thinks nothing, and asks for the tools
of a script, one a turn. usage: fakemodel.py PORT SCRIPT.json LOG    SCRIPT: [[tool, args], ...]; a tool name may be a pattern."""
import json,os,re,sys
REFUSE=os.environ.get("REFUSE","")        # a pattern: these models refuse, as the maker's safeguards do
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
port,script,log=int(sys.argv[1]),sys.argv[2],type('L',(),{'write':staticmethod(lambda s:open(sys.argv[3],'a').write(s))})
def refs(a,d):
    """@P (page of the browser), @TASK, @ATTEMPT and @FENCE in an argument stand for what the last answers showed, as a reader would take it from there"""
    said=json.dumps(d.get('messages') or d.get('input') or d.get('contents')); out=json.dumps(a)
    for mark,look in (('@P',r'p(\d+)e\d+'),('@TASK',r'task\W{3,12}(K\d+)'),('@ATTEMPT',r'attempt\W{3,12}(A[0-9a-f]{10,})'),('@FENCE',r'fence\W{3,12}(L[0-9a-f]{10,})')):
        f=re.findall(look,said); out=out.replace(mark,f[-1] if f else '0')
    return json.loads(out)
def pick(names,want):
    for n in names:
        if re.fullmatch(want,n): return n
class H(BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(self,*a): pass
    def out(self,b,ct='text/event-stream',st=200):
        b=b.encode(); self.send_response(st); self.send_header('content-type',ct); self.send_header('content-length',str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_HEAD(self): self.out('','text/plain')
    def do_GET(self):
        if 'responses' in self.path: return self.out('','text/plain',426)
        self.out('{"data":[],"models":[]}','application/json')
    def do_POST(self):
        d=json.loads(self.rfile.read(int(self.headers.get('content-length',0))) or '{}'); S=json.load(open(script)); p=self.path
        say=S.pop()[1] if S and S[-1][0]=='SAY' else 'A stand-in answer; no model wrote it.'      # its last words
        if 'count_tokens' in p or 'countTokens' in p: return self.out('{"input_tokens":10,"totalTokens":10}','application/json')
        if '/messages' in p:
            names=[t['name'] for t in d.get('tools',[])]; res=[c for m in d['messages'] if isinstance(m['content'],list) for c in m['content'] if c.get('type')=='tool_result']
            n=len(res); log.write(json.dumps({'api':'anthropic','model':d['model'],'tools':names,'results':[json.dumps(r.get('content'))[:4000] for r in res][-1:],'err':[r.get('is_error') for r in res][-1:]})+'\n')
            ev=[('message_start',{'type':'message_start','message':{'id':'m%d'%n,'type':'message','role':'assistant','model':d['model'],'content':[],'stop_reason':None,'stop_sequence':None,'usage':{'input_tokens':5,'output_tokens':1}}})]
            if names and n<len(S):
                want,a=S[n]; a=refs(a,d); t=pick(names,want) or want.replace('.*','x')
                ev+=[('content_block_start',{'type':'content_block_start','index':0,'content_block':{'type':'tool_use','id':'tu%d'%n,'name':t,'input':{}}}),('content_block_delta',{'type':'content_block_delta','index':0,'delta':{'type':'input_json_delta','partial_json':json.dumps(a)}})]; stop='tool_use'
            else:
                ev+=[('content_block_start',{'type':'content_block_start','index':0,'content_block':{'type':'text','text':''}}),('content_block_delta',{'type':'content_block_delta','index':0,'delta':{'type':'text_delta','text':say}})]; stop='end_turn'
            ev+=[('content_block_stop',{'type':'content_block_stop','index':0}),('message_delta',{'type':'message_delta','delta':{'stop_reason':stop,'stop_sequence':None},'usage':{'output_tokens':5}}),('message_stop',{'type':'message_stop'})]
            if REFUSE and names and re.search(REFUSE,d['model']):
                ev=ev[:1]+[('message_delta',{'type':'message_delta','delta':{'stop_reason':'refusal','stop_sequence':None,'stop_details':{'type':'refusal','category':os.environ.get('REFUSE_FOR','reasoning_extraction'),'explanation':'stand-in'}},'usage':{'output_tokens':5}}),('message_stop',{'type':'message_stop'})]
            if not d.get('stream'):
                return self.out(json.dumps({'id':'m','type':'message','role':'assistant','model':d['model'],'content':[{'type':'text','text':'ok'}],'stop_reason':'end_turn','stop_sequence':None,'usage':{'input_tokens':1,'output_tokens':1}}),'application/json')
            return self.out(''.join('event: %s\ndata: %s\n\n'%(e,json.dumps(x)) for e,x in ev))
        if '/responses' in p:
            names=[]; 
            for t in d.get('tools',[]):
                if t.get('type')=='namespace': names+=[t['name']+'|'+x['name'] for x in t.get('tools',[])]
                elif 'name' in t: names.append(t['name'])
                else: names.append(t.get('type'))
            res=[i for i in d['input'] if str(i.get('type','')).endswith('_call_output')]; n=len(res)
            log.write(json.dumps({'api':'openai','tools':names,'results':[json.dumps(r.get('output'))[:4000] for r in res][-1:]})+'\n')
            if n<len(S):
                want,a=S[n]; a=refs(a,d); t=pick(names,want) or want.replace('.*','x'); it={'type':'function_call','id':'fc%d'%n,'call_id':'c%d'%n,'name':t.split('|')[-1],'arguments':json.dumps(a),'status':'completed'}
                if '|' in t: it['namespace']=t.split('|')[0]
            else: it={'type':'message','id':'msg','role':'assistant','status':'completed','content':[{'type':'output_text','text':say,'annotations':[]}]}
            r={'id':'r%d'%n,'object':'response','status':'completed','output':[it],'usage':{'input_tokens':5,'input_tokens_details':{'cached_tokens':0},'output_tokens':5,'output_tokens_details':{'reasoning_tokens':0},'total_tokens':10}}
            ev=[('response.created',{'response':dict(r,status='in_progress',output=[])}),('response.output_item.added',{'output_index':0,'item':dict(it,status='in_progress')}),('response.output_item.done',{'output_index':0,'item':it}),('response.completed',{'response':r})]
            return self.out(''.join('event: %s\ndata: %s\n\n'%(e,json.dumps(dict(x,type=e,sequence_number=k))) for k,(e,x) in enumerate(ev)))
        if 'enerateContent' in p:
            names=[f['name'] for t in d.get('tools',[]) for f in t.get('functionDeclarations',[])]; res=[x for c in d['contents'] for x in c.get('parts',[]) if 'functionResponse' in x]; n=len(res)
            log.write(json.dumps({'api':'google','path':p[:80],'tools':names,'results':[json.dumps(x)[:4000] for x in res][-1:]})+'\n')
            if names and n<len(S): want,a=S[n]; a=refs(a,d); part={'functionCall':{'name':pick(names,want) or want.replace('.*','x'),'args':a}}
            else: part={'text':say}
            r={'candidates':[{'content':{'role':'model','parts':[part]},'finishReason':'STOP','index':0}],'usageMetadata':{'promptTokenCount':5,'candidatesTokenCount':5,'totalTokenCount':10}}
            return self.out('data: '+json.dumps(r)+'\r\n\r\n') if 'stream' in p else self.out(json.dumps(r),'application/json')
        log.write('? '+p+'\n'); self.out('{}','application/json')
ThreadingHTTPServer(('127.0.0.1',port),H).serve_forever()
