const NS='http://www.w3.org/2000/svg';
const $=id=>document.getElementById(id);
const el=(tag,attrs={},parent)=>{const e=document.createElementNS(NS,tag);for(const [k,v] of Object.entries(attrs))e.setAttribute(k,v);if(parent)parent.append(e);return e};
const text=(tag,s,attrs,parent)=>{const e=el(tag,attrs,parent);e.textContent=s;return e};
const finite=v=>Number.isFinite(Number(v))&&v!==null&&v!=='';
const fmt=v=>finite(v)?Number(v).toFixed(1):'UNAVAILABLE';
const x=lon=>(Number(lon)+180)/360*1000;
const y=lat=>260-250*Math.log(Math.tan(Math.PI/4+Number(lat)*Math.PI/360))/Math.PI;
let data, selected=null, reloadRevision=0;
let sourceLabel="Bundled fixture";

function dial(value,label,max){
  const svg=el('svg',{viewBox:'0 0 160 110',class:'dial'});
  el('path',{d:'M 22 87 A 58 58 0 0 1 138 87',fill:'none',stroke:'#294650','stroke-width':12},svg);
  if(finite(value)){
    const ratio=Math.max(0,Math.min(1,Number(value)/max));
    const theta=Math.PI-(Math.PI*ratio),px=80+58*Math.cos(theta),py=87-58*Math.sin(theta);
    el('path',{d:`M 22 87 A 58 58 0 ${ratio>.5?1:0} 1 ${px} ${py}`,fill:'none',stroke:'#70c5d0','stroke-width':12},svg);
  }
  text('text',fmt(value),{x:80,y:72,'text-anchor':'middle','font-size':finite(value)?23:11},svg);
  text('text',label,{x:80,y:101,'text-anchor':'middle'},svg);
  return svg;
}
// Server-owned assessment; the renderer never declares freshness using browser time.
function freshness(c){return c.freshness||'UNKNOWN'}
// Qualification page only. Do not serve it as the authenticated live NOC.
function validateProjection(d){
  if(!d||d.schema!=='wire3d.world-noc/0.3'||d.evidence!=='QUALIFICATION_FIXTURE'||
     d.authority!=='READ_ONLY_FIXTURE_PROJECTION'||d.clockMode!=='SYNTHETIC_QUALIFICATION'||
     !Array.isArray(d.centres)||!Array.isArray(d.links))throw Error('Expected native qualification fixture');
  if(d.centres.length>500||d.links.length>2000)throw Error('Projection exceeds bounds');
  const ids=new Set();
  for(const c of d.centres){
    if(typeof c.id!=='string'||!c.id||ids.has(c.id)||c.evidence!=='QUALIFICATION_FIXTURE')throw Error('Invalid fixture centre');
    ids.add(c.id);
  }
  for(const l of d.links)if(!ids.has(l.from)||!ids.has(l.to))throw Error('Link has unresolved centre identity');
  return d;
}
function installProjection(d,origin){
  data=validateProjection(d);sourceLabel=origin;
  data.operationalEvents=Array.isArray(data.operationalEvents)?data.operationalEvents:[];
  data.operationalCorrelations=Array.isArray(data.operationalCorrelations)?data.operationalCorrelations:[];
  for(const id of ['provider','mu']){$(id).replaceChildren();const opt=document.createElement('option');opt.value='ALL';opt.textContent=id==='provider'?'All providers':'All MUs';$(id).append(opt)}
  for(const [id,values] of [['provider',new Set(data.centres.map(c=>c.provider).filter(Boolean))],['mu',new Set(data.centres.map(c=>c.mu).filter(Boolean))]])for(const v of [...values].sort()){const opt=document.createElement('option');opt.value=v;opt.textContent=v;$(id).append(opt)}
  selected=null;setNotice();updateStamp();$('sourceStatus').textContent=origin+' · '+data.centres.length+' centres';render();
}
function filters(){return data.centres.filter(c=>($('provider').value==='ALL'||c.provider===$('provider').value)&&($('mu').value==='ALL'||c.mu===$('mu').value))}
function centreRefs(c){
  const refs=new Set();
  if(c.semanticRef)refs.add(c.semanticRef);
  for(const service of c.services||[])if(service.semanticRef)refs.add(service.semanticRef);
  if(c.estateId){refs.add(`rexxos://${c.estateId}/estate`);if(c.mu)refs.add(`rexxos://${c.estateId}/mu/${c.mu}`);if(c.mu&&c.mi)refs.add(`rexxos://${c.estateId}/mu/${c.mu}/mi/${c.mi}`)}
  return refs
}
function relationshipEndpoints(nodes){const byRef=new Map();for(const c of nodes)for(const ref of centreRefs(c))byRef.set(ref,c);return byRef}
function metricCard(name,value){const div=document.createElement('div');div.className='card';const label=document.createElement('small');label.textContent=name;const strong=document.createElement('strong');strong.textContent=value;div.append(label,strong);return div}
function render(focusMarker=false){
  const nodes=filters(),ids=new Set(nodes.map(c=>c.id)),map=$('map');map.replaceChildren();
  for(let lat=-60;lat<=60;lat+=30)el('line',{x1:0,y1:y(lat),x2:1000,y2:y(lat),stroke:'#1d3b46'},map);
  for(let lon=-150;lon<=150;lon+=30)el('line',{x1:x(lon),y1:0,x2:x(lon),y2:520,stroke:'#1d3b46'},map);
  for(const l of data.links||[]){
    if(!$('connections').checked||($('layer').value!=='ALL'&&$('layer').value!==l.kind)||!ids.has(l.from)||!ids.has(l.to))continue;
    const a=nodes.find(c=>c.id===l.from),b=nodes.find(c=>c.id===l.to);if(!a||!b||!finite(a.longitude)||!finite(a.latitude)||!finite(b.longitude)||!finite(b.latitude))continue;
    el('line',{x1:x(a.longitude),y1:y(a.latitude),x2:x(b.longitude),y2:y(b.latitude),stroke:l.kind==='GRID'?'#64b8c4':l.kind==='QUEUE'?'#b6a37d':'#8f8bb9','stroke-width':2,'stroke-dasharray':l.kind==='FABRIC'?'5 5':'none',opacity:.85},map)
  }
  const byRef=relationshipEndpoints(nodes);
  for(const r of data.operationalRelationships||[]){
    if(!$('connections').checked||($('layer').value!=='ALL'&&$('layer').value!=='OPERATIONAL'))continue;
    const a=byRef.get(r.fromRef),b=byRef.get(r.toRef);if(!a||!b||a.id===b.id||!finite(a.longitude)||!finite(a.latitude)||!finite(b.longitude)||!finite(b.latitude))continue;
    const line=el('line',{x1:x(a.longitude),y1:y(a.latitude),x2:x(b.longitude),y2:y(b.latitude),stroke:'#d08d70','stroke-width':1.5,'stroke-dasharray':'2 4',opacity:.8},map);
    const title=document.createElementNS(NS,'title');title.textContent=`${r.kind||'RELATIONSHIP'} · ${r.authority||'UNKNOWN AUTHORITY'}`;line.append(title)
  }
  for(const c of nodes){
    if(!finite(c.longitude)||!finite(c.latitude))continue;
    const fill=c.observationState!=='OBSERVED'||c.freshness!=='FRESH'?'#738890':c.health==='FAILED'?'#b75d5d':c.health==='DEGRADED'?'#c9a15d':c.health==='HEALTHY'?'#71c4b6':'#738890';
    const circle=el('circle',{cx:x(c.longitude),cy:y(c.latitude),r:selected===c.id?12:8,fill,stroke:'#d8f2f2','stroke-width':1.5,tabindex:0,role:'button','aria-label':`${c.name} ${c.provider} ${c.health}`,class:'marker'},map);
    circle.addEventListener('click',()=>select(c.id));circle.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();select(c.id,true)}});
    if(focusMarker&&selected===c.id)circle.focus?.();
    text('text',c.name,{x:x(c.longitude)+13,y:y(c.latitude)-9,fill:'#cce2e8','font-size':13},map)
  }
  $('cards').replaceChildren();
  // Never invent a current fleet aggregate from asynchronous source values.
  if(selected&&!ids.has(selected))selected=null;
  const focus=nodes.find(c=>c.id===selected);
  const network=focus?.networkMbps,queue=focus?.queueDepth;
  for(const card of [
    metricCard('CENTRES',String(nodes.length)),
    metricCard('SELECTED NETWORK Mb/s',fmt(network)),
    metricCard('SELECTED QUEUE DEPTH',finite(queue)?String(Number(queue)):'UNAVAILABLE'),
    metricCard('OP RELATIONSHIPS',String((data.operationalRelationships||[]).length)),
    metricCard('OP CORRELATIONS',String((data.operationalCorrelations||[]).length)),
    metricCard('OP EVENTS',String((data.operationalEvents||[]).length)),
    metricCard('UNOBSERVED / INCOMPLETE',String(nodes.filter(c=>c.observationState!=='OBSERVED').length))]) $('cards').append(card);
  $('dials').replaceChildren(dial(focus?.cpuPct,'CPU %',100),dial(focus?.rttMs,'RTT ms',100));
  $('bars').replaceChildren();
  for(const [label,v,max,suffix] of [['CPU UTILISATION',focus?.cpuPct,100,'%'],['NETWORK THROUGHPUT',network,3000,' Mb/s'],['QUEUE DEPTH',queue,100,'']]){
    const div=document.createElement('div'),span=document.createElement('div'),p=document.createElement('progress');
    span.textContent=`${label} — ${finite(v)?fmt(v)+suffix:'UNAVAILABLE'}`;p.max=max;if(finite(v))p.value=Math.min(max,Number(v));else p.value=0; if(!finite(v))p.hidden=true;div.append(span,p);$('bars').append(div)
  }
  $('centres').replaceChildren();
  for(const c of nodes){const tr=document.createElement('tr');tr.dataset.id=c.id;for(const v of [c.name,c.provider,`${c.mu||''} / ${c.mi||''}`,(c.health||'UNKNOWN')+' / '+freshness(c)]){const td=document.createElement('td');td.textContent=v;tr.append(td)}tr.addEventListener('click',()=>select(c.id));$('centres').append(tr)}
  if(selected&&!ids.has(selected))selected=null;details();updateStamp();
}
function renderSeries(c){
  const svg=$('series');svg.replaceChildren();
  if(!c){text('text','SELECT A CENTRE',{x:160,y:80,'text-anchor':'middle',fill:'#8ea9b2'},svg);$('historyStatus').textContent='Select a centre to inspect observed telemetry history.';return}
  const available=(c.series||[]).filter(s=>Array.isArray(s.points)&&s.points.filter(p=>finite(p.value)).length>=2);
  if(!available.length){text('text','NO OBSERVED TIME SERIES',{x:160,y:80,'text-anchor':'middle',fill:'#8ea9b2'},svg);$('historyStatus').textContent='No observed time series supplied for this centre.';return}
  const s=available[0],points=s.points.filter(p=>finite(p.value)),values=points.map(p=>Number(p.value)),min=Math.min(...values),max=Math.max(...values),span=max-min||1;
  const coords=points.map((p,i)=>({x:15+(290*i/Math.max(1,points.length-1)),y:125-100*((Number(p.value)-min)/span),p}));
  for(let i=1;i<coords.length;i++)el('line',{x1:coords[i-1].x,y1:coords[i-1].y,x2:coords[i].x,y2:coords[i].y,stroke:'#70c5d0','stroke-width':2},svg);
  for(const q of coords){
    const point=el('circle',{cx:q.x,cy:q.y,r:2.5,fill:'#d8f2f2'},svg);
    const title=el('title',{},point);title.textContent=`${q.p.observed_at||'Time unavailable'} · ${q.p.value} ${q.p.unit||''}`;
  }
  text('text',s.metric,{x:10,y:14,fill:'#91bac5','font-size':10},svg);text('text',fmt(max),{x:310,y:30,'text-anchor':'end',fill:'#8ea9b2','font-size':9},svg);text('text',fmt(min),{x:310,y:130,'text-anchor':'end',fill:'#8ea9b2','font-size':9},svg);
  $('historyStatus').textContent=`${points.length} observed points · sample order, not elapsed time · ${s.semanticRef||''}`;
}
function renderCorrelations(c){
  const box=$('correlations');if(!box)return;box.replaceChildren();
  const groups=(c?.operationalCorrelations||data.operationalCorrelations||[]).slice(-10).reverse();
  if(!groups.length){box.textContent='No explicit operational correlations supplied.';return}
  for(const g of groups){
    const row=document.createElement('div');row.className='eventRow';
    const contexts=(g.contextRefs||[]).join(', ');
    row.textContent=`${g.correlationId||'UNNAMED'} · ${g.severity||'INFO'} · ${g.eventCount||0} events · ${g.sourceEventCount||0} source / ${g.derivedEventCount||0} derived · ${g.basis||'UNKNOWN BASIS'}${contexts?' · '+contexts:''}`;
    box.append(row)
  }
}
function renderEvents(c){
  const box=$('events');if(!box)return;box.replaceChildren();
  const events=(c?.operationalEvents||data.operationalEvents||[]).slice(-12).reverse();
  if(!events.length){box.textContent='No operational events supplied.';return}
  for(const e of events){
    const row=document.createElement('div');row.className='eventRow';
    const tag=e.derived?'OBSERVED CHANGE':'SOURCE EVENT';
    row.textContent=`${e.observedAt||''} · ${e.severity||'INFO'} · ${e.kind||'EVENT'} · ${tag} · ${e.authority||'UNKNOWN'}${e.detail?' · '+e.detail:''}`;
    box.append(row)
  }
}
function details(){
  const c=data.centres.find(c=>c.id===selected);$('details').replaceChildren();renderSeries(c);renderCorrelations(c);renderEvents(c);
  if(!c){$('details').textContent='Select a centre on the map or table.';return}
  for(const [k,v] of Object.entries(c)){const row=document.createElement('div');const b=document.createElement('b');b.textContent=k+': ';const shown=typeof v==='object'&&v!==null?JSON.stringify(v):String(v);row.append(b,document.createTextNode(shown));$('details').append(row)}
}
function select(id,focusMarker=false){selected=id;render(focusMarker)}
function updateStamp(){$('stamp').textContent=[data.evidence,'Synthetic POSIX clock ['+data.clockLowerPosix+', '+data.clockUpperPosix+']',data.clockAuthorityState].join(' · ')}
function setNotice(){$('notice').textContent='QUALIFICATION FIXTURE — fictional deployment locations and telemetry. Native collector projection; time bounds are synthetic. Gauges represent only the selected centre, never a current estate total.'}

// No previous projection remains visible while a new one is pending or rejected.
function clearProjection(status){
  data=undefined;selected=null;
  for(const id of ['map','cards','centres','dials','bars','series','correlations','events','details'])$(id).replaceChildren();
  $('stamp').textContent='';$('historyStatus').textContent='No current projection.';
  $('notice').textContent='QUALIFICATION FIXTURE — no current projection.';
  $('sourceStatus').textContent=status;$('details').textContent=status;
  for(const id of ['provider','mu','layer','connections'])$(id).disabled=true;
}
async function restore(){
  const revision=++reloadRevision;
  clearProjection('Loading native qualification fixture…');
  try{
    const r=await fetch('./world-noc.json',{cache:'no-store',credentials:'same-origin'});
    if(!r.ok)throw Error('Bundled projection unavailable');
    const next=await r.json();
    if(revision!==reloadRevision)return;
    installProjection(next,'Native qualification fixture');
    for(const id of ['provider','mu','layer','connections'])$(id).disabled=false;
  }catch(e){
    if(revision===reloadRevision)clearProjection('DATA UNAVAILABLE: '+e.message);
  }
}
$('restoreFixture').addEventListener('click',()=>restore());
for(const id of ['provider','mu','layer','connections'])$(id).addEventListener('change',()=>{if(data)render()});
restore();
