/* Rexxmas Round 7 suite: streams, Blob/File/FormData multipart,
   Response/Request body, MessageChannel/BroadcastChannel, Intl
   extras, language leftovers, Temporal-lite, URLPattern.
   Assertions are fatal (raise). Async assertions rely on runSafe
   draining the event loop before globalThis.out is checked.
   Run from package root:
     REXX_PATH=src rexx tests/test_round7_platform.rex */
signal on syntax name testFailed
numeric digits 17
engine = .Rexxmas~new
.R7State~setup(engine)
engine~registerFetcher(.R7Fetcher~new)

call section "globals present"
call check "typeof ReadableStream", "function"
call check "typeof WritableStream", "function"
call check "typeof TransformStream", "function"
call check "typeof TextEncoderStream", "function"
call check "typeof TextDecoderStream", "function"
call check "typeof ReadableStreamDefaultReader", "function"
call check "typeof WritableStreamDefaultWriter", "function"
call check "typeof Blob", "function"
call check "typeof File", "function"
call check "typeof MessageChannel", "function"
call check "typeof MessagePort", "function"
call check "typeof BroadcastChannel", "function"
call check "typeof MessageEvent", "function"
call check "typeof URLPattern", "function"
call check "typeof Temporal", "object"
call check "typeof Temporal.PlainDate", "function"
call check "typeof Temporal.PlainTime", "function"
call check "typeof Temporal.PlainDateTime", "function"
call check "typeof Temporal.Duration", "function"
call check "typeof Iterator", "function"
call check "typeof AggregateError", "function"
call check "typeof Symbol.dispose", "symbol"
call check "typeof Symbol.asyncDispose", "symbol"
call check "ReadableStream.prototype[Symbol.toStringTag]", "ReadableStream"
call check "Object.prototype.toString.call(new Blob([]))", "[object Blob]"
call check "typeof Intl.Collator", "function"
call check "typeof Intl.PluralRules", "function"
call check "typeof Intl.RelativeTimeFormat", "function"
call check "typeof Intl.ListFormat", "function"
call check "typeof Intl.DisplayNames", "function"

call section "install is idempotent"
.JSRound7~install(engine~interpreter)
call check "typeof ReadableStream", "function"
call checkRun "globalThis.out=''; fetch('https://example.com/echo', {method:'POST', body:'still-once'}).then(r=>r.text()).then(t=>{globalThis.out=t;}); 0", "0"
call check "globalThis.out.indexOf('still-once') >= 0", "true"

call section "ReadableStream start/enqueue/close"
call checkRun "globalThis.out=''; (async()=>{ const rs=new ReadableStream({start(c){c.enqueue('a');c.enqueue('b');c.close();}}); const r=rs.getReader(); const out=[]; for(;;){ const step=await r.read(); if(step.done) break; out.push(step.value); } globalThis.out=out.join(',')+':'+rs.locked; })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "a,b:true"
call checkRun "globalThis.out=''; (async()=>{ let n=0; const rs=new ReadableStream({pull(c){ n++; if(n<=3) c.enqueue(n); else c.close(); }}); const out=[]; for await (const v of rs) out.push(v); globalThis.out=out.join(','); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "1,2,3"
call checkThrows "const rs=new ReadableStream(); const r=rs.getReader(); rs.getReader()", "TypeError"
call checkRun "globalThis.out=''; (async()=>{ const rs=new ReadableStream({start(c){c.enqueue(1);}}); const r=rs.getReader(); await r.read(); r.releaseLock(); globalThis.out='locked='+rs.locked; const r2=rs.getReader(); globalThis.out+=' relocked='+rs.locked; })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "locked=false relocked=true"
call checkRun "globalThis.out=''; (async()=>{ let cancelled=''; const rs=new ReadableStream({pull(c){}, cancel(reason){ cancelled=reason; }}); await rs.cancel('bye'); globalThis.out='cancelled='+cancelled; })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "cancelled=bye"
call checkRun "globalThis.out=''; (async()=>{ const rs=new ReadableStream({start(c){c.error(new Error('boom'));}}); const r=rs.getReader(); try{ await r.read(); globalThis.out='no-throw'; }catch(e){ globalThis.out='caught:'+e.message; } })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "caught:boom"
call checkRun "globalThis.out=''; (async()=>{ const rs=ReadableStream.from([10,20,30]); const out=[]; for await (const v of rs) out.push(v); globalThis.out=out.join('+'); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "10+20+30"
call checkRun "globalThis.out=''; (async()=>{ const rs=new ReadableStream({start(c){c.enqueue('x');c.enqueue('y');c.close();}}); const pair=rs.tee(); const readAll=async s=>{ const out=[]; for await (const v of s) out.push(v); return out.join(''); }; globalThis.out=(await readAll(pair[0]))+'/'+(await readAll(pair[1])); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "xy/xy"

call section "WritableStream sink/write/close/abort/ready"
call checkRun "globalThis.out=''; (async()=>{ const seen=[]; const ws=new WritableStream({write(chunk){seen.push(chunk);}, close(){seen.push('closed');}}); const w=ws.getWriter(); await w.ready; await w.write('a'); await w.write('b'); await w.close(); await w.closed; globalThis.out=seen.join(',')+':locked='+ws.locked; })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "a,b,closed:locked=true"
call checkRun "globalThis.out=''; (async()=>{ let aborted=''; const ws=new WritableStream({write(c){}, abort(reason){aborted=reason;}}); const w=ws.getWriter(); const closedCheck=w.closed.then(()=> 'resolved', e=>'rejected:'+e); await w.abort('stop'); globalThis.out='aborted='+aborted+' closed='+(await closedCheck); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "aborted=stop closed=rejected:stop"
call checkRun "globalThis.out=''; (async()=>{ const ws=new WritableStream({write(c){ return new Promise(res=>setTimeout(res,5)); }}, {highWaterMark:1}); const w=ws.getWriter(); const p1=w.write('a'); const desired=w.desiredSize; await p1; globalThis.out='desiredWhileWriting='+desired+' after='+w.desiredSize; await w.close(); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "desiredWhileWriting=0 after=1"
call checkThrows "const ws=new WritableStream(); const w=ws.getWriter(); ws.getWriter()", "TypeError"

call section "TransformStream and text streams"
call checkRun "globalThis.out=''; (async()=>{ const ts=new TransformStream({transform(chunk,c){c.enqueue(chunk.toUpperCase());}, flush(c){c.enqueue('!');}}); const writer=ts.writable.getWriter(); const out=[]; const reading=(async()=>{ for await (const v of ts.readable) out.push(v); })(); await writer.write('a'); await writer.write('b'); await writer.close(); await reading; globalThis.out=out.join(''); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "AB!"
call checkRun "globalThis.out=''; (async()=>{ const source=ReadableStream.from(['hi','yo']); const piped=source.pipeThrough(new TransformStream({transform(chunk,c){c.enqueue(chunk+'-');}})); const out=[]; for await (const v of piped) out.push(v); globalThis.out=out.join(''); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "hi-yo-"
call checkRun "globalThis.out=''; (async()=>{ const seen=[]; await ReadableStream.from([1,2]).pipeTo(new WritableStream({write(c){seen.push(c);}})); globalThis.out=seen.join(','); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "1,2"
call checkRun "globalThis.out=''; (async()=>{ const ts=new TextEncoderStream(); const writer=ts.writable.getWriter(); const out=[]; const reading=(async()=>{ for await (const v of ts.readable) out.push([...v].join('.')); })(); await writer.write('hi'); await writer.close(); await reading; globalThis.out=out.join('|')+':'+ts.encoding; })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "104.105:utf-8"
call checkRun "globalThis.out=''; (async()=>{ const ts=new TextDecoderStream(); const writer=ts.writable.getWriter(); const out=[]; const reading=(async()=>{ for await (const v of ts.readable) out.push(v); })(); await writer.write(new Uint8Array([0xC2])); await writer.write(new Uint8Array([0xA3, 0x61])); await writer.close(); await reading; globalThis.out=out.join('|')+':'+out.join('').length+':'+ts.encoding; })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out.length > 0 && globalThis.out.endsWith(':3:utf-8')", "true"

call checkRun "globalThis.out=''; (async()=>{ const ts=new TransformStream({transform(c,ctl){ throw new Error('tx-fail'); }}); const w=ts.writable.getWriter(); const r=ts.readable.getReader(); const writeResult=w.write('x').then(()=>'write-ok',e=>'write-err:'+e.message); const readResult=r.read().then(()=>'read-ok',e=>'read-err:'+e.message); globalThis.out=(await writeResult)+' '+(await readResult); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "write-err:tx-fail read-err:tx-fail"

call section "Blob and File"
call check "new Blob(['hello']).size", "5"
call check "new Blob(['hello'], {type:'TEXT/Plain'}).type", "text/plain"
call check "new Blob(['ab', new Blob(['cd']), new Uint8Array([101])]).size", "5"
call check "new Blob(['hello']).slice(1,3).size", "2"
call check "new Blob(['hello']).slice(-2).size", "2"
call check "new File(['data'], 'notes.txt', {type:'text/plain', lastModified:1234}).name", "notes.txt"
call check "new File(['data'], 'notes.txt', {lastModified:1234}).lastModified", "1234"
call check "new File(['data'], 'notes.txt') instanceof Blob", "true"
call checkRun "globalThis.out=''; (async()=>{ const blob=new Blob(['hello world']); const buf=await blob.arrayBuffer(); const chunks=[]; for await (const c of blob.stream()) chunks.push(new TextDecoder().decode(c)); globalThis.out=(await blob.text())+':'+buf.byteLength+':'+chunks.join('')+':'+(await blob.slice(6).text()); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "hello world:11:hello world:world"

call section "FormData Blob values and multipart fetch"
call checkRun "globalThis.out=''; const fd=new FormData(); fd.append('field','value'); fd.append('upload', new Blob(['file-body'],{type:'text/plain'}), 'a.txt'); const got=fd.get('upload'); globalThis.out=fd.get('field')+':'+got.name+':'+got.type+':'+got.size+':'+[...fd.keys()].join(','); 0", "0"
call check "globalThis.out", "value:a.txt:text/plain:9:field,upload"
call checkRun "globalThis.out=''; (async()=>{ const fd=new FormData(); fd.append('field','value'); fd.append('upload', new File(['file-body'],'a.txt',{type:'text/plain'})); const response=await fetch('https://example.com/echo', {method:'POST', body:fd}); const text=await response.text(); const boundary=text.split('boundary=')[1].split('|')[0]; globalThis.out=[text.indexOf('multipart/form-data; boundary=')>=0, text.indexOf('name=' + String.fromCharCode(34) + 'field' + String.fromCharCode(34))>=0, text.indexOf('filename=' + String.fromCharCode(34) + 'a.txt' + String.fromCharCode(34))>=0, text.indexOf('file-body')>=0, text.indexOf('--'+boundary+'--')>=0, text.indexOf('Content-Type: text/plain')>=0].join(','); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "true,true,true,true,true,true"
call checkRun "globalThis.out=''; (async()=>{ const fd=new FormData(); fd.append('a','1'); const request=new Request('https://example.com/echo', {method:'POST', body:fd}); const ct=request.headers.get('content-type'); const body=await request.text(); globalThis.out=(ct.indexOf('multipart/form-data; boundary=')===0)+':'+(body.indexOf('name=')>=0); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "true:true"
call checkRun "globalThis.out=''; (async()=>{ const response=await fetch('https://example.com/echo', {method:'POST', body:new Blob(['blob-body'],{type:'text/x-blob'})}); const text=await response.text(); globalThis.out=text; })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out.indexOf('text/x-blob') >= 0 && globalThis.out.indexOf('blob-body') >= 0", "true"
call checkRun "globalThis.out=''; (async()=>{ const response=await fetch('https://example.com/echo', {method:'POST', body:ReadableStream.from(['stream-','body'])}); globalThis.out=await response.text(); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out.indexOf('stream-body') >= 0", "true"

call section "Response/Request body streams"
call check "new Response('hi').body instanceof ReadableStream", "true"
call check "new Response(null).body", "null"
call check "new Response().body", "null"
call check "Response.error().body", "null"
call check "new Request('https://example.com/').body", "null"
call check "new Request('https://example.com/', {method:'POST', body:'x'}).body instanceof ReadableStream", "true"
call check "new Response('hi') instanceof Response", "true"
call checkRun "globalThis.out=''; (async()=>{ const response=new Response('streamed'); const chunks=[]; for await (const c of response.body) chunks.push(new TextDecoder().decode(c)); let second=''; try{ await response.text(); second='no-throw'; }catch(e){ second='threw'; } globalThis.out=chunks.join('')+':used='+response.bodyUsed+':'+second; })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "streamed:used=true:threw"
call checkRun "globalThis.out=''; (async()=>{ const response=new Response('clone-me'); const copy=response.clone(); globalThis.out=(await copy.text())+':'+(await response.text()); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "clone-me:clone-me"
call checkRun "globalThis.out=''; (async()=>{ const response=new Response('blobby', {headers:{'content-type':'text/plain'}}); const blob=await response.blob(); globalThis.out=blob.size+':'+blob.type+':'+(await blob.text()); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "6:text/plain:blobby"
call checkRun "globalThis.out=''; (async()=>{ const request=new Request('https://example.com/', {method:'POST', body:ReadableStream.from(['req-','stream'])}); globalThis.out=await request.text(); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "req-stream"
call checkRun "globalThis.out=''; (async()=>{ const response=await fetch('https://example.com/echo', {method:'POST', body:'ping'}); globalThis.out=(response instanceof Response)+':'+(response.body instanceof ReadableStream)+':'+((await response.text()).indexOf('ping')>=0); })().catch(e=>{globalThis.out='ERR:'+(e&&e.message||e);}); 0", "0"
call check "globalThis.out", "true:true:true"
call checkThrows "new Request('https://example.com/', {method:'GET', body:ReadableStream.from(['x'])})", "TypeError"
call checkThrows "Response('hi')", "TypeError"

call section "MessageChannel and BroadcastChannel"
call checkRun "globalThis.out=''; const channel=new MessageChannel(); channel.port2.onmessage=e=>{ globalThis.out='got:'+e.data.x+':'+(e instanceof MessageEvent); }; channel.port1.postMessage({x:42}); globalThis.out='before-delivery'; 0", "0"
call check "globalThis.out", "got:42:true"
call checkRun "globalThis.out=''; const channel=new MessageChannel(); const received=[]; channel.port2.addEventListener('message', e=>received.push(e.data)); channel.port1.postMessage('queued'); setTimeout(()=>{ globalThis.out='before-start:'+received.length; channel.port2.start(); setTimeout(()=>{ globalThis.out+=' after-start:'+received.join(','); }, 0); }, 0); 0", "0"
call check "globalThis.out", "before-start:0 after-start:queued"
call checkRun "globalThis.out=''; const channel=new MessageChannel(); const original={list:[1]}; channel.port2.onmessage=e=>{ e.data.list.push(2); globalThis.out='original:'+original.list.join(',')+' copy:'+e.data.list.join(','); }; channel.port1.postMessage(original); 0", "0"
call check "globalThis.out", "original:1 copy:1,2"
call checkRun "globalThis.out=''; const channel=new MessageChannel(); channel.port2.onmessage=e=>{ globalThis.out='should-not-arrive'; }; channel.port2.close(); channel.port1.postMessage('lost'); setTimeout(()=>{ if(globalThis.out==='') globalThis.out='not-delivered'; }, 0); 0", "0"
call check "globalThis.out", "not-delivered"
call check "new MessageChannel().port1 instanceof EventTarget", "true"
call checkRun "globalThis.out=''; const a=new BroadcastChannel('r7-test'); const b=new BroadcastChannel('r7-test'); const other=new BroadcastChannel('r7-other'); const seen=[]; a.onmessage=e=>seen.push('a:'+e.data); b.onmessage=e=>seen.push('b:'+e.data); other.onmessage=e=>seen.push('other:'+e.data); a.postMessage('hello'); setTimeout(()=>{ globalThis.out=seen.join(',')+':'+a.name; a.close(); b.close(); other.close(); }, 0); 0", "0"
call check "globalThis.out", "b:hello:r7-test"
call checkThrows "const bc=new BroadcastChannel('r7-closed'); bc.close(); bc.postMessage('x')", "InvalidStateError"

call section "Intl extras"
call check "new Intl.Collator('en-GB').compare('apple','banana') < 0", "true"
call check "new Intl.Collator('en-GB').compare('banana','apple') > 0", "true"
call check "new Intl.Collator('en-GB',{sensitivity:'base'}).compare('Apple','apple')", "0"
call check "new Intl.Collator('en-GB',{numeric:true}).compare('item2','item10') < 0", "true"
call check "['b','a','c'].sort(new Intl.Collator('en-GB').compare).join(',')", "a,b,c"
call check "new Intl.Collator('en-US').resolvedOptions().locale", "en-US"
call check "new Intl.PluralRules('en-GB').select(1)", "one"
call check "new Intl.PluralRules('en-GB').select(2)", "other"
call check "new Intl.PluralRules('en-GB',{type:'ordinal'}).select(1)", "one"
call check "new Intl.PluralRules('en-GB',{type:'ordinal'}).select(2)", "two"
call check "new Intl.PluralRules('en-GB',{type:'ordinal'}).select(3)", "few"
call check "new Intl.PluralRules('en-GB',{type:'ordinal'}).select(11)", "other"
call check "new Intl.PluralRules('en-GB',{type:'ordinal'}).select(23)", "few"
call check "new Intl.RelativeTimeFormat('en-GB').format(-3,'day')", "3 days ago"
call check "new Intl.RelativeTimeFormat('en-GB').format(1,'day')", "in 1 day"
call check "new Intl.RelativeTimeFormat('en-GB',{numeric:'auto'}).format(-1,'day')", "yesterday"
call check "new Intl.RelativeTimeFormat('en-GB',{numeric:'auto'}).format(1,'week')", "next week"
call check "new Intl.RelativeTimeFormat('en-GB').formatToParts(2,'hour').map(p=>p.type).join(',')", "literal,integer,literal"
call check "new Intl.ListFormat('en-GB').format(['a','b','c'])", "a, b, and c"
call check "new Intl.ListFormat('en-GB').format(['a','b'])", "a and b"
call check "new Intl.ListFormat('en-GB',{type:'disjunction'}).format(['a','b','c'])", "a, b, or c"
call check "new Intl.ListFormat('en-GB',{type:'unit'}).format(['a','b','c'])", "a, b, c"
call check "new Intl.DisplayNames('en-GB',{type:'region'}).of('GB')", "United Kingdom"
call check "new Intl.DisplayNames('en-GB',{type:'language'}).of('fr')", "French"
call check "new Intl.DisplayNames('en-GB',{type:'language'}).of('en-GB')", "British English"
call check "new Intl.DisplayNames('en-GB',{type:'currency'}).of('GBP')", "British Pound"
call check "new Intl.DisplayNames('en-GB',{type:'script'}).of('Latn')", "Latin"
call check "new Intl.DisplayNames('en-GB',{type:'region',fallback:'none'}).of('XX')", "undefined"
call check "Intl.Collator.supportedLocalesOf(['en-GB','fr']).join(',')", "en-GB"
call check "new Intl.NumberFormat('en-GB').formatToParts(1234.5).map(p=>p.type).join(',')", "integer,group,integer,decimal,fraction"
call check "new Intl.NumberFormat('en-GB').formatRange(1,5).indexOf('1') === 0", "true"
call check "typeof new Intl.DateTimeFormat('en-GB').formatRange", "function"
call check "'banana'.localeCompare('apple','en-GB') > 0", "true"
call check "(1234.5).toLocaleString('en-GB')", "1,234.5"
call check "typeof new Date(0).toLocaleDateString('en-GB')", "string"
call check "new Date(Date.UTC(2024,0,2)).toLocaleDateString('en-GB')", "02/01/2024"

call section "language leftovers"
call checkRun "globalThis.out=''; Array.fromAsync((async function*(){ yield 1; yield Promise.resolve(2); yield 3; })()).then(v=>{ globalThis.out=v.join(','); }); 0", "0"
call check "globalThis.out", "1,2,3"
call checkRun "globalThis.out=''; Promise.try(()=>40+2).then(v=>{ globalThis.out='try:'+v; }); Promise.try(()=>{ throw new Error('no'); }).catch(e=>{ globalThis.out+=' caught:'+e.message; }); 0", "0"
call check "globalThis.out", "try:42 caught:no"
call check "Object.hasOwn({a:1},'a')", "true"
call check "Object.hasOwn({a:1},'b')", "false"
call check "Object.groupBy([1,2,3,4], n=>n%2?'odd':'even').odd.join(',')", "1,3"
call check "Map.groupBy(['a','bb','c'], s=>s.length).get(1).join(',')", "a,c"
call check "[3,1,2].toSorted().join(',')", "1,2,3"
call check "[1,2,3].toReversed().join(',')", "3,2,1"
call check "[1,2,3].with(-1,9).join(',')", "1,2,9"
call check "[1,2,3,4].toSpliced(1,2,'x').join(',')", "1,x,4"
call check "[1,2,3,2].findLast(n=>n===2)", "2"
call check "[1,2,3,2].findLastIndex(n=>n===2)", "3"
call check "(()=>{ const a=[3,1,2]; a.toSorted(); return a.join(','); })()", "3,1,2"
call check "'hello'.isWellFormed()", "true"
call check "'\uD800x'.isWellFormed()", "false"
call check "'\uD800x'.toWellFormed().isWellFormed()", "true"
call check "String.fromCodePoint(65,66)", "AB"
call check "'A'.codePointAt(0)", "65"
call check "[...new Set([1,2,3]).intersection(new Set([2,3,4]))].join(',')", "2,3"
call check "[...new Set([1,2,3]).difference(new Set([2]))].join(',')", "1,3"
call check "[...new Set([1,2]).symmetricDifference(new Set([2,3]))].join(',')", "1,3"
call check "new Set([1,2]).isSubsetOf(new Set([1,2,3]))", "true"
call check "new Set([1,2,3]).isSupersetOf(new Set([2]))", "true"
call check "new Set([1]).isDisjointFrom(new Set([2]))", "true"
call check "new Set([1]).isDisjointOf(new Set([2]))", "true"
call checkRun "globalThis.out=''; const stack=new DisposableStack(); stack.defer(()=>{ globalThis.out+='first-deferred '; }); stack.adopt('x', v=>{ globalThis.out+='adopted:'+v+' '; }); stack.dispose(); globalThis.out+='disposed='+stack.disposed; 0", "0"
call check "globalThis.out", "adopted:x first-deferred disposed=true"
call check "new AggregateError([new Error('a')],'many').errors.length", "1"
call check "new AggregateError([1],'many').name", "AggregateError"

call section "Iterator helpers"
call check "[1,2,3,4,5].values().map(n=>n*2).filter(n=>n>4).toArray().join(',')", "6,8,10"
call check "[1,2,3,4,5].values().take(2).toArray().join(',')", "1,2"
call check "[1,2,3,4,5].values().drop(3).toArray().join(',')", "4,5"
call check "[1,2,3].values().reduce((a,b)=>a+b, 10)", "16"
call check "[1,2,3].values().find(n=>n>1)", "2"
call check "[1,2,3].values().some(n=>n===3)", "true"
call check "[1,2,3].values().every(n=>n>0)", "true"
call check "Iterator.from([7,8]).map(n=>n+1).toArray().join(',')", "8,9"
call check "(function*(){ yield 1; yield 2; yield 3; })().filter(n=>n!==2).toArray().join(',')", "1,3"
call check "new Map([['a',1],['b',2]]).values().toArray().join(',')", "1,2"
call check "'abc'[Symbol.iterator]().map(c=>c.toUpperCase()).toArray().join('')", "ABC"
call checkRun "globalThis.out=''; let closed=''; function* gen(){ try{ yield 1; yield 2; yield 3; } finally { closed='closed'; } } globalThis.out=gen().take(1).toArray().join(',')+':'+closed; 0", "0"
call check "globalThis.out", "1:closed"
call checkThrows "Iterator()", "TypeError"
call checkThrows "[1].values().take(-1)", "RangeError"

call section "Temporal-lite"
call check "Temporal.PlainDate.from('2024-02-28').add({days:1}).toString()", "2024-02-29"
call check "Temporal.PlainDate.from('2023-02-28').add({days:1}).toString()", "2023-03-01"
call check "Temporal.PlainDate.from('2024-01-31').add({months:1}).toString()", "2024-02-29"
call check "Temporal.PlainDate.from('2024-03-31').subtract({months:1}).toString()", "2024-02-29"
call check "new Temporal.PlainDate(2024,2,29).dayOfWeek", "4"
call check "new Temporal.PlainDate(2024,12,31).dayOfYear", "366"
call check "new Temporal.PlainDate(2024,2,1).daysInMonth", "29"
call check "new Temporal.PlainDate(2024,1,1).inLeapYear", "true"
call check "new Temporal.PlainDate(1900,1,1).inLeapYear", "false"
call check "new Temporal.PlainDate(2000,1,1).inLeapYear", "true"
call check "Temporal.PlainDate.from('2024-01-01').until('2024-02-15',{largestUnit:'month'}).toString()", "P1M14D"
call check "Temporal.PlainDate.from('2024-01-01').until('2025-03-02',{largestUnit:'year'}).toString()", "P1Y2M1D"
call check "Temporal.PlainDate.from('2024-02-15').since('2024-01-01',{largestUnit:'month'}).toString()", "P1M14D"
call check "Temporal.PlainDate.compare('2024-01-01','2024-01-02')", "-1"
call check "Temporal.PlainDate.from({year:2024,month:2,day:31}).toString()", "2024-02-29"
call checkThrows "new Temporal.PlainDate(2023,2,29)", "RangeError"
call check "Temporal.PlainTime.from('23:30').add({hours:2}).toString()", "01:30:00"
call check "Temporal.PlainTime.from('01:00').subtract({minutes:90}).toString()", "23:30:00"
call check "Temporal.PlainTime.from('10:00').until('11:30').toString()", "PT1H30M"
call check "Temporal.PlainTime.from('10:00:00.500').millisecond", "500"
call check "Temporal.PlainDateTime.from('2024-02-28T23:00').add({hours:2}).toString()", "2024-02-29T01:00:00"
call check "Temporal.PlainDateTime.from('2024-01-01T10:00').until('2024-01-03T11:30').toString()", "P2DT1H30M"
call check "Temporal.PlainDateTime.from('2024-01-01T10:00').toPlainDate().toString()", "2024-01-01"
call check "Temporal.Duration.from('P1Y2M3DT4H5M6S').toString()", "P1Y2M3DT4H5M6S"
call check "Temporal.Duration.from({days:2}).add({days:3}).toString()", "P5D"
call check "Temporal.Duration.from('PT90M').total('hour')", "1.5"
call check "Temporal.Duration.from('P1M').total({unit:'day', relativeTo:'2024-01-01'})", "31"
call check "Temporal.Duration.from('-P1D').sign", "-1"
call check "Temporal.Duration.from('P0D').blank", "true"
call check "typeof Temporal.Now.plainDateISO().year", "number"
call checkThrows "Temporal.PlainDate.from('2024-01-01').valueOf()", "TypeError"

call section "URLPattern"
call check "new URLPattern({pathname:'/users/:id'}).test('https://example.com/users/42')", "true"
call check "new URLPattern({pathname:'/users/:id'}).exec('https://example.com/users/42').pathname.groups.id", "42"
call check "new URLPattern({pathname:'/users/:id'}).test('https://example.com/users')", "false"
call check "new URLPattern('/files/*').exec('https://example.com/files/a/b.txt').pathname.groups['0']", "a/b.txt"
call check "new URLPattern({pathname:'/a/:rest+'}).exec('https://example.com/a/b/c').pathname.groups.rest", "b/c"
call check "new URLPattern({pathname:'/a/:rest*'}).test('https://example.com/a')", "true"
call check "new URLPattern({pathname:'/a/:id?'}).test('https://example.com/a')", "true"
call check "new URLPattern({pathname:'/a/:id?'}).exec('https://example.com/a/9').pathname.groups.id", "9"
call check "new URLPattern('https://example.com/items/:id').exec('https://example.com/items/7').pathname.groups.id", "7"
call check "new URLPattern('https://example.com/items/:id').test('https://other.com/items/7')", "false"
call check "new URLPattern({hostname:':sub.example.com'}).exec('https://api.example.com/').hostname.groups.sub", "api"
call check "new URLPattern({pathname:'/n/:id([0-9]+)'}).test('https://example.com/n/abc')", "false"
call check "new URLPattern({pathname:'/n/:id([0-9]+)'}).exec('https://example.com/n/123').pathname.groups.id", "123"
call check "new URLPattern({pathname:'/x'}).exec('not a url')", "null"

call section "second engine is isolated"
/* Created last: the engine keeps a process-wide active
   interpreter pointer, so a second engine must not be created
   while the first is still in use (pre-existing limitation). */
engine2 = .Rexxmas~new
v = engine2~eval("typeof Blob")
call assertEq stringify(v), "function", "second engine has Blob"
v = engine2~eval("new Temporal.PlainDate(2024,2,29).toString()")
call assertEq stringify(v), "2024-02-29", "second engine Temporal works"
engine~dispose
engine2~dispose
say "PASS test_round7_platform:" .R7State~count "asserts"
exit 0

testFailed:
cond = condition('O')
if var('engine') then engine~dispose
if var('engine2') then engine2~dispose
say "FAIL test_round7_platform:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .R7State~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .R7State~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .R7State~engine~runSafe(source)
  .R7State~bump
  if out["status"] = "ok" then do
    raise syntax 93.900 additional ("expected throw for: "source)
  end
  errText = out["error"]~string
  if out["error"]~isA(.JSValue) then do
    errText = .JSConvert~inspect(out["error"])
    if out["error"]~isObject then do
      errText = errText" ".JSConvert~toStringJS(out["error"]~jsGet("name"))
      errText = errText" ".JSConvert~toStringJS(out["error"]~jsGet("message"))
    end
  end
  if pos(needle, errText) = 0 then do
    raise syntax 93.900 additional ("throw for "source" missing '"needle"': "errText)
  end
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .R7State~bump
  if actual~identityHash == .nil~identityHash then do
    if expected~identityHash == .nil~identityHash then return
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got [.nil]")
  end
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class R7State public
::method setup class unguarded
  expose engine count
  use strict arg engineArg
  engine = engineArg
  if \var("count") then count = 0
::method engine class unguarded
  expose engine
  return engine
::method count class unguarded
  expose count
  return count
::method bump class unguarded
  expose count
  count = count + 1
  return count

/* Fake host fetcher: echoes method, content-type and body. */
::class R7Fetcher public
::method fetch unguarded
  use strict arg req
  resp = .directory~new
  contentType = req["headers"]["content-type"]
  if contentType~identityHash == .nil~identityHash then contentType = ""
  body = req["body"]
  if body~identityHash == .nil~identityHash then body = ""
  resp["status"] = 200
  resp["body"] = req["method"]"|"contentType"|"body
  return resp

::requires "Rexxmas.cls"
