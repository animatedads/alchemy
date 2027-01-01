/* test_parser.rex - tags as real pages write them. Architecture: Tom Dyer.
   Code: Claude (Opus 5.6), 27 Dec 2026, lane cornerman-browser. */
bad = 0; count = 0; nl = "0a"x; tab = "09"x
/* a name ends at any white space, not only at a blank */
d = .HTMLParser~parse(nl || "<!doctype html>" || nl || "<html" || nl || " lang='en'" || "0d0a"x || ">" || nl || "<head" || tab || "id=h><title>T1</title></head><body><a" || nl || "href=/x/>L</a>tail</body></html>")
call check "HP01", d~titleValue d~headNode~getAttributeValue("id") d~documentElementNode~getAttributeValue("lang"), "T1 h en"
call check "HP02", first(d, "a")~getAttributeValue("href") first(d, "a")~textContentValue, "/x/ L"
/* attributes */
d = .HTMLParser~parse("<input" || nl || "type=text" || nl || "value='a > b'" || tab || "disabled" || nl || "NAME =" || nl || " q data-x=1/ / id=i><p title=""it's"" title=no>x</p>")
i = first(d, "input")
call check "HP03", i~getAttributeValue("type") i~getAttributeValue("value") i~hasAttributeValue("disabled") i~getAttributeValue("name") i~getAttributeValue("data-x") i~getAttributeValue("id"), "text a > b 1 q 1/ i"
call check "HP04", first(d, "p")~getAttributeValue("title"), "it's"
/* <div/> does not close itself, <path/> in a drawing does */
d = .HTMLParser~parse("<body><div/>in<b>b</b></div><svg><path d='1'/><g/></svg><br/>after</body>")
call check "HP05", first(d, "div")~textContentValue, "inb"
call check "HP06", first(d, "svg")~childNodesList~items first(d, "path")~childNodesList~items first(d, "br")~parentNode~tagNameValue, "2 0 body"
d = .HTMLParser~parse("<body><script src=a.js /></script><p>seen</p></body>")
call check "HP07", first(d, "p")~textContentValue first(d, "script")~getAttributeValue("src"), "seen a.js"
/* a < that begins no tag is text */
d = .HTMLParser~parse("<p>1 < 2 and 3 > 2 <3 a<b>c</b></p>")
call check "HP08", first(d, "p")~textContentValue, "1 < 2 and 3 > 2 <3 ac"
/* end tags */
d = .HTMLParser~parse("<div><i>a</i" || nl || ">b</div" || tab || "x>c")
call check "HP09", first(d, "i")~textContentValue first(d, "div")~textContentValue d~bodyNode~textContentValue, "a ab abc"
/* what stands after </html>, and a second body */
d = .HTMLParser~parse("<html><head></head><body class=a><p>1</p></body><body id=b class=c>2</body></html><p>3</p>4 ")
call check "HP10", d~bodyNode~textContentValue~space d~bodyNode~getAttributeValue("class") d~bodyNode~getAttributeValue("id") d~bodyNode~childNodesList[1]~tagNameValue, "1234 a b p"
/* a fragment, as innerHTML has it */
r = .HTMLParser~parseFragment("<li" || nl || "class=k>1<li" || nl || ">2")
call check "HP11", r~items r[1]~getAttributeValue("class"), "2 k"
/* characters by name and by number */
call check "EN01", dec("&pound;5 &euro;6 &eacute;&Eacute; &times; &rsquo; &mdash; &copy; a&nbsp;b &amp;lt; &AMP;"), utf("c2a3") || "5" utf("e282ac") || "6" utf("c3a9c389") utf("c397") utf("e28099") utf("e28094") utf("c2a9") "a b &lt; &"
call check "EN02", dec("&#163; &#xA3; &#XA3 &#146; &#128512; &#x1F600; &#0; &#xD800; &#99999999999999;"), utf("c2a3") utf("c2a3") utf("c2a3") utf("e28099") utf("f09f9880") utf("f09f9880") utf("efbfbd") utf("efbfbd") utf("efbfbd")
call check "EN03", dec("a & b &nosuch; &#; &#x; &; &") || dec("AT&T") || dec("&pound 5 &copyright &notit;"), "a & b &nosuch; &#; &#x; &; &AT&T" || utf("c2a3") "5" utf("c2a9") || "right" utf("c2ac") || "it;"
d = .HTMLParser~parse("<a href='/s?a=1&copy=2&lt=3&amp;x=4&copyright=5&pound;' title='&pound 5'>x</a>")
call check "EN04", first(d, "a")~getAttributeValue("href") first(d, "a")~getAttributeValue("title"), "/s?a=1&copy=2&lt=3&x=4&copyright=5" || utf("c2a3") utf("c2a3") "5"
call check "EN05", .HtmlEntities~of("CounterClockwiseContourIntegral")~c2x .HtmlEntities~of("NotEqualTilde")~c2x, "E288B3 E28982CCB8"
/* nothing here may go on for ever */
do t over .array~of("<a / b>x</a>", "<a =x>y</a>", "<a", "<", "</", "</>", "< >", "<a b=", "<a b='", "<!--", "<!", "<a/", "<//a>")
  d = .HTMLParser~parse(t)
end
call check "HP12", 1, 1
/* every method that a page may call is a function also when it is only read */
b = .RexxmasBrowser~new(80)
b~loadHTML("<html><head><title>x</title></head><body><p id=p class=c style='color:red' data-a=1>x</p></body></html>", 1, "https://a.test/")
e = b~engineObject
call methods "document.getElementById('p').style", .CSSStyleDeclaration
call methods "document.getElementById('p').classList", .DOMClassList
call methods "document.getElementById('p')", .DOMElement
call methods "document", .DOMDocument
call methods "window", .DOMWindow
call methods "navigator", .DOMNavigator
call methods "location", .DOMLocation
call methods "getComputedStyle(document.body)", .ComputedStyleView
call methods "new Event('x')", .DOMEvent
call check "AT01", e~eval("(function() { var a = document.createAttribute('Data-Z'); a.value = '5'; var p = document.getElementById('p'); p.setAttributeNode(a); return p.getAttribute('data-z') + a.name; })()")~string, "5data-z"
/* lists that a script gets have their methods */
call check "LS01", e~eval("(function() { var n = 0; document.querySelectorAll('p').forEach(function(p) { n++; }); return [n, document.body.children.item(0).id, document.getElementsByTagName('p').namedItem('p').id, document.querySelectorAll('p') instanceof NodeList, document.body.children instanceof HTMLCollection, [...document.querySelectorAll('p')].length, document.querySelectorAll('b').item(0)].join(); })()")~string, "1,p,p,true,true,1,"
call check "LS02", e~eval("(function() { var o = [], c = document.getElementById('p').classList; c.add('d'); c.forEach(function(x, i) { o.push(x + i); }); return o.join() + [...c].join('') + navigator.languages.some(function(l) { return l == 'en'; }) + document.fonts.status; })()")~string, "c0,d1cdtrueloaded"
/* one notice for many style sheets that fail alike */
b~loadHTML("<link rel=stylesheet href=/a.css><link rel=stylesheet href=/b.css><link rel=stylesheet href=/c.css><p>x", 0, "https://a.test/")
call check "NT01", b~notices~items b~notices[b~notices~items]~word(1), "1 3"
b~close
/* a control is seen however a style places it */
do css over .array~of("display:block", "display:flex", "display:grid", "float:left; display:block; width:100%", "display:table-cell")
  b = .RexxmasBrowser~new(90)
  b~loadHTML("<style>.i{" || css || "}</style><body><form><input class=i name=a value=V1><input class=i type=checkbox checked><input class=i type=submit value=Go><button class=i>B<b style='display:none'>hid</b></button><select class=i><option>O1<option>O2</select><textarea class=i>T1</textarea><img class=i src=x alt=P1></form></body>", 0, "https://a.test/")
  t = b~render(0)
  miss = ""
  do w over .array~of("[V1__", "[x]", "[ Go ]", "[ B ]", "[O1 v]", "[T1__", "[img: P1]")
    if t~pos(w) = 0 then miss = miss w
  end
  call check "CT" css, miss || t~pos("hid"), 0
  b~close
end
b = .RexxmasBrowser~new(90)
b~loadHTML("<body><a id=a rel='noopener nofollow' class=q href=/x>x</a><p id=o></p><script>var a = document.getElementById('a'), l = document.createElement('link'); l.relList.add('prefetch'); document.getElementById('o').textContent = [a.relList.contains('nofollow'), a.relList.contains('q'), a.relList.length, l.rel, l.relList.supports('prefetch'), a.classList.contains('q')].join();</script></body>", 1, "https://a.test/")
call check "CT relList", b~render(0)~changeStr("0a"x, " ")~word(2), "true,false,2,prefetch,false,true"
b~close
b = .RexxmasBrowser~new(90)
b~loadHTML("<body><p>x</p><script>var a = 1;</script></body>", 1, "https://a.test/")
t = b~render(0)
l = b~laps
all = 1
do k over .array~of("page read", "engine made", "fetched", "styles read", "scripts", "events and timers", "styles applied", "laid out", "scripts read")
  if \l~hasIndex(k) then all = 0
  else if \datatype(l[k], "W") then all = 0
end
call check "CT the time of each stage is kept", all, 1
b~close
b = .RexxmasBrowser~new(90)
b~loadHTML("<body><p id=o></p><div id=d>text<!--c--> <b>B</b><!--e--></div><script>var d = document.getElementById('d'), c = d.childNodes; document.getElementById('o').textContent = [c[0].nextElementSibling.tagName, c[1].nextElementSibling.tagName, c[4].nextElementSibling, c[4].previousElementSibling.tagName, c[0].previousElementSibling].join();</script></body>", 1, "https://a.test/")
call check "CT element after a comment", b~render(0)~changeStr("0a"x, " ")~word(1), "B,B,,B,"
b~close
b = .RexxmasBrowser~new(90)
b~loadHTML("<body><x-box><template shadowrootmode=open><style>p{}</style><h2><slot name=t>No title</slot></h2><div>before <slot></slot> after</div></template><b slot=t>Title</b>my words</x-box><x-box><template shadowrootmode=open><slot name=t>None</slot></template></x-box></body>", 0, "https://a.test/")
call check "CT shadow", b~render(0)~changeStr("0a"x, " ")~space, "Title before my words after None"
b~close
b = .RexxmasBrowser~new(90)
b~loadHTML("<body><p id=o></p><x-a><template shadowrootmode=open><style>.h{display:none} p{display:block}</style><p class=h>hidden</p><p id=i class=v>shown</p><x-b><template shadowrootmode=open><p class=h>inner</p></template></x-b></template></x-a><p class=h>page</p><script>var r = document.querySelector('x-a').shadowRoot; document.getElementById('o').textContent = [r.host.localName, r.mode, r.querySelector('.v').id, document.querySelector('.v'), document.querySelector('#o').shadowRoot, new DOMParser().parseFromString('<i><template shadowrootmode=open>z</template></i>', 'text/html', { includeShadowRoots: true }).querySelector('i').shadowRoot.textContent].join();</script></body>", 1, "https://a.test/")
call check "CT shadow styles and script", b~render(0)~changeStr("0a"x, " ")~space, "x-a,open,i,,,z shown inner page"
b~close
b = .RexxmasBrowser~new(90)
b~loadHTML("<body><button aria-label='Open menu'><i></i></button><button><b style='display:none'>Find</b></button><input type=submit value='' title=Search></body>", 0, "https://a.test/")
call check "CT names", b~render(0)~changeStr("0a"x, " ")~space, "[ Open menu ] [ Find ] [ Search ]"
b~close
b = .RexxmasBrowser~new(90)
b~loadHTML("<body><a href=/x><h3 style='display:block'>Title</h3><p style='display:block'>Text</p></a></body>", 0, "https://a.test/")
call check "CT link with blocks", b~render(0)~pos("TitleText"), 0
b~close
if bad > 0 then do
  say "FAIL test_parser" bad "of" count
  exit 1
end
say "PASS test_parser (" || count "checks)"
exit 0
dec: return .HTMLParser~decodeEntities(arg(1))
utf: return arg(1)~x2c
first: return arg(1)~getElementsNamed(arg(2))[1]
methods: procedure expose e bad count
  use arg what, class
  o = e~eval(what)~hostObject
  wrong = ""
  do name over o~jsHostMethods~makeArray(" ")
    if name == "" then iterate
    t = e~eval("typeof (" || what || ")." || name)~string
    if t \== "function" then wrong = wrong name":"t
  end
  call check "HM" class~id, wrong, ""
  return
check: procedure expose bad count
  use arg name, got, want
  count = count + 1
  if got == want then return
  bad = bad + 1
  say "FAIL" name "got <" || got || "> wanted <" || want || ">"
  return
::requires "Browser.cls"
