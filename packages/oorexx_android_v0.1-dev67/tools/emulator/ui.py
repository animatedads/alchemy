import subprocess,sys,re,time
A='/home/claude/emu/sdk/platform-tools/adb'
def sh(*a):
    try: return subprocess.run([A,'shell',*a],capture_output=True,text=True,timeout=40).stdout
    except subprocess.TimeoutExpired: return ''
def dump():
    for _ in range(4):
        sh('rm','-f','/data/local/tmp/u.xml'); sh('uiautomator','dump','/data/local/tmp/u.xml'); x=sh('cat','/data/local/tmp/u.xml')
        if '<node' in x: break
        time.sleep(3)
    r=[]
    import xml.etree.ElementTree as T
    for e in T.fromstring((x[x.index('<'):] if '<node' in x else '<a/>')).iter('node'):
        d=e.attrib; r.append((d['class'].split('.')[-1],d['text'],list(map(int,re.findall(r'-?\d+',d['bounds']))),d))
    return r
def mid(b): return str((b[0]+b[2])//2),str((b[1]+b[3])//2)
def tap(text,cls=None,last=True):
    for _ in range(12):
        h=[n for n in dump() if n[1]==text and (cls is None or n[0]==cls)]
        if h: sh('input','tap',*mid((h[-1] if last else h[0])[2])); return True
        time.sleep(3)
    print('NOT FOUND',text); return False
def fill(i,text):
    e=[n for n in dump() if n[0]=='EditText']; n=e[i]; sh('input','tap',*mid(n[2])); time.sleep(2); n=[k for k in dump() if k[0]=='EditText'][i]
    sh('input','tap',*mid(n[2])); time.sleep(1); sh('input','keyevent','MOVE_END')
    if n[1]: sh('input','keyevent',*['DEL']*len(n[1]))
    sh('input','text',text.replace(' ','%s')); time.sleep(2)
def shot(name):
    open('/home/claude/emu/'+name+'.png','wb').write(subprocess.run([A,'exec-out','screencap','-p'],capture_output=True,timeout=40).stdout)
def show():
    for c,t,b,d in dump():
        if t or c in('EditText','Spinner','ListView','CheckBox'): print(c,repr(t[:60]),b)
def until(text,secs=240):
    t=time.time()
    while time.time()-t<secs:
        if any(text in n[1] for n in dump()): return True
        time.sleep(4)
    print('NEVER',text); return False
def strip(*names):
    from PIL import Image
    p=[Image.open('/home/claude/emu/'+n+'.png') for n in names]; c=Image.new('RGB',(720*len(p),1480))
    for i,x in enumerate(p): c.paste(x,(720*i,0))
    c.resize((480*len(p),987)).save('/home/claude/emu/pair.png')
def start():
    sh('am','force-stop','com.rasenfalcon.oorexx'); sh('am','start','-W','-n','com.rasenfalcon.oorexx/.MainActivity'); until('Type a Rexx',90)
def typed(line):
    e=[n for n in dump() if n[0]=='EditText'][-1]; sh('input','tap',*mid(e[2])); time.sleep(2)
    sh("input text '"+line.replace("'","'\\''").replace(' ','%s')+"'"); time.sleep(1); sh('input','keyevent','ENTER'); time.sleep(6)
def console():
    return '\n'.join(t for c,t,b,d in dump() if c=='TextView' and '\n' in t)
