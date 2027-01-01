/* Cornerman Bench, the page.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 25 December 2026.
   One way out: tool(name, arguments).  When the page moves into Cornerman, only that function changes.
   Everything that comes from a program is put in as text, never as HTML. */
'use strict';
const $=i=>document.getElementById(i),key=location.hash.slice(1);
const EXAMPLE={pl1:` PAY: PROCEDURE OPTIONS(MAIN);
   DCL (HOURS, RATE) FIXED DEC(7,2);
   DCL TOTAL FIXED DEC(9,2) INIT(0);
   DCL N FIXED BIN(31) INIT(0);
   DCL MORE BIT(1) INIT('1'B);
   DCL P POINTER;
   DCL 1 NODE BASED(P), 2 WHO CHAR(5), 2 AMT FIXED DEC(9,2);
   ON ENDFILE(SYSIN) MORE = '0'B;
   ON ZERODIVIDE BEGIN; PUT SKIP LIST('DIVIDED BY ZERO'); GO TO DONE; END;
   GET LIST(HOURS, RATE);
   DO WHILE(MORE);
     TOTAL = TOTAL + HOURS * RATE;
     N = N + 1;
     GET LIST(HOURS, RATE);
   END;
   ALLOCATE NODE;
   NODE.WHO = 'TOM'; NODE.AMT = TOTAL;
   DISPLAY('COUNT ' || N);
   PUT SKIP LIST('AVERAGE', TOTAL / N, SQRT(2));
 DONE: PUT SKIP LIST('END');
 END PAY;
`,c:`#include <stdio.h>
#include <stdlib.h>
struct item { int code; int qty; struct item *next; };

struct item *add(struct item *head, int code, int qty) {
  struct item *p = malloc(sizeof *p);
  p->code = code;
  p->qty = qty;
  p->next = head;
  return p;
}

int main(void) {
  struct item *list = 0;
  int sum = 0;
  list = add(list, 7, 3);
  list = add(list, 9, 5);
  for (struct item *p = list; p; p = p->next) sum += p->qty;
  while (list) { struct item *n = list->next; free(list); list = n; }
  return sum;
}
`,'asm-z80':`        org 100h
        ld b,5
        ld a,0
next:   add a,b
        djnz next
        ld (total),a
        ret
total:  db 0
`};
const DIGEST=`#include <stdio.h>
#include <string.h>
#include <openssl/sha.h>

unsigned char good[32];

int same(unsigned char *a, unsigned char *b) {
  return memcmp(a, b, 32) == 0;
}

int main(void) {
  unsigned char now[32];
  SHA256((unsigned char *)"hello", 5, good);
  SHA256((unsigned char *)"hello", 5, now);
  printf("%d\\n", same(good, now));
  return now[0];
}
`;
const COPY=`#include <stdio.h>

int copy(char *from, char *to) {
  char b[8];
  FILE *in = fopen(from, "r");
  FILE *out = fopen(to, "w");
  int n;
  int all = 0;
  while ((n = fread(b, 1, 8, in)) > 0) {
    fwrite(b, 1, n, out);
    all += n;
  }
  fclose(in);
  fclose(out);
  return all;
}

int main(void) {
  return copy("notes.txt", "copy.txt");
}
`;
let engines=[],S=null,T='main',N=0,seq=0,playing=0,states={},steps={},lineOf={};
function h(tag,o,...kids){const e=document.createElement(tag);for(const k in o||{}){if(k==='on')e.onclick=o.on;else if(k in e&&k!=='list')e[k]=o[k];else e.setAttribute(k,o[k])}for(const c of kids)e.append(c);return e}
function put(id,...kids){$(id).replaceChildren(...kids)}
function say(t){$('msg').hidden=!t;$('msg').textContent=t||''}
async function tool(name,a,quiet){
  if(!quiet)asked(name,a);
  let r;try{r=await fetch('call/'+name,{method:'POST',headers:{'X-Bench-Key':key,'Content-Type':'application/json'},body:JSON.stringify(a)})}catch(e){throw Error('The bench does not answer. Is bench_page still running?')}
  if(!r.ok)throw Error(await r.text());
  const j=await r.json();if(!j.ok){const e=Error(j.error.detail+(j.error.line?' (line '+j.error.line+')':''));e.code=j.error.code;throw e}
  return j.result}
const guard=f=>async(...a)=>{say('');try{return await f(...a)}catch(e){say(e.message)}};
const tl=()=>S.timelines.find(t=>t.timeline===T);
const last=()=>tl().steps;
const isChip=()=>S.engine.level==='machine';
async function state(n){const k=T+':'+n;return states[k]??=await tool('state',{session:S.id,timeline:T,step:n},true)}
const asked=(name,a)=>{$('call').textContent='bench.'+name+'\n'+JSON.stringify(a,null,1)};
const nice=v=>String(v??'').replace(/<u?char[^>]*>$/,'').replace('<uninitialized>','not set');
async function did(n){if(n<1)return[];const b=Math.floor((n-1)/50)*50+1,k=T+':'+b;steps[k]??=(await tool('changes',{session:S.id,timeline:T,first:b,last:Math.min(b+49,Math.max(last(),1))},true)).steps;return(steps[k].find(s=>s.step===n)||{changes:[]}).changes}
async function refresh(){const l=(await tool('sessions',{},true)).sessions;put('ses',...l.map(s=>h('option',{value:s.session,textContent:s.session+'  '+(s.title||s.engine)})));$('pick').hidden=!l.length;return l}
async function load(id,t,n){
  const l=await refresh(),s=l.find(x=>x.session===id);if(!s){S=null;return form()}
  if(!S||S.id!==id){states={};steps={};const p=await tool('source',{session:id,count:2000},true);S={id,code:p.code,lines:p.lines,input:p.input,libraries:p.libraries}}
  S.timelines=s.timelines;S.engine=engines.find(e=>e.engine===s.engine)||{level:'source',faults:[],engine:s.engine};$('ses').value=id;T=s.timelines.some(x=>x.timeline===t)?t:'main';
  $('open').hidden=true;$('bench').hidden=$('bar').hidden=false;
  put('src',...S.code.map((c,i)=>h('div',{className:'l'},h('button',{textContent:i+1,'aria-label':'Breakpoint on line '+(i+1),on:guard(()=>brk(i+1))}),h('span',{textContent:c||' '}))));
  put('fk',...S.engine.faults.filter(f=>f!=='bad_answer'||S.libraries).map(f=>h('option',{value:f,textContent:{api_fail:'a call fails',short_io:'a read or write comes up short',bad_answer:'a library answers wrongly',signal:'raise a condition',halt:'stop here',set:'change a variable',register:'change a register',flip_bit:'flip a bit',memory:'change memory'}[f]||f})));kind();
  $('exp').hidden=!S.engine.faults.includes('api_fail');put('res');$('why').textContent='Press a value.';put('mem');$('ma').value='';
  rails();await go(n??last())}
function rails(){const m=Math.max(1,...S.timelines.map(t=>t.steps)),p=v=>100*v/m+'%';
  put('tls',...S.timelines.map(t=>{const f=t.timeline==='main'?0:t.forkStep,bad=t.outcome==='REFUSED'||t.outcome==='HALTED',r=h('div',{className:'rail'}),i=(c,l,w)=>{const e=h('i',{className:c});e.style.left=p(l);if(w!=null)e.style.width=p(w);r.append(e)};
    if(f)i('o',0,f);i('',f,Math.max(t.steps-f,0));if(f)i('f',f);if(bad)i('x',t.steps);if(t.timeline===T)i('n',N);
    return h('button',{className:'tl','aria-pressed':t.timeline===T,on:guard(async()=>{T=t.timeline;await go(Math.min(N,last()))})},h('div',{},h('b',{textContent:t.timeline+'  '+t.title}),h('span',{textContent:(t.ended?t.outcome.toLowerCase().replace('_',' ')+(t.value!=null&&t.outcome==='RETURNED'?' '+t.value:''):'not at its end yet')+', '+t.steps+' steps'})),r)}))}
async function go(n){n=Math.max(0,Math.min(n,last()));N=n;const me=++seq;$('pos').max=last();$('pos').value=n;rails();
  const [s,d]=await Promise.all([state(n),did(n)]);if(me!==seq)return;show(s,d);asked('state',{session:S.id,timeline:T,step:n});
  if(!playing)for(const k of[n+1,n-1])if(k>=0&&k<=last()&&!states[T+':'+k])state(k).catch(()=>{})}
function show(s,d){const t=tl(),n=N,end=n===last();
  $('where').textContent='Step '+n+' of '+last()+(t.ended?'':'+');
  $('what').textContent=(s.function?(isChip()?'in '+s.function:s.function+(s.function.includes('[')?'':'()')):'')+(s.line>0?'  line '+s.line:'')+(s.next?'  next: '+s.next:'');
  const rf=end&&t.ended?(s.refusal||t.refusal):null;$('ref').hidden=!rf;if(rf)put('ref',h('b',{textContent:rf.code}),' '+rf.message+(rf.line>0?' (line '+rf.line+')':''));
  const rows=[...$('src').children];rows.forEach((r,i)=>r.className='l'+(S.lines.includes(i+1)?' b':'')+(i+1===s.line?(rf?' bad':' on'):''));
  const cur=rows[s.line-1],box=$('src');if(cur){const y=cur.offsetTop-box.offsetTop;if(y<box.scrollTop+20||y>box.scrollTop+box.clientHeight-50)box.scrollTop=y-box.clientHeight/3}
  const w=new Set(d.filter(c=>c.action!=='read').map(c=>c.where));
  $('R').hidden=!s.registers;$('V').hidden=!s.variables;$('H').hidden=!s.heap;$('F').hidden=!(s.files||[]).length;
  const val=(name,v,hit,target)=>h('button',{className:'v'+(hit?' hit':''),on:guard(()=>why(target))},h('span',{textContent:name}),h('span',{textContent:v}));
  if(s.registers){put('regs',...s.registers.map(r=>val(r.name,r.hex||'too wide to show',w.has(r.name),r.name)));put('flags',...s.flags.map(f=>h('button',{className:w.has(f.name)?'hit':'',textContent:f.name+' '+f.value,on:guard(()=>why(f.name))})))}
  if(s.variables){let f=null,o=[];for(const v of s.variables){if(v.function!==f){f=v.function;o.push(h('div',{className:'fnh',textContent:f+(f.includes('[')?'':'()')}))}o.push(val(v.name,v.known===false?'not set':nice(v.value),w.has(v.label),(v.function?v.function+'.':'')+v.name))}put('vars',...(o.length?o:[h('div',{className:'soft',textContent:'None at this step.'})]))}
  if(s.heap)put('heap',...(s.heap.length?s.heap.map(b=>h('div',{textContent:b.name+(b.live?'':'  freed')+(b.line>0?'  from line '+b.line:'')+(b.what?'  '+b.what:'')})):[h('div',{className:'soft',textContent:'Empty.'})]));
  $('L').hidden=!s.libraryCalls;if(s.libraryCalls)put('lcs',...(s.libraryCalls.length?[]:['None yet.']),...s.libraryCalls.map(c=>h('div',{className:'lc'+(c.step===n?' hot':'')},c.library+' '+c.function+' '+c.number+', line '+c.line+', step '+c.step+', '+c.provider.toLowerCase(),h('br'),'in '+c.bytesIn+': '+c.in.slice(0,64)+(c.in.length>64?'…':''),h('br'),'out '+c.bytesOut+': '+c.out)));
  if(s.files)put('files',...s.files.map(f=>val(f.name+', '+f.size+' bytes',f.text.slice(0,300)+(f.more||f.text.length>300?'…':''),w.has('file:'+f.name),'file:'+f.name)));
  put('did',...(d.length?d.slice(0,40).map(c=>h('div',{textContent:c.action+' '+c.where+(c.action==='read'?' = '+nice(c.new):'  '+(nice(c.old)||'nothing')+' → '+nice(c.new))+(c.by&&!isChip()?'   '+c.by:'')})):[h('div',{className:'soft',textContent:n?'It changed nothing.':'Nothing has run yet.'})]));
  $('out').textContent=(s.output||'')+(s.outputKnown===false&&!s.output?'Known only at the end of a C program.':'')+((s.log||[]).length?'\n'+s.log.join(''):'');
  for(const x of s.notes||[])$('out').textContent+='\nNote '+(x.code||'')+(x.line?' line '+x.line:'')+': '+(x.message||x.words||'');
  $('sb').disabled=$('lb').disabled=n===0;$('sf').disabled=$('lf').disabled=end&&t.ended;$('rb').disabled=false;$('cmp').disabled=T==='main'}
async function forward(unit,count){
  if(unit==='step'){let n=N+count;if(n>last()&&!tl().ended)await more();return go(n)}
  const r=await tool('step',{session:S.id,timeline:T,from:N,count,unit:'line'});await sync();await go(r.step)}
async function more(){await tool('run',{session:S.id,timeline:T,from:last(),count:2000});await sync();for(const k in steps)if(k.startsWith(T+':'))delete steps[k]}
async function sync(){const s=(await tool('sessions',{},true)).sessions.find(x=>x.session===S.id);S.timelines=s.timelines}
async function why(target){for(const e of document.querySelectorAll('.sel'))e.classList.remove('sel');
  const r=await tool('why',{session:S.id,timeline:T,step:N,target}),x=r.write;
  if(!x)return put('why',h('span',{textContent:target+' was not written before step '+N+'.'}));
  put('why',h('div',{className:'m',textContent:target+': '+(nice(x.old)||'nothing')+' → '+nice(x.new)}),h('div',{textContent:'by '+(x.by||'the start')+(x.line>0?', line '+x.line:'')+', step '+x.step}),h('button',{className:'plain',textContent:'Go to step '+x.step,on:guard(()=>go(x.step))}))}
async function brk(line){const on=!S.lines.includes(line);S.lines=(await tool('breakpoint',{session:S.id,line,action:on?'set':'clear'})).lines;show(await state(N),await did(N))}
async function fork(name,a){const r=await tool(name,a);await tool('run',{session:S.id,timeline:r.timeline,from:a.step,count:2000});const n=name==='fault'?a.step:N;await load(S.id,r.timeline,null);return n}
function kind(){const k=$('fk').value,no=k==='halt';$('fnl').hidden=no;$('fvl').hidden=no||k==='signal';$('fn').placeholder={api_fail:S?.engine?.engine==='pl1'?'GET or ALLOCATE':'malloc',signal:'ZERODIVIDE or ENDFILE(SYSIN)',short_io:'fwrite',bad_answer:'SHA256',set:'total.sum',register:'A',flip_bit:'A',memory:'0x100'}[k]||'';$('fv').placeholder={api_fail:'which one: 2',short_io:'which one: 1',bad_answer:'which one: 2',flip_bit:'bit: 0'}[k]||'a number'}
function form(){stop();$('open').hidden=false;$('bench').hidden=$('bar').hidden=true;$('back').hidden=!S;put('tls');care()}
function care(){const e=engines.find(x=>x.engine===$('eng').value);$('care').hidden=!e?.caution;$('care').textContent=e?.caution||'';$('fll').hidden=!e?.takesFiles;$('ex2').hidden=e?.engine!=='c';$('ex').hidden=!EXAMPLE[$('eng').value];
  const ps=e?.platforms||[],ls=e?.libraries||[];$('pll').hidden=$('pln').hidden=!ps.length;put('plt',...ps.map(p=>h('option',{value:p.platform,textContent:{linux:'Linux',ibmi:'IBM i',zos:'z/OS',mvs:'MVS, PL/I (F)',aix64:'AIX, 64 bits',aix32:'AIX, 32 bits'}[p.platform]||p.platform})));plat();
  $('lib').hidden=$('ex3').hidden=!ls.length;put('libs',...ls.map(l=>h('label',{className:'ck'},h('input',{type:'checkbox',value:l.library}),' '+l.library+': '+l.functions.join(', ')+'. '+l.note)))}
function plat(){const e=engines.find(x=>x.engine===$('eng').value);$('pln').textContent=(e?.platforms||[]).find(p=>p.platform===$('plt').value)?.note||''}
function stop(){playing=0;$('pl').textContent='Play'}
async function play(){if(playing)return stop();playing=1;$('pl').textContent='Stop';if(N>=last()&&tl().ended)await go(0);
  while(playing&&(N<last()||!tl().ended)){await forward('step',1);await new Promise(r=>setTimeout(r,120))}stop()}
$('new').onclick=form;$('back').onclick=()=>load(S.id,T,N);$('eng').onchange=care;$('fk').onchange=kind;
$('ex').onclick=()=>{$('srcin').value=EXAMPLE[$('eng').value];if($('eng').value==='pl1')$('inp').value='40 10.5 20 8'};
$('plt').onchange=plat;
$('ex3').onclick=()=>{$('srcin').value=DIGEST;$('fls').value='';document.querySelectorAll('#libs input').forEach(x=>x.checked=true)};
$('ex2').onclick=()=>{$('srcin').value=COPY;$('fls').value='@file notes.txt\nhello files\n'};
$('ses').onchange=guard(()=>{stop();return load($('ses').value,'main')});
$('open').onsubmit=e=>{e.preventDefault();guard(async()=>{const b=e.submitter;b.disabled=true;b.textContent='Running…';try{
  const a={engine:$('eng').value,source:$('srcin').value};if($('inp').value)a.input=$('inp').value;if($('fls').value&&!$('fll').hidden)a.files=$('fls').value;if(!$('pll').hidden)a.platform=$('plt').value;const lb=[...document.querySelectorAll('#libs input:checked')].map(x=>x.value).join(' ');if(lb)a.libraries=lb;if($('ttl').value)a.title=$('ttl').value;
  const r=await tool('open',a);await tool('run',{session:r.session,count:2000});S=null;await load(r.session,'main',0)}finally{b.disabled=false;b.textContent='Open and run'}})()};
$('ff').onsubmit=e=>{e.preventDefault();guard(async()=>{const a={session:S.id,timeline:T,step:N,kind:$('fk').value};if(a.kind!=='halt'){a.name=$('fn').value.trim();if($('fv').value.trim())a.value=$('fv').value.trim()}await fork('fault',a)})()};
$('rb').onclick=guard(()=>fork('rollback',{session:S.id,timeline:T,step:N}));
$('cls').onclick=guard(async()=>{if(!confirm('Delete '+S.id+' with all its timelines? This cannot be undone.'))return;await tool('close',{session:S.id});S=null;const l=await refresh();if(l.length)await load(l[0].session,'main');else form()});
$('cmp').onclick=guard(async()=>{const p=tl().parent||'main',r=await tool('compare',{session:S.id,one:p,two:T});put('res',h('p',{textContent:r.same?'They are the same.':'The first difference from '+p+' is at step '+r.firstDifference+'.'}),...(r.same?[]:[h('button',{className:'plain',textContent:'Go to step '+r.firstDifference,on:guard(()=>go(r.firstDifference))})]))});
$('exp').onclick=guard(async()=>{const b=$('exp');b.disabled=true;put('res',h('p',{textContent:'Each such call fails in a run of its own…'}));try{let all=[],first=1,r;do{r=await tool('explore',{session:S.id,timeline:T,first,count:10});all.push(...r.trials);first=r.next}while(r.more&&all.length<100);
  put('res',all.length?h('table',{},...all.map(t=>h('tr',{},h('td',{className:'m',textContent:t.name+' '+t.number+(t.line>0?', line '+t.line:'')}),h('td',{textContent:t.refusal?t.refusal.code+' line '+t.refusal.line:(t.problem||(t.outcome||'').toLowerCase()+(t.value!=null?' '+t.value:''))+(t.leaks>0?', leaks '+t.leaks:'')+(t.unnoticed?' as before, but its output or files differ':'')}),h('td',{},h('button',{className:'plain',textContent:'Look into it',on:guard(()=>fork('fault',{session:S.id,timeline:T,step:t.forkStep,kind:'api_fail',name:t.name,value:String(t.number)}))}))))):h('p',{textContent:'This timeline makes no call that can fail.'}))}catch(e){put('res');throw e}finally{b.disabled=false}});
$('mf').onsubmit=e=>{e.preventDefault();guard(async()=>{const r=await tool('memory',{session:S.id,timeline:T,step:N,address:$('ma').value.trim(),count:64}),o=[];const c=r.cells.map(x=>typeof x==='string'?nice(x):nice(x.value??x.hex??'??'));for(let i=0;i<c.length;i+=8)o.push(h('div',{textContent:'+'+String(i).padStart(3)+'  '+c.slice(i,i+8).join(' ')}));put('mem',...o)})()};
$('pos').oninput=()=>{stop();$('where').textContent='Step '+$('pos').value+' of '+last()};$('pos').onchange=guard(()=>go(+$('pos').value));
$('sf').onclick=guard(()=>forward('step',1));$('sb').onclick=guard(()=>go(N-1));$('lf').onclick=guard(()=>forward('line',1));$('lb').onclick=guard(()=>forward('line',-1));$('pl').onclick=guard(play);
addEventListener('keydown',e=>{if(!S||$('bench').hidden||/INPUT|TEXTAREA|SELECT/.test(e.target.tagName))return;const k={ArrowRight:'sf',ArrowLeft:'sb',ArrowDown:'lf',ArrowUp:'lb'}[e.key];if(k&&!$(k).disabled){e.preventDefault();$(k).click()}});
guard(async()=>{engines=(await tool('engines',{},true)).engines;put('eng',...engines.map(e=>h('option',{value:e.engine,textContent:e.title})));const l=await refresh();if(l.length)await load(l[0].session,'main');else form()})();
