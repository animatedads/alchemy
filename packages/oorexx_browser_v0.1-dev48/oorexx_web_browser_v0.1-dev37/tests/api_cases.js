/* One line each: what a page's script sees of addresses, requests, files, storage, timers, its own
   elements and events. Expected answers: api_expected.txt, from jsdom with Node's own fetch classes. */
(function(){var r=[],waits=[];function put(n,v){try{if(v&&typeof v==='object')v=JSON.stringify(v)}catch(e){v='!json'}r.push(n+' => '+String(v).replace(/\n/g,'\\n'))}
function t(n,f){var v;try{v=f()}catch(e){put(n,'!'+(e&&e.name));return}
if(v&&typeof v.then==='function')waits.push(Promise.race([v,new Promise(function(y){setTimeout(function(){y('(never)')},3000)})]).then(function(x){put(n,x)},function(e){put(n,'!!'+(e&&e.name))}));else put(n,v)}
function el(h){var d=document.createElement('div');d.innerHTML=h;document.body.appendChild(d);return d}
// URL
t('URL parts',function(){var u=new URL('https://u:p@ex.com:8443/a/./b/../c?x=1&y=2#z');return [u.href,u.origin,u.host,u.port,u.pathname,u.search,u.hash,u.username,u.password].join()});
t('URL set',function(){var u=new URL('http://a.com/x');u.pathname='y z';u.search='q=é';u.hash='h';u.port='80';u.protocol='https';u.host='b.org:99';return u.href});
t('URL relative',function(){return [new URL('../x','http://a/b/c/d').href,new URL('//h/p','https://a').href,new URL('?q','http://a/b?c').href,new URL('','http://a/b#c').href].join()});
t('URL bad',function(){return new URL('nope')});
t('URL.canParse',function(){return [URL.canParse('x:y'),URL.canParse('nope'),URL.canParse('a','http://b')].join()});
t('URL encode',function(){return new URL('http://EX.com/a b/%7e/"<>?q="a b"#f g').href});
t('URL searchParams live',function(){var u=new URL('http://a/?x=1');u.searchParams.append('y','2 3');u.searchParams.delete('x');return u.href});
t('USP',function(){var p=new URLSearchParams('?a=1&b=2&a=3+4&c=%20');p.set('b','9');p.append('d','&=');p.sort();return p.toString()+p.getAll('a').join('|')+p.has('zz')+p.get('zz')+p.size});
t('USP from',function(){return new URLSearchParams({a:1,b:'x y'})+'/'+new URLSearchParams([['k','v'],['k','w']])+'/'+[...new URLSearchParams('m=1&n=2').keys()]});
t('USP forEach',function(){var o=[];new URLSearchParams('a=1&b=2').forEach(function(v,k){o.push(k+v)});return o.join()});
t('encodeURI',function(){return encodeURIComponent("a b&é/'()*~")+encodeURI('http://x/é?a=b#c d')+decodeURIComponent('%E2%82%AC')});
// Headers Request Response
t('Headers',function(){var h=new Headers({'X-A':'1','content-type':'t/p'});h.append('x-a','2');return [h.get('X-a'),h.has('Content-Type'),h.get('no'),[...h].join('|')].join()});
t('Headers bad',function(){new Headers().set('a b','1')});
t('Response json',function(){return new Response('{"a":[1]}').json().then(function(x){return x.a[0]})});
t('Response bad json',function(){return new Response('x').json()});
t('Response fields',function(){var x=new Response('hi',{status:201,statusText:'Made',headers:{a:'b'}});return [x.ok,x.status,x.statusText,x.headers.get('a'),x.headers.get('content-type'),x.bodyUsed,x.type].join()});
t('Response twice',function(){var x=new Response('hi');return x.text().then(function(){return x.text()})});
t('Response clone',function(){var x=new Response('hi'),y=x.clone();return Promise.all([x.text(),y.text()]).then(function(a){return a.join()})});
t('Response.json',function(){var x=Response.json({a:1},{status:202});return x.text().then(function(s){return s+x.status+x.headers.get('content-type')})});
t('Response.error',function(){var x=Response.error();return x.type+x.status});
t('Response arrayBuffer',function(){return new Response('é').arrayBuffer().then(function(b){return b.byteLength+[...new Uint8Array(b)].join()})});
t('Response blob',function(){return new Response('abc',{headers:{'content-type':'text/x'}}).blob().then(function(b){return b.size+b.type})});
t('Response formData',function(){return new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData().then(function(f){return f.get('b')})});
t('Request',function(){var q=new Request('http://a.test/x',{method:'post',body:'b',headers:{k:'v'}});return q.text().then(function(s){return [q.method,q.url,s,q.headers.get('k'),q.headers.get('content-type')].join()})});
t('Request GET body',function(){new Request('http://a/',{body:'x'})});
t('body reader',function(){var rd=new Response('abc').body.getReader(),o='';return rd.read().then(function f(x){if(x.done)return o;o+=new TextDecoder().decode(x.value);return rd.read().then(f)})});
// Blob File FormData
t('Blob',function(){var b=new Blob(['ab','c',new Uint8Array([100])],{type:'Text/Plain'});return b.slice(1,3).text().then(function(s){return b.size+b.type+s})});
t('Blob stream',function(){return new Response(new Blob(['xy']).stream()).text()});
t('File',function(){var f=new File(['x'],'n.txt',{type:'a/b',lastModified:5});return [f.name,f.size,f.type,f.lastModified,f instanceof Blob].join()});
t('FileReader',function(){return new Promise(function(y){var q=new FileReader();q.onload=function(){y(q.result+q.readyState)};q.readAsText(new Blob(['hé']))})});
t('FileReader dataURL',function(){return new Promise(function(y){var q=new FileReader();q.addEventListener('load',function(){y(q.result)});q.readAsDataURL(new Blob(['abc'],{type:'a/b'}))})});
t('FormData',function(){var f=new FormData();f.append('a','1');f.append('a','2');f.set('b',3);f.delete('zz');return [f.getAll('a').join('|'),f.get('b'),f.has('c'),[...f.entries()].map(function(p){return p.join('=')}).join('&')].join()});
t('FormData blob',function(){var f=new FormData();f.append('u',new Blob(['x']),'n.bin');var v=f.get('u');return v.name+v.size+(v instanceof File)});
t('createObjectURL',function(){return typeof URL.createObjectURL==='function'||'no'});
// Abort
t('Abort',function(){var a=new AbortController(),o=[];a.signal.addEventListener('abort',function(){o.push('e')});a.signal.onabort=function(){o.push('p')};a.abort('why');a.abort();return o.join()+a.signal.aborted+a.signal.reason});
t('Abort reason',function(){var a=new AbortController();a.abort();return a.signal.reason.name});
t('throwIfAborted',function(){AbortSignal.abort().throwIfAborted()});
t('AbortSignal.any',function(){var a=new AbortController(),s=AbortSignal.any([a.signal]);a.abort(1);return s.aborted});
t('AbortSignal.timeout',function(){return new Promise(function(y){var s=AbortSignal.timeout(10);s.onabort=function(){y(s.reason.name)}})});
// Storage
t('storage basics',function(){localStorage.clear();localStorage.setItem('a',1);localStorage.b=2;localStorage['c d']='3';var o=[localStorage.length,localStorage.getItem('b'),localStorage.a,localStorage.zz,localStorage.getItem('zz'),Object.keys(localStorage).sort().join('|'),'a' in localStorage];delete localStorage.a;o.push(localStorage.getItem('a'));localStorage.removeItem('b');o.push(localStorage.length,localStorage.key(0),localStorage.key(5));localStorage.clear();return o.join()});
t('storage apart',function(){sessionStorage.setItem('q','1');var v=localStorage.getItem('q');sessionStorage.clear();return String(v)});
t('storage json',function(){localStorage.setItem('j',JSON.stringify({a:[1,null]}));var v=JSON.parse(localStorage.getItem('j'));localStorage.clear();return v});
t('storage object',function(){localStorage.setItem('o',{});var v=localStorage.getItem('o');localStorage.clear();return v+(localStorage instanceof Storage)});
t('cookie',function(){document.cookie='k1=v1; path=/';document.cookie='k2=v 2';document.cookie='k1=; expires=Thu, 01 Jan 1970 00:00:00 GMT';return document.cookie});
// timers and order
t('order',function(){var o=[];return new Promise(function(y){setTimeout(function(){o.push('t0')},0);setTimeout(function(){o.push('t5');y(o.join())},5);queueMicrotask(function(){o.push('m')});Promise.resolve().then(function(){o.push('p')});o.push('s')})});
t('clearTimeout',function(){return new Promise(function(y){var n=0,h=setTimeout(function(){n++},1);clearTimeout(h);setTimeout(function(){y(n)},15)})});
t('interval',function(){return new Promise(function(y){var n=0,h=setInterval(function(){if(++n===3){clearInterval(h);setTimeout(function(){y(n)},15)}},2)})});
t('timeout args',function(){return new Promise(function(y){setTimeout(function(a,b){y(a+b)},1,'x','y')})});
t('timeout string',function(){return new Promise(function(y){window.yy=y;setTimeout('yy(7)',1)})});
t('timer id',function(){var a=setTimeout(function(){},1);return typeof a+(a>0)});
t('rAF',function(){return new Promise(function(y){requestAnimationFrame(function(x){y(typeof x)})})});
t('async await',function(){return (async function(){var o=[];for(const x of [1,2]){await null;o.push(x)}try{await Promise.reject(new TypeError('q'))}catch(e){o.push(e.name)}finally{o.push('f')}return o.join()})()});
t('allSettled',function(){return Promise.allSettled([1,Promise.reject(2)]).then(function(a){return a.map(function(x){return x.status+(x.value||x.reason)}).join()})});
t('structuredClone',function(){var a={d:new Date(0),m:new Map([[1,{x:1}]]),s:new Set([2]),n:[1,,3]};a.self=a;var b=structuredClone(a);return [b.self===b,b.d.getTime(),b.m.get(1).x,b.s.has(2),b.n.length].join()});
t('structuredClone fn',function(){structuredClone(function(){})});
t('postMessage',function(){return new Promise(function(y){window.addEventListener('message',function f(e){window.removeEventListener('message',f);y(e.data.a+String(e.origin!==undefined))});window.postMessage({a:1},'*')})});
t('MessageChannel',function(){return new Promise(function(y){var c=new MessageChannel();c.port1.onmessage=function(e){y(e.data)};c.port2.postMessage('hi')})});
t('error event',function(){return new Promise(function(y){window.addEventListener('error',function f(e){window.removeEventListener('error',f);e.preventDefault();y(e.message+(e.error&&e.error.name))});setTimeout(function(){throw new RangeError('boo')},1)})});
t('rejection event',function(){return new Promise(function(y){window.addEventListener('unhandledrejection',function f(e){e.preventDefault();y('r'+e.reason)});Promise.reject(5);setTimeout(function(){y('none')},60)})});
// text
t('TextEncoder',function(){return [...new TextEncoder().encode('é€😀')].join()+new TextDecoder().decode(new Uint8Array([195,169]))});
t('atob btoa',function(){return btoa('héy')+atob('aGk=')+atob(' aG k ')});
t('btoa bad',function(){btoa('€')});
t('atob bad',function(){atob('*')});
t('crypto',function(){var a=crypto.getRandomValues(new Uint8Array(4));return a.length+String(/^[0-9a-f-]{36}$/.test(crypto.randomUUID()))});
t('Intl date',function(){return new Intl.DateTimeFormat('en-GB',{timeZone:'UTC',year:'numeric',month:'long',day:'numeric'}).format(new Date(0))});
t('Intl number',function(){return new Intl.NumberFormat('en-US',{style:'currency',currency:'USD'}).format(1234.5)+(1234567.891).toLocaleString('en-US')+new Intl.NumberFormat('en',{notation:'compact'}).format(12345)});
t('Intl plural',function(){return new Intl.PluralRules('en').select(1)+new Intl.PluralRules('en',{type:'ordinal'}).select(2)});
t('Intl relative',function(){return new Intl.RelativeTimeFormat('en',{numeric:'auto'}).format(-1,'day')+new Intl.RelativeTimeFormat('en').format(3,'hour')});
t('Intl list',function(){return new Intl.ListFormat('en').format(['a','b','c'])});
t('localeCompare',function(){return ['é','z','a','E'].sort(function(a,b){return a.localeCompare(b)}).join()+'a10'.localeCompare('a2',undefined,{numeric:true})});
t('toLocaleDateString',function(){return new Date(Date.UTC(2026,0,5,13,4)).toLocaleDateString('en-GB',{timeZone:'UTC'})+new Date(Date.UTC(2026,0,5,13,4)).toLocaleTimeString('en-US',{timeZone:'UTC'})});
// custom elements
t('custom life',function(){var o=[];customElements.define('x-life',class extends HTMLElement{static get observedAttributes(){return ['a']}constructor(){super();o.push('c')}connectedCallback(){o.push('in')}disconnectedCallback(){o.push('out')}attributeChangedCallback(n,x,y){o.push(n+x+y)}adoptedCallback(){o.push('ad')}});var e=document.createElement('x-life');e.setAttribute('a','1');e.setAttribute('b','1');document.body.appendChild(e);e.remove();document.body.appendChild(e);e.removeAttribute('a');return o.join()});
t('custom upgrade',function(){var d=el('<x-up a=1></x-up>'),e=d.firstChild,o=[e.constructor===HTMLElement];customElements.define('x-up',class extends HTMLElement{connectedCallback(){this.textContent='up'}get v(){return 5}});o.push(e.v,e.textContent,customElements.get('x-up')===e.constructor,customElements.get('x-no'));return o.join()});
t('custom innerHTML',function(){var d=el('<x-up></x-up>');return d.innerHTML});
t('whenDefined',function(){var p=customElements.whenDefined('x-late');setTimeout(function(){customElements.define('x-late',class extends HTMLElement{})},5);return p.then(function(c){return typeof c})});
t('custom bad name',function(){customElements.define('nodash',class extends HTMLElement{})});
t('custom twice',function(){customElements.define('x-up',class extends HTMLElement{})});
t('shadow',function(){var d=el('<p>l</p>'),s=d.attachShadow({mode:'open'});s.innerHTML='<b><slot></slot></b>';return [d.shadowRoot===s,s.host===d,s.querySelector('b')!==null,document.querySelector('b slot'),s.querySelector('slot').assignedNodes().length,d.textContent].join()});
t('shadow closed',function(){var d=el(''),s=d.attachShadow({mode:'closed'});return d.shadowRoot+s.mode});
t('shadow event',function(){var d=el(''),s=d.attachShadow({mode:'open'});s.innerHTML='<i></i>';var o=[];d.addEventListener('k',function(e){o.push(e.target===d)});s.firstChild.dispatchEvent(new CustomEvent('k',{bubbles:true,composed:true}));s.firstChild.dispatchEvent(new CustomEvent('k',{bubbles:true}));return o.join()});
// styles
t('computed',function(){var d=el('<style>.cc{color:red;display:flex;margin:1px 2px}</style><p class=cc style="top:3px">x</p>'),c=getComputedStyle(d.lastChild);return [c.color,c.display,c.getPropertyValue('display'),c.marginLeft,c.top].join()});
t('computed inherit',function(){var d=el('<div style="color:blue;visibility:hidden"><b>x</b></div>');var c=getComputedStyle(d.querySelector('b'));return [c.color,c.visibility,c.display].join()});
t('computed var',function(){var d=el('<div style="--q: 5px"><b>x</b></div>');return getComputedStyle(d.firstChild).getPropertyValue('--q').trim()});
t('matchMedia',function(){var m=matchMedia('(min-width: 1px)');return typeof m.matches+m.media});
// misc
t('XHR fields',function(){var x=new XMLHttpRequest();return [x.readyState,x.status,x.responseText,XMLHttpRequest.DONE,typeof x.upload].join()});
t('EventTarget',function(){var e=new EventTarget(),n=0;e.addEventListener('q',function(){n++},{once:true});e.dispatchEvent(new Event('q'));e.dispatchEvent(new Event('q'));return n});
t('EventTarget subclass',function(){class A extends EventTarget{go(){return this.dispatchEvent(new CustomEvent('z',{detail:3}))}}var a=new A(),o;a.addEventListener('z',function(e){o=e.detail+String(e.target===a)});a.go();return o});
t('performance',function(){performance.mark('a');performance.mark('b');var m=performance.measure('m','a','b');return [typeof performance.now(),performance.getEntriesByName('a').length,typeof performance.timeOrigin].join()});
t('navigator',function(){return [typeof navigator.userAgent,navigator.onLine,typeof navigator.language,navigator.languages.length>0,typeof navigator.sendBeacon,typeof navigator.hardwareConcurrency,typeof navigator.platform].join()});
t('console',function(){return ['log','warn','error','info','debug','table','group','groupEnd','time','timeEnd','trace','assert','count','dir'].filter(function(k){return typeof console[k]!=='function'}).join()+'.'});
t('WeakRef',function(){var o={};return new WeakRef(o).deref()===o&&typeof FinalizationRegistry});
t('getSelection',function(){var s=getSelection(),d=el('<b>abc</b>'),g=document.createRange();g.selectNodeContents(d.firstChild);s.removeAllRanges();s.addRange(g);return s.toString()+s.rangeCount+s.isCollapsed+s.anchorNode.nodeName});
t('select all',function(){var d=el('<b>xyz</b>');getSelection().selectAllChildren(d);return getSelection().toString()+getSelection().getRangeAt(0).startContainer.nodeName});
t('execCommand',function(){return typeof document.execCommand});
t('elementFromPoint',function(){return typeof document.elementFromPoint});
t('window kinds',function(){return ['Node','Element','HTMLElement','Document','Window','Event','CustomEvent','MouseEvent','KeyboardEvent','InputEvent','FocusEvent','UIEvent','WheelEvent','TouchEvent','ErrorEvent','MessageEvent','HashChangeEvent','PopStateEvent','ProgressEvent','StorageEvent','PageTransitionEvent','AnimationEvent','TransitionEvent','SubmitEvent','CompositionEvent','PromiseRejectionEvent','CloseEvent','Location','History','Navigator','Screen','Storage','DOMRect','DOMStringMap','CharacterData','Comment','ShadowRoot','Selection','NodeFilter','TreeWalker','NodeIterator','HTMLMediaElement','SVGElement','SVGSVGElement','HTMLUnknownElement','ValidityState','HTMLFormControlsCollection','RadioNodeList','HTMLOptionsCollection','FileList','Audio','Image','Option','XMLDocument','CSSStyleSheet','WebSocket','Worker'].filter(function(k){return typeof window[k]==='undefined'}).join()+'.'});
t('event classes',function(){return [new KeyboardEvent('a',{key:'k',code:'KeyK',ctrlKey:true}).ctrlKey,new WheelEvent('w',{deltaY:3}).deltaY,new MessageEvent('m',{data:1}).data,new StorageEvent('s',{key:'k'}).key,new PopStateEvent('p',{state:{a:1}}).state.a,new SubmitEvent('s').submitter,new ErrorEvent('e',{message:'m'}).message,new ProgressEvent('p',{loaded:2}).loaded].join()});
t('legacy events',function(){var e=document.createEvent('MouseEvents');e.initMouseEvent('click',true,true,window,0,0,0,0,0,true,false,false,false,0,null);var k=document.createEvent('CustomEvent');k.initCustomEvent('q',true,true,{z:1});return [e.ctrlKey,e.type,k.detail.z].join()});
t('Proxy Reflect',function(){var o=[],p=new Proxy({a:1},{get:function(x,k,c){o.push(String(k));return Reflect.get(x,k,c)},has:function(){return true}});return p.a+('zz' in p)+o.join()});
t('regex',function(){return 'a1b22'.replace(/(?<n>\d+)/g,'[$<n>]')+[...'x1y2'.matchAll(/[a-z](\d)/g)].map(function(m){return m[1]}).join()+/(?<=\$)\d+/.exec('a$42')[0]+/\p{Lu}/u.test('É')+'a.b'.split(/(\.)/).length});
t('array news',function(){return [[1,2,3].at(-1),[3,1,2].toSorted().join(''),[1,[2,[3]]].flat(Infinity).length,Object.groupBy([1,2,3],function(x){return x%2?'o':'e'}).o.length,[1,2,3].findLast(function(x){return x<3}),[1,2].with(0,9).join(''),Array.from({length:2},function(_,i){return i}).join('')].join()});
t('string news',function(){return ['abc'.at(-1),'aXbX'.replaceAll('X','-'),'5'.padStart(3,'0'),' x '.trimEnd().length,'a\u0301'.normalize().length,'ab'.isWellFormed()].join()});
t('date parse',function(){return [Date.parse('2026-01-05'),Date.parse('2026-01-05T10:00:00Z'),Date.parse('Mon, 05 Jan 2026 10:00:00 GMT'),Date.parse('Jan 5, 2026 UTC'),isNaN(Date.parse('zz'))].join()});
t('generator',function(){function* g(){var x=yield 1;yield x*2}var i=g();return i.next().value+','+i.next(4).value+i.next().done});
t('class fields',function(){class A{#p=1;static s=2;q=this.#p+1;get p(){return this.#p}static{A.z=3}#m(){return 4}m(){return this.#m()+(#p in this)}}var a=new A();return [a.p,A.s,a.q,A.z,a.m()].join()});
t('tagged',function(){function f(s,...v){return s.raw.join('|')+v.join()}return f`a\n${1}b${2}`});
t('labels',function(){var n=0;o:for(var i=0;i<3;i++)for(var j=0;j<3;j++){if(j==1)continue o;if(i==2)break o;n++}return n});
t('bigint',function(){return (2n**70n).toString()+typeof 1n+BigInt.asUintN(8,257n)});
t('typed',function(){var b=new ArrayBuffer(8),v=new DataView(b);v.setFloat32(0,1.5);v.setInt16(4,-2,true);return [...new Uint8Array(b)].join()+new Uint8ClampedArray([300,-5]).join()+Float64Array.from([1,2]).map(function(x){return x*2}).join()});
setTimeout(function(){Promise.all(waits).then(function(){document.body.setAttribute('data-out',r.join('\n'))})},30)})()
