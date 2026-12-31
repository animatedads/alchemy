/* test_gaps.rex - elements taken out of a page, customised built-ins, and the
   elements drawn as one line. Architecture: Tom Dyer. Code: Claude (Sonnet 5.6),
   31 Dec 2026. */
bad = 0
b = .RexxmasBrowser~new(90)
b~loadHTML(.resources["PAGE"]~toString("L", "0a"x), 1, "https://a.test/")
got = .array~new
do l over b~render(0)~makeArray
  if l~strip \== "" then got~append(l~strip)
end
want = .resources["WANT"]
do n over b~notices
  say "FAIL a notice:" n
  bad = bad + 1
end
do i = 1 to max(got~items, want~items)
  g = ""; w = ""
  if i <= got~items then g = got[i]
  if i <= want~items then w = want[i]
  if g == w then iterate
  bad = bad + 1
  say "FAIL line" i "got <"g"> wanted <"w">"
end
/* a closed details is opened by its summary, as a person would */
s = b~documentNode~everyNamed("summary")[1]
c = .directory~new
c["element"] = s; c["tag"] = "summary"; c["type"] = ""
b~activateControl(c)
if b~render(0)~pos("hidden text") = 0 then do
  say "FAIL the summary did not open its details"; bad = bad + 1
end
b~close
if bad > 0 then do
  say "FAIL test_gaps" bad
  exit 1
end
say "PASS test_gaps ("want~items + 2 "checks)"
exit 0
::requires "Browser.cls"
::resource PAGE
<body><p id=log></p><p id=log2></p><div id=hold><x-gone></x-gone></div>
<button is="my-button">plain</button>
<iframe src="/inner?a=1"></iframe><iframe></iframe>
<video src="/film.mp4"><p>no video here</p></video>
<audio title="A song"><source src="s.ogg"></audio>
<p><progress value=1 max=2>half</progress></p>
<p><meter value=3 min=0 max=4>3</meter></p>
<p><progress>busy</progress></p>
<details><summary>More</summary><p>hidden text</p></details>
<details open><summary>Open</summary><p>shown text</p></details>
<script>
var log = [];
customElements.define('x-gone', class extends HTMLElement {
  connectedCallback() { log.push('in'); }
  disconnectedCallback() { log.push('out' + this.isConnected); document.getElementById('log').textContent = log.join(' '); }
});
customElements.define('my-button', class extends HTMLButtonElement { connectedCallback() { this.textContent = 'made ' + this.localName; } }, { extends: 'button' });
var m = document.createElement('button', { is: 'my-button' }); document.body.appendChild(m);
setTimeout(function () { document.getElementById('hold').innerHTML = ''; }, 5);
setTimeout(function () { var d = document.querySelector('details'); document.getElementById('log2').textContent = d.open + ' ' + document.querySelectorAll('details')[1].open; }, 8);
</script></body>
::END
::resource WANT
in outfalse
false true
[ made button ] [ frame: /inner?a=1 ] [ frame ] [ video: /film.mp4 ] [ audio: A song ]
[#####.....] 50%
[#######...] 75%
[..........]
More
Open
shown text
[ made button ]
::END
