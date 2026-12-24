/* Rexxmas Round 4 suite: getters/setters, descriptors,
   Symbol, Proxy/Reflect, try/finally completion semantics, and
   the DOM/CSS host seam exercised by a mini-DOM test fixture
   (fixture only - not a DOM implementation; another Muse is
   building the real DOM/CSS against this seam).
   Run from package root: REXX_PATH=src rexx tests/test_round4.rex */
signal on syntax name testFailed
engine = .Rexxmas~new
.R4State~setup(engine)

call section "getters and setters"
call checkRun "const o={_x:1,get x(){return this._x;},set x(v){this._x=v*2;}}; o.x=21; o.x", "42"
call checkRun "const g={get y(){return 5;}}; g.y=9; g.y", "5"
call checkRun "const s={set z(v){this._z=v;}}; s.z", "undefined"
call checkRun "const s={set z(v){this._z=v;}}; s.z=3; s._z", "3"
call checkRun "const proto={get x(){return this._x;},set x(v){this._x=v+1;}}; const o=Object.create(proto); o.x=10; o.x + '|' + o.hasOwnProperty('_x') + '|' + o.hasOwnProperty('x')", "11|true|false"
call checkRun "class A{get x(){return this._x||1;} set x(v){this._x=v;} static get s(){return 'S';} static set s(v){this._s=v;}} const a=new A(); a.x=4; A.s='T'; a.x + '|' + A.s + '|' + A._s", "4|S|T"
call checkRun "const o={}; Object.defineProperty(o,'x',{get(){return 7;},enumerable:true}); o.x + '|' + Object.keys(o).join(',')", "7|x"
call checkRun "const o={get ['a'+'b'](){return 3;}}; o.ab", "3"
call checkRun "class A{get [Symbol.for('g')](){return 8;}} new A()[Symbol.for('g')]", "8"

call section "descriptors"
call checkRun "const o={}; Object.defineProperty(o,'x',{value:5}); o.x=9; o.x + '|' + Object.keys(o).length + '|' + delete o.x + '|' + o.x", "5|0|false|5"
call checkRun "const o={x:1}; Object.defineProperty(o,'x',{writable:false}); o.x=2; o.x", "1"
call checkRun "const o={}; Object.defineProperty(o,'x',{value:1,configurable:false}); let r='ok'; try{Object.defineProperty(o,'x',{value:2});}catch(e){r=e.name;} r + '|' + o.x", "TypeError|1"
call checkRun "const o={}; Object.defineProperty(o,'x',{value:1,writable:true,enumerable:true,configurable:true}); const d=Object.getOwnPropertyDescriptor(o,'x'); d.value+'|'+d.writable+'|'+d.enumerable+'|'+d.configurable", "1|true|true|true"
call checkRun "const o={a:1}; Object.defineProperty(o,'b',{value:2}); Object.getOwnPropertyNames(o).join(',') + '|' + Object.keys(o).join(',') + '|' + JSON.stringify(o)", "a,b|a|{""a"":1}"
call checkRun "const o={}; Object.defineProperties(o,{a:{value:1,enumerable:true},b:{get(){return 2;},enumerable:true}}); o.a+o.b", "3"
call checkRun "const ds=Object.getOwnPropertyDescriptors({a:1}); ds.a.value+'|'+ds.a.enumerable", "1|true"
call checkRun "const o=Object.create(null,{x:{value:4,enumerable:true}}); o.x+'|'+Object.keys(o).join(',')", "4|x"
call checkRun "const o={a:1}; Object.freeze(o); o.a=2; o.b=3; o.a+'|'+o.b+'|'+Object.isFrozen(o)+'|'+Object.isExtensible(o)+'|'+delete o.a", "1|undefined|true|false|false"
call checkRun "const o={a:1}; Object.seal(o); o.a=2; o.b=3; o.a+'|'+o.b+'|'+Object.isSealed(o)+'|'+delete o.a", "2|undefined|true|false"
call checkRun "const o={a:1}; Object.preventExtensions(o); o.b=3; o.a=2; o.a+'|'+o.b+'|'+Object.isExtensible(o)", "2|undefined|false"
call checkRun "const a=[1,2]; Object.freeze(a); a[0]=9; let r='ok'; try{a.push(3);}catch(e){r=e.name;} a.join(',')+'|'+a.length+'|'+r+'|'+Object.isFrozen(a)", "1,2|2|TypeError|true"
call checkRun "const a=[1,2,3]; const d=Object.getOwnPropertyDescriptor(a,'length'); d.value+'|'+d.writable+'|'+d.enumerable+'|'+d.configurable", "3|true|false|false"
call checkRun "const a=[1,2]; Object.defineProperty(a,'length',{writable:false}); a.push; a.length=5; a.length", "2"
call checkRun "const o={a:1}; o.propertyIsEnumerable('a')+'|'+o.propertyIsEnumerable('toString')", "true|false"

call section "Symbol"
call check "typeof Symbol()", "symbol"
call check "Symbol('x') === Symbol('x')", "false"
call check "Symbol.for('k') === Symbol.for('k')", "true"
call check "Symbol.keyFor(Symbol.for('k'))", "k"
call check "Symbol.keyFor(Symbol('k'))", "undefined"
call check "String(Symbol('d'))", "Symbol(d)"
call check "Symbol('d').description", "d"
call check "Symbol().description", "undefined"
call check "typeof Symbol.iterator", "symbol"
call checkRun "const s=Symbol('x'); const o={}; o[s]=42; o[s]+'|'+Object.keys(o).length+'|'+Object.getOwnPropertySymbols(o).length+'|'+(Object.getOwnPropertySymbols(o)[0]===s)", "42|0|1|true"
call checkRun "const o={[Symbol.for('s')]:7, a:1}; o[Symbol.for('s')]+'|'+Reflect.ownKeys(o).length+'|'+Object.keys(o).join(',')", "7|2|a"
call checkRun "let r='ok'; try{ '' + Symbol(); }catch(e){r=e.name;} r", "TypeError"
call checkRun "let r='ok'; try{ `${Symbol()}`; }catch(e){r=e.name;} r", "TypeError"
call checkRun "let r='ok'; try{ Number(Symbol()); }catch(e){r=e.name;} r", "TypeError"
call check "Boolean(Symbol())", "true"
call checkRun "JSON.stringify({a:Symbol(),b:1})", "{""b"":1}"
call checkRun "JSON.stringify([Symbol()])", "[null]"
call checkRun "const it={[Symbol.iterator]:function(){let i=0; return {next:()=> i<3?{value:i++,done:false}:{done:true}};}}; [...it].join(',')", "0,1,2"
call checkRun "const it={[Symbol.iterator]:function(){let i=10; return {next:()=> i<13?{value:i++,done:false}:{done:true}};}}; let s=''; for(const v of it) s+=v; s", "101112"
call checkRun "const o={[Symbol.toPrimitive](hint){return hint==='string'?'S':42;}}; (o+1)+'|'+`${o}`+'|'+(+o)", "43|S|42"
call checkRun "const t={[Symbol.toStringTag]:'Thing'}; Object.prototype.toString.call(t)", "[object Thing]"
call checkRun "class C{} Object.defineProperty(C,Symbol.hasInstance,{value:function(v){return !!(v&&v.magic);}}); ({magic:true} instanceof C)+'|'+({} instanceof C)", "true|false"
call checkRun "const a=[10,20]; [...a.values()].join(',')+'|'+[...a.keys()].join(',')+'|'+[...a.entries()].map(e=>e.join(':')).join(',')", "10,20|0,1|0:10,1:20"
call checkRun "const src={a:1,[Symbol.for('s')]:2}; const copy={...src}; copy.a+'|'+copy[Symbol.for('s')]", "1|2"
call checkRun "const target={}; Object.assign(target,{a:1,[Symbol.for('s')]:2}); target.a+'|'+target[Symbol.for('s')]", "1|2"

call section "Proxy and Reflect"
call checkRun "const p=new Proxy({a:1},{get:(t,k)=>k==='a'?99:t[k]}); p.a", "99"
call checkRun "const log=[]; const p=new Proxy({a:1,b:2},{get:(t,k,r)=>{log.push('get '+String(k)); return Reflect.get(t,k,r);},set:(t,k,v)=>{log.push('set '+String(k)); return Reflect.set(t,k,v);},has:(t,k)=>k!=='b'&&Reflect.has(t,k),deleteProperty:(t,k)=>{log.push('del '+String(k)); return Reflect.deleteProperty(t,k);},ownKeys:t=>Reflect.ownKeys(t).filter(k=>k!=='b')}); p.a=5; p.a+'|'+('b' in p)+'|'+Object.keys(p).join(',')+'|'+delete p.a+'|'+log.join('|')", "5|false|a|true|set a|get a|del a"
call checkRun "const p=new Proxy({m:function(){return this.tag;},tag:'proxy-this'},{}); p.m()", "proxy-this"
call checkRun "function Foo(x){this.x=x;} const P=new Proxy(Foo,{construct:(t,args)=>{const o=new t(args[0]*2); o.extra=true; return o;}}); const o=new P(21); o.x+'|'+o.extra+'|'+(o instanceof Foo)", "42|true|true"
call checkRun "const f=new Proxy(function(x){return x*2;},{apply:(t,th,args)=>t(args[0])+1}); f(10)", "21"
call checkRun "const r=Proxy.revocable({a:1},{}); const before=r.proxy.a; r.revoke(); let err='ok'; try{r.proxy.a;}catch(e){err=e.name;} before+'|'+err", "1|TypeError"
call checkRun "Reflect.get({a:1},'a')+'|'+Reflect.set({},'x',1)+'|'+Reflect.has({a:1},'a')+'|'+Reflect.ownKeys({a:1,[Symbol()]:2}).length+'|'+Reflect.apply(Math.max,null,[1,9,3])", "1|true|true|2|9"
call checkRun "function F(x){this.x=x;} Reflect.construct(F,[7]).x", "7"
call checkRun "const o={}; Reflect.defineProperty(o,'x',{value:3}); o.x+'|'+Reflect.getOwnPropertyDescriptor(o,'x').value+'|'+Reflect.deleteProperty(o,'x')+'|'+o.x", "3|3|false|3"
call checkRun "const p=new Proxy({a:1},{getOwnPropertyDescriptor:(t,k)=>({value:42,enumerable:true,configurable:true})}); Object.getOwnPropertyDescriptor(p,'a').value", "42"
call checkRun "Array.isArray(new Proxy([],{}))", "true"
call checkRun "const target={get x(){return this.tag;},tag:'target'}; const p=new Proxy(target,{}); p.tag='proxy'; p.x+'|'+target.tag", "proxy|proxy"
call checkRun "const p=new Proxy({a:1,b:2},{getOwnPropertyDescriptor:(t,k)=>({value:t[k],enumerable:k==='a',configurable:true})}); Object.keys(p).join(',')", "a"
call checkRun "const p=new Proxy({},{set:()=>false}); p.x=1; p.x+'|'+Reflect.set(p,'y',2)", "undefined|false"

call section "try/catch/finally completions"
call checkRun "function f(){try{return 1;}finally{return 2;}} f()", "2"
call checkRun "function f(){try{throw 'x';}finally{return 3;}} f()", "3"
call checkRun "function f(){try{return 1;}finally{throw 'y';}} let r='ok'; try{f();}catch(e){r=e;} r", "y"
call checkRun "let log=''; try{log+='t'; throw 1;}catch(e){log+='c'+e;}finally{log+='f';} log", "tc1f"
call checkRun "let i=0; outer: while(i<5){try{i++; continue outer;}finally{if(i===3) break outer;}} i", "3"
call checkRun "let i=0; while(i<5){try{i++; break;}finally{i+=10;}} i", "11"
call checkRun "try{throw 1;}catch{ 'caught'; }", "caught"
call checkRun "let e='outer'; try{throw 'inner';}catch(e){} e", "outer"

/* ---- mini-DOM host fixture (test only, not a DOM) ---- */
call section "DOM/CSS host seam (mini-DOM fixture)"
document = .MiniDocument~new(engine)
docWrapper = engine~registerHost("document", document)
call checkRun "const el=document.createElement('div'); el.tagName", "DIV"
call checkRun "document.createElement('span') === document.createElement('span')", "false"
engine~run("globalThis.__el = document.createElement('div');")
elWrapper = engine~eval("globalThis.__el")
call assertEq elWrapper~hostObject~tagName, "DIV", "host element unwraps to ooRexx object"
call checkRun "globalThis.__el === globalThis.__el", "true"
call checkRun "const el=document.createElement('p'); el.id='intro'; el.className='lead big'; el.id+'|'+el.className+'|'+el.tagName", "intro|lead big|P"
call checkRun "const parent=document.createElement('section'); const child=document.createElement('article'); parent.appendChild(child); parent.children.length+'|'+parent.children[0].tagName+'|'+(parent.children[0]===child)+'|'+(child.parentNode===parent)", "1|ARTICLE|true|true"
call checkRun "const el=document.createElement('div'); el.style.color='red'; el.style.fontSize='12px'; el.style.color+'|'+el.style.fontSize+'|'+(el.style===el.style)", "red|12px|true"
call checkRun "Object.keys(document.createElement('div')).join(',')", "tagName,id,className,style,children,parentNode"
call checkRun "const el=document.createElement('button'); let seen=''; el.addEventListener('click', function(ev){ seen=this.tagName+':'+ev.type+':'+ev.target.tagName+':'+(this===globalThis.__btn)+':'+(ev.target===globalThis.__btn); }); globalThis.__btn=el; globalThis.__seen=()=>seen; 'ready'", "ready"
btnWrapper = engine~eval("globalThis.__btn")
btnHost = btnWrapper~hostObject
call assertEq btnHost~listenerCount("click"), 1, "JS callback stored by host"
dummy = btnHost~dispatchEvent(engine, "click")
call checkRun "globalThis.__seen()", "BUTTON:click:BUTTON:true:true"
call assertEq engine~wrapHost(btnHost)~identityHash, btnWrapper~identityHash, "wrapHost identity cache"
/* instanceof against a host prototype wrapper */
elementProto = engine~wrapHost(.MiniElementProto~new)
engine~run("function Element() {}")
elementCtor = engine~eval("Element")
elementCtor~jsSet("prototype", elementProto)
divHost = .MiniElement~new("div")
divWrapper = engine~wrapHost(divHost, elementProto)
engine~registerHost("hostDiv", divHost)
call checkRun "hostDiv instanceof Element", "true"
call checkRun "hostDiv.tagName", "DIV"
/* callJS directly from ooRexx */
cb = engine~eval("(function(a,b){ return this.prefix + (a+b); })")
thisObj = engine~eval("({prefix:'sum='})")
call assertEq engine~callJS(cb, thisObj, .array~of(20, 22)), "sum=42", "engine~callJS from ooRexx"

say "PASS test_round4:" .R4State~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_round4:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .R4State~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .R4State~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .R4State~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class R4State public
::method setup class
  expose engine count
  use strict arg engineArg
  engine = engineArg
  count = 0
::method engine class
  expose engine
  return engine
::method count class
  expose count
  return count
::method bump class
  expose count
  count = count + 1
  return count

/* Mini-DOM fixture: demonstrates the host seam contract a real
   DOM/CSS implementation would use. Elements expose data
   properties through jsHostGet/jsHostSet (getter/setter
   behaviour), methods as ordinary ooRexx methods, children as
   a Rexx array of host elements (identity-cached wrappers),
   style as a nested host object, and event listeners storing
   JS callbacks invoked from ooRexx via engine~callJS. */
::class MiniDocument public
::method init
  expose engine
  use strict arg engineArg
  engine = engineArg
::method createElement
  use strict arg tag
  return .MiniElement~new(tag)

::class MiniElementProto public
::method jsHostGet
  use strict arg key
  if key = "nodeType" then return 1
  return .nil

::class MiniElement public
::method init
  expose tag id className children parent style listeners
  use strict arg tagArg
  tag = upper(tagArg)
  id = ""
  className = ""
  children = .array~new
  parent = .nil
  style = .MiniStyle~new
  listeners = .table~new
::method tagName
  expose tag
  return tag
::method listenerCount
  expose listeners
  use strict arg type
  if listeners~hasIndex(type) then return listeners[type]~items
  return 0
::method appendChild
  expose children
  use strict arg child
  /* child arrives unwrapped: the ooRexx host object itself */
  child~setParent(self)
  children~append(child)
  return child
::method setParent
  expose parent
  use strict arg parentArg
  parent = parentArg
  return self
::method addEventListener
  expose listeners
  use strict arg type, callback
  if \listeners~hasIndex(type) then listeners[type] = .array~new
  listeners[type]~append(callback)
  return .nil
::method dispatchEvent
  expose listeners
  use strict arg engine, type
  event = engine~eval("({type:'"type"'})")
  event~jsSet("target", engine~wrapHost(self))
  if listeners~hasIndex(type) then do
    do cb over listeners[type]
      dummy = engine~callJS(cb, self, .array~of(event))
    end
  end
  return .true
::method jsHostGet
  expose tag id className children parent style
  use strict arg key
  select
    when key = "tagName" then return tag
    when key = "id" then return id
    when key = "className" then return className
    when key = "style" then return style
    when key = "children" then return children
    when key = "parentNode" then return parent
    otherwise return .nil
  end
::method jsHostSet
  expose id className
  use strict arg key, value
  select
    when key = "id" then do
      id = value
      return .true
    end
    when key = "className" then do
      className = value
      return .true
    end
    otherwise return .false
  end
::method jsHostKeys
  return .array~of("tagName", "id", "className", "style", "children", "parentNode")

::class MiniStyle public
::method init
  expose props
  props = .table~new
::method jsHostGet
  expose props
  use strict arg key
  if props~hasIndex(key) then return props[key]
  return ""
::method jsHostSet
  expose props
  use strict arg key, value
  props[key] = value
  return .true

::requires "Rexxmas.cls"
