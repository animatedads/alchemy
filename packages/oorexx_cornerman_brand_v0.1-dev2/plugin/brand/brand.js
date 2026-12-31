/* Brand, the page.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 29 December 2026.
   One way out: tool(name, arguments), the same tools that an LLM calls.  In Cornerman it is a message to the page around this one; on a person's own computer it is the program that serves the page.
   Everything that comes from a brand is put in as text, never as HTML. */
'use strict';
const $=i=>document.getElementById(i),framed=parent!==window,key=location.hash.slice(1);
const waits=new Map();let calls=0,book=null;
addEventListener('message',e=>{if(e.source!==parent)return;const w=waits.get(e.data?.id);if(w){waits.delete(e.data.id);w(e.data)}});
const ask=(method,params)=>new Promise(done=>{const id=++calls;waits.set(id,done);parent.postMessage({jsonrpc:'2.0',id,method,params},'*')});
async function post(path,a){let r;try{r=await fetch(path,{method:'POST',headers:{'X-Brand-Key':key,'Content-Type':'application/json'},body:JSON.stringify(a||{})})}catch{throw Error('The brand program does not answer. Is brand_page still running?')}
  if(!r.ok)throw Error(await r.text());const j=await r.json();if(!j.ok){const e=Error(j.error.detail);e.code=j.error.code;throw e}return j.result}
async function tool(name,a){
  if(!framed)return post('call/'+name,a);
  const m=await ask('tools/call',{name:'brand.'+name,arguments:a||{}});if(m.error)throw Error(m.error.message);const s=m.result.structuredContent;if(m.result.isError){const e=Error(s.detail);e.code=s.code;throw e}return s}
function h(tag,o,...kids){const e=document.createElement(tag);for(const k in o||{}){if(k==='on')e.onclick=o.on;else if(k in e&&k!=='list')e[k]=o[k];else e.setAttribute(k,o[k])}e.append(...kids.flat().filter(k=>k!=null&&k!==false));return e}
const say=t=>{$('msg').hidden=!t;$('msg').replaceChildren(...(t?[h('span',{textContent:t}),h('button',{textContent:'Close',on:()=>say('')})]:[]))};
const guard=f=>async(...a)=>{say('');try{return await f(...a)}catch(e){say(e.message)}};
const B=()=>({brand:book.id});
/* a small form in a box: fields are [key, label, value, kind]; kind: area, or a list of choices */
function form(title,fields,done,note){
  const box=$('box'),ins={};box.replaceChildren(h('h2',{textContent:title}),note&&h('p',{className:'soft',textContent:note}),
    fields.map(([k,label,v,kind])=>{const i=Array.isArray(kind)?h('select',{},kind.map(c=>h('option',{value:c,textContent:c,selected:c===v}))):kind==='area'?h('textarea',{rows:5,value:v||''}):h('input',{value:v||''});ins[k]=i;return h('label',{},label,i)}),
    h('div',{className:'acts'},h('button',{textContent:'Cancel',on:()=>box.close()}),h('button',{className:'go',textContent:'Save',on:guard(async()=>{const a={};for(const k in ins)a[k]=ins[k].value;box.close();await done(a)})})));
  box.showModal()}
const show=b=>{book=b;draw()};
const change=(name,a)=>guard(async()=>show(await tool(name,{...B(),...a})))();
async function load(id){const l=(await tool('list')).brands;$('pick').replaceChildren(...l.map(b=>h('option',{value:b.id,textContent:b.name})));
  $('empty').hidden=l.length>0;$('main').hidden=!l.length;$('del').hidden=!l.length;if(!l.length){book=null;$('rev').textContent='';return}
  id=id&&l.some(b=>b.id===id)?id:l[0].id;$('pick').value=id;show(await tool('read',{brand:id}))}
function draw(){
  $('rev').textContent='revision '+book.revision;
  const line=(label,field,v,big)=>h('div',{},h('h3',{},label,' ',h('button',{className:'link',textContent:'Change',on:()=>form(label,[['value',label,v,field==='name'?'':'area']],a=>change('set',{field,value:a.value}))})),h('div',{className:big||'',textContent:v||'Not said yet.'}));
  const group=(rule,title)=>{const w=book.words.filter(x=>x.rule===rule);return[h('h3',{textContent:title}),h('div',{},w.length?w.map(x=>h('span',{className:'chip '+rule},x.word+(x.instead?' → '+x.instead:''),h('button',{title:'Remove','aria-label':'Remove '+x.word,textContent:'×',on:()=>change('word',{word:x.word,rule:'remove'})}))):h('span',{className:'soft',textContent:'None.'}))]};
  const w=h('input',{placeholder:'a word','aria-label':'A word'}),r=h('select',{'aria-label':'Rule'},['never','instead','watch'].map(c=>h('option',{textContent:c}))),i=h('input',{placeholder:'the better word','aria-label':'The better word',hidden:true});r.onchange=()=>i.hidden=r.value!=='instead';
  const cn=h('input',{placeholder:'sms','aria-label':'Channel'}),cm=h('input',{placeholder:'160',inputMode:'numeric','aria-label':'Characters at most'}),cu=h('input',{placeholder:'a line that must be there','aria-label':'A line that must be there'});
  $('voice').replaceChildren(line('Name','name',book.name,'name'),line('Promise','promise',book.promise,'promise'),line('Audience','audience',book.audience),
    line('Tone','tone',book.tone.join(', ')),...group('never','Never say'),...group('instead','Say instead'),...group('watch','Only with a claim'),
    h('div',{className:'add'},w,r,i,h('button',{textContent:'Add',on:()=>change('word',{word:w.value,rule:r.value,instead:i.value})})),
    h('h3',{textContent:'Channels'}),h('div',{},book.channels.length?book.channels.map(c=>h('span',{className:'chip'},c.name+(c.most>0?' · '+c.most:'')+(c.must?' · “'+c.must+'”':''),h('button',{title:'Remove','aria-label':'Remove '+c.name,textContent:'×',on:()=>change('channel',{name:c.name,most:0,must:''})}))):h('span',{className:'soft',textContent:'None: no limits.'})),
    h('div',{className:'add'},cn,cm,h('button',{textContent:'Add',on:()=>change('channel',{name:cn.value,most:+cm.value||0,must:cu.value})})),h('div',{className:'add'},cu));
  $('problems').replaceChildren(...book.problems.map(p=>h('p',{textContent:p})));
  $('claims').replaceChildren(...(book.claims.length?book.claims.map(claim):[h('p',{className:'soft',textContent:'No claim yet. Without claims a text may promise nothing.'})]));
  $('stories').replaceChildren(...(book.stories.length?book.stories.map(story):[h('p',{className:'soft',textContent:'No story yet. A story says what to tell on an occasion, point by point.'})]));
  const keep=$('occ').value,kc=$('chan').value;$('occ').replaceChildren(...book.occasions.map(o=>h('option',{textContent:o})));if(book.occasions.includes(keep))$('occ').value=keep;
  $('chan').replaceChildren(h('option',{value:'',textContent:'any'}),...book.channels.map(c=>h('option',{textContent:c.name})));$('chan').value=book.channels.some(c=>c.name===kc)?kc:''}
const claimForm=c=>form(c?'Change claim '+c.id:'Propose a claim',[['text','What may be said',c?.text],['evidence','How we know that it is true',c?.evidence,'area'],['marks','The words by which a text says it, with commas',c?c.marks.join(', '):''],['until','True until (a day such as 2027-06-30), or empty',c?.until],['places','Only for these countries and channels, or empty',c?.places]],a=>change('claim',{...a,id:c?c.id:''}),'A new or changed claim is a draft until a person says yes.');
function claim(c){return h('div',{className:'card claim'},h('span',{className:'badge '+c.state,textContent:c.state}),' ',h('span',{className:'soft',textContent:c.id+' · '+c.now}),h('p',{className:'text',textContent:c.text}),
  h('p',{className:'soft',textContent:c.evidence?'Evidence: '+c.evidence:'No evidence given.'}),h('div',{},c.marks.map(m=>h('span',{className:'chip',textContent:m})),c.until&&h('span',{className:'chip',textContent:'until '+c.until})),
  h('div',{className:'acts'},h('button',{textContent:'Change',on:()=>claimForm(c)}),c.state!=='WITHDRAWN'&&h('button',{className:'red',textContent:'Withdraw',on:()=>change('claim',{id:c.id,withdraw:true})}),
    c.state!=='APPROVED'&&(framed?h('span',{className:'soft',textContent:c.state==='DRAFT'?'Say yes or no on the Approvals page of Cornerman.':''}):[h('button',{className:'go',textContent:'Yes, we may say this',on:()=>decide(c,'yes')}),c.state==='DRAFT'&&h('button',{textContent:'No',on:()=>decide(c,'no')})])))}
const decide=(c,answer)=>guard(async()=>{await post('person/answer',{id:book.id+':'+c.id,answer});show(await tool('read',B()))})();
const storyForm=s=>form(s?'Change story '+s.id:'Write a story',[['occasion','When is it told? (such as late delivery)',s?.occasion],['title','A name for it',s?.title],['beats','The points in their order, one a line',s?s.beats.join('\n'):'','area'],['claims','The claims it rests on, such as c1, c2',s?s.claims.join(', '):''],['ask','What the reader is asked to do',s?.ask],['channel','Only for this channel, or empty',s?.channel],['country','Only for this country, or empty',s?.country],['language','Only for this language, or empty',s?.language]],a=>change('story',{...a,id:s?s.id:''}),'Beats are points to make, not the finished text. The LLM writes the text.');
function story(s){const out=h('p',{className:'soft'});return h('div',{className:'card story'},h('span',{className:'chip occ',textContent:s.occasion}),[s.channel,s.country,s.language].filter(x=>x).map(x=>h('span',{className:'chip',textContent:'only '+x})),' ',h('span',{className:'soft',textContent:s.id}),
  h('p',{className:'title',textContent:s.title||'(no name)'}),h('ol',{},s.beats.map(b=>h('li',{textContent:b}))),s.ask&&h('p',{},h('span',{className:'soft',textContent:'Asks: '}),s.ask),s.claims.length>0&&h('p',{className:'soft',textContent:'Rests on '+s.claims.join(', ')}),
  h('div',{className:'acts'},h('button',{textContent:'Change',on:()=>storyForm(s)}),h('button',{className:'red',textContent:'Remove',on:()=>change('story',{id:s.id,beats:''})}),h('span',{className:'grow'}),
    h('button',{className:'link',textContent:'It worked',on:guard(async()=>{await tool('told',{...B(),story:s.id,worked:true});await eff()})}),h('button',{className:'link',textContent:'It did not',on:guard(async()=>{await tool('told',{...B(),story:s.id,worked:false});await eff()})}),h('button',{className:'link',textContent:'What do the tellings say?',on:guard(()=>eff())})),out);
  async function eff(){const e=await tool('effect',{...B(),story:s.id});out.textContent=`Told ${e.told} times, worked ${e.yes}${e.rate?' ('+e.rate+')':''}; the other stories of this occasion: ${e.others.told} times${e.others.rate?', '+e.others.rate:''}. ${e.read}`}}
const where=()=>({channel:$('chan').value,country:$('country').value.trim()});
$('brief').onclick=guard(async()=>{$('briefOut').replaceChildren();let b;try{b=await tool('brief',{...B(),occasion:$('occ').value,...where()})}catch(e){$('briefOut').replaceChildren(h('div',{className:'packet no',textContent:e.message}));return}
  $('briefOut').replaceChildren(h('div',{className:'packet'},h('p',{},h('b',{textContent:b.story.title||b.story.id}),h('span',{className:'soft',textContent:'  story '+b.story.id+' · revision '+b.revision})),h('ol',{},b.story.beats.map(x=>h('li',{textContent:x}))),b.story.ask&&h('p',{},h('span',{className:'soft',textContent:'Ask: '}),b.story.ask),
    h('h3',{textContent:'May say'}),b.claims.length?h('ul',{className:'find'},b.claims.map(c=>h('li',{textContent:c.text}))):h('p',{className:'soft',textContent:'No claim. The text may promise nothing.'}),
    b.doNotSay.length>0&&[h('h3',{textContent:'Do not say'}),h('ul',{className:'find'},b.doNotSay.map(c=>h('li',{},c.text,h('span',{className:'soft',textContent:' — '+c.why}))))],
    h('h3',{textContent:'Voice'}),h('p',{textContent:[b.tone.join(', '),b.never.length?'never: '+b.never.join(', '):'',...b.say.map(x=>x.say+', not '+x.not)].filter(x=>x).join(' · ')||'Nothing said about the voice yet.'}),
    b.limits.most>0||b.limits.must?h('p',{className:'soft',textContent:'On '+b.limits.channel+': '+(b.limits.most>0?'at most '+b.limits.most+' characters. ':'')+(b.limits.must?'Must have: “'+b.limits.must+'”':'')}):b.limits.note?h('p',{className:'soft',textContent:b.limits.note}):null))});
$('check').onclick=guard(async()=>{const text=$('text').value;if(!text.trim()){say('Write or paste a text first.');return}const r=await tool('check',{...B(),text,...where()});
  const cs=Array.from(text),parts=[];let at=0;for(const f of r.findings.filter(f=>f.at>0)){if(f.at-1<at)continue;parts.push(cs.slice(at,f.at-1).join(''),h('mark',{title:f.about,textContent:cs.slice(f.at-1,f.at-1+f.long).join('')}));at=f.at-1+f.long}parts.push(cs.slice(at).join(''));
  $('checkOut').replaceChildren(h('p',{},h('span',{className:'badge '+(r.in?'IN':'OUT'),textContent:r.in?'OURS':'NOT YET'}),h('span',{className:'soft',textContent:'  '+r.characters+' characters · revision '+r.revision})),
    !r.in&&h('div',{className:'marked'},parts),!r.in&&h('ul',{className:'find'},r.findings.map(f=>h('li',{},f.quote&&h('b',{textContent:'“'+f.quote+'” '}),f.about))),h('p',{className:'soft',textContent:r.where+' '+r.note}))});
$('pick').onchange=guard(()=>load($('pick').value));
const begin=()=>form('Begin a brand',[['name','Its name',''],['promise','What it promises, in one sentence','','area']],guard(async a=>load((await tool('open',a)).id)));
$('new').onclick=$('first').onclick=begin;$('example').onclick=$('firstEx').onclick=guard(async()=>load((await tool('open',{from:'bikes'})).id));
$('addClaim').onclick=()=>claimForm();$('addStory').onclick=()=>storyForm();
$('del').onclick=()=>{const box=$('box');box.replaceChildren(h('h2',{textContent:'Delete '+book.name+'?'}),h('p',{textContent:'The book, its claims, its stories and what was counted are gone for good.'}),h('div',{className:'acts'},h('button',{textContent:'Keep it',on:()=>box.close()}),h('button',{className:'red',textContent:'Delete',on:guard(async()=>{box.close();await tool('delete',B());await load()})})));box.showModal()};
guard(load)();
