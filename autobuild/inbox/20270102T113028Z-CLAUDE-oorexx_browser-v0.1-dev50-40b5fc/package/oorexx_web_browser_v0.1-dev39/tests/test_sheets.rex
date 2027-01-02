/* test_sheets.rex - style sheets that a script makes or changes: adoptedStyleSheets,
   style.sheet. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
bad = 0
n = 0
S = "var s=new CSSStyleSheet();"
P = "<p class=a>A</p><p class=b>B</p>"
call page "adopted by the page", P, S "s.replaceSync('.b{display:none}'); document.adoptedStyleSheets=[s]", "A"
call page "push", P, S "s.replaceSync('.b{display:none}'); document.adoptedStyleSheets.push(s)", "A"
call page "changed after it was given", P, S "document.adoptedStyleSheets=[s]; s.insertRule('.a{display:none}'); s.insertRule('.b{display:none}',1); s.deleteRule(0)", "A"
call page "taken away again", P, S "s.replaceSync('.b{display:none}'); document.adoptedStyleSheets=[s]; document.adoptedStyleSheets=[]", "A B"
call page "switched off", P, S "s.replaceSync('.b{display:none}'); document.adoptedStyleSheets=[s]; s.disabled=true", "A B"
call page "for print", P, "var s=new CSSStyleSheet({media:'print'}); s.replaceSync('.b{display:none}'); document.adoptedStyleSheets=[s]", "A B"
call page "after the page's own", "<style>.b{display:none}</style>" || P, S "s.replaceSync('.b{display:block}'); document.adoptedStyleSheets=[s]", "A B"
call page "replace", P, S "document.adoptedStyleSheets=[s]; s.replace('.a{display:none}').then(function(x){document.title=String(x===s)})", "B", "true"
call page "measured at once", P, S "var q=document.querySelector('.b'),r=[q.offsetWidth>0,getComputedStyle(q).display]; s.replaceSync('.b{display:none}'); document.adoptedStyleSheets=[s]; r.push(q.offsetWidth>0,getComputedStyle(q).display); document.title=r.join()", "A", "true,block,false,none"
call page "a shadow tree", "<p class=b>out</p><x-a></x-a><x-a></x-a>", S "s.replaceSync('.b{display:none}'); class X extends HTMLElement{constructor(){super();var r=this.attachShadow({mode:'open'}); r.adoptedStyleSheets=[s]; r.innerHTML='<p class=b>hid</p><p>in</p>'}} customElements.define('x-a',X)", "out in in"
call page "what is refused", P, "var r=[]; function t(f){try{f();r.push('no')}catch(e){r.push(e.name)}}" S "t(function(){document.adoptedStyleSheets=[{}]}); t(function(){s.insertRule('.a{}',1)}); t(function(){s.insertRule('')}); t(function(){s.deleteRule(0)}); document.title=r.join()", "A B", "TypeError,IndexSizeError,SyntaxError,IndexSizeError"
call page "its rules", P, S "s.replaceSync('/* x */ .a { color: red } @media screen { .b { display:none } } p,i{top:0}'); document.title=s.cssRules.length+' '+s.cssRules[0].selectorText+' '+s.cssRules[1].type+' '+s.cssRules[2].selectorText; document.adoptedStyleSheets=[s]", "A", "3 .a 4 p,i"
/* <style>.sheet: the same answers as jsdom */
call page "style.sheet", "<style id=s>.a{display:none}</style>" || P, "var h=document.getElementById('s').sheet; h.insertRule('.b{display:none}',h.cssRules.length); h.deleteRule(0); document.title=h.cssRules.length+','+document.styleSheets.length+','+(document.styleSheets[0]===h)+','+(h.ownerNode.id)", "A", "1,1,true,s"
call page "made by a script", P, "var e=document.createElement('style'),r=[e.sheet===null]; document.head.appendChild(e); for(var i=0;i<3;i++) e.sheet.insertRule('.x'+i+'{}',e.sheet.cssRules.length); e.sheet.insertRule('.b{display:none}',3); r.push(e.sheet.cssRules.length,e.sheet instanceof CSSStyleSheet); document.title=r.join()", "A", "true,4,true"
call page "new text counts again", "<style id=s></style>" || P, "var e=document.getElementById('s'); e.sheet.insertRule('.b{display:none}'); e.textContent='.a{display:none}'; document.title=e.sheet.cssRules.length", "B", "1"
call page "no getter of the page runs", P, "window.ran=0; var s=new CSSStyleSheet(); Object.defineProperty(s,'__rexxmasRules',{get:function(){ran++;return null}}); Object.defineProperty(s,'__rexxmasOff',{get:function(){ran++}}); document.adoptedStyleSheets=[s,]; setTimeout(function(){document.title=ran},0)", "A B", "0"
/* a component's rules for itself (:host) and for what stands in its slots (::slotted). The page's own rules go first */
call shadow ":host hides", "", "<x-a>in</x-a>out", ":host{display:none}", "out"
call shadow ":host with a condition", "", "<x-a hidden2>one</x-a><x-a>two</x-a>", ":host([hidden2]){display:none}", "two"
call shadow ":host(:not())", "", "<x-a open>one</x-a><x-a>two</x-a>", ":host(:not([open])){display:none}", "one"
call shadow "a list of hosts", "", "<x-a class=p>1</x-a><x-a class=q>2</x-a><x-a>3</x-a>", ":host(.p),:host(.q){display:none}", "3"
call shadow "the page is stronger", "x-a{display:block}", "<x-a>in</x-a>", ":host{display:none}", "in"
call shadow "but not than !important within", "x-a{display:block!important}", "<x-a>in</x-a>", ":host{display:none!important}", ""
call shadow "style= is stronger", "", "<x-a style='display:inline'>in</x-a>", ":host{display:none}", "in"
call shadow "what is in it, by its host", "", "<x-a open></x-a><x-a></x-a>", ":host(:not([open])) .b{display:none} :host>i{display:none}", "B", "<p class=b>B</p><i>I</i>"
call shadow "a plain selector does not reach the host", "", "<div class=c><x-a class=c></x-a></div>", ".c p{display:none} x-a p{display:none} div p{display:none}", "P", "<p>P</p>"
call shadow "where the host stands", "", "<div class=dark><x-a>1</x-a></div><x-a>2</x-a>", ":host-context(.dark){display:none}", "2"
call shadow "slotted", "", "<x-a><p>p</p><b>b</b></x-a>", "::slotted(p){display:none}", "b"
call shadow "slotted, by its slot", "", "<x-a><b slot=s>s</b><b>d</b></x-a>", "slot[name=s]::slotted(*){display:none}", "d", "<slot name=s></slot><slot></slot>"
call shadow "slotted is for the children only", "", "<x-a><div><p>p</p></div></x-a>", "::slotted(p){display:none}", "p"
call shadow "slotted, the page is stronger", "p{display:block}", "<x-a><p>p</p></x-a>", "::slotted(p){display:none}", "p"
call shadow "a brother's rules stay his", "", "<x-a>1</x-a><x-b>2</x-b>", ":host{display:none}", "2"
call shadow "one in the other", "", "<x-a></x-a>", ":host{display:block} x-c{display:block}", "deep", "<x-c>deep</x-c>"
call shadow "a host in a slot", "", "<x-a><x-b>1</x-b></x-a><x-b>2</x-b>", "::slotted(x-b){display:none}", "2"
call shadow "outside a shadow it is nothing", ":host{display:none} ::slotted(p){display:none}", "<x-a><p>p</p></x-a>", "", "p"
call page "asking for a style does not change the picture", "<x-a></x-a>", "var r=document.querySelector('x-a').attachShadow({mode:'open'}); r.innerHTML='<style>.h{display:none}</style><p class=h>H</p><p>P</p>'; document.title=getComputedStyle(r.querySelector('.h')).display", "P", "none"
if bad > 0 then do
  say "FAIL test_sheets" bad "of" n
  exit 1
end
say "PASS test_sheets ("n "checks)"
exit 0
page: procedure expose bad n
  parse arg name, html, js, want, title
  n = n + 1
  tab = .RexxmasBrowser~new(90)
  tab~loadHTML("<head></head><body>" || html || "<script>" || js || "</script>", 1, "https://a.test/")
  got = tab~render(0)~changeStr("0a"x, " ")~space
  if got \== want | tab~documentNode~titleValue \== title | tab~notices~items > 0 then do
    bad = bad + 1
    say "FAIL" name": <"got"> <"tab~documentNode~titleValue"> wanted <"want"> <"title">"
    do x over tab~notices; say "  *" x; end
  end
  tab~close
  return
/* name, the page's rules, its elements, the rules in each x-a, what is to be read, what stands in the shadow.
   x-b has a shadow without rules; x-c hides itself */
shadow: procedure expose bad n
  parse arg name, css, html, inner, want, tree
  if tree == "" then tree = "<slot></slot>"
  js = "function mk(q,c,t){document.querySelectorAll(q).forEach(function(h){h.attachShadow({mode:'open'}).innerHTML='<style>'+c+'</style>'+t})}"
  js = js "mk('x-a','" || inner || "','" || tree || "'); mk('x-b','','<slot></slot>');"
  js = js "document.querySelectorAll('x-a').forEach(function(h){h.shadowRoot.querySelectorAll('x-c').forEach(function(c){c.attachShadow({mode:'open'}).innerHTML='<style>:host{display:none}</style><slot></slot>'})})"
  call page name, "<style>" || css || "</style>" || html, js, want
  return
::requires "Browser.cls"
