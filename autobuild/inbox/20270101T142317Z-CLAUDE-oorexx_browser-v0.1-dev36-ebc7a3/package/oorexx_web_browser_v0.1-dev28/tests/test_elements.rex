/* test_elements.rex - elements of a page's own: customElements.define, upgrade, the
   callbacks, shadow trees made by script, slots, and whose a property name is.
   Architecture: Tom Dyer. Code: Claude (Fable 5.2), 28 Dec 2026. */
b = .RexxmasBrowser~new(90)
b~loadHTML(.resources["PAGE"]~toString("L", "0a"x), 1, "https://a.test/")
got = .array~new
do l over b~render(0)~makeArray
  if l~strip \== "" then got~append(l~strip)
end
want = .resources["WANT"]
bad = b~notices~items
do n over b~notices
  say "FAIL a notice:" n
end
do i = 1 to max(got~items, want~items)
  g = ""; w = ""
  if i <= got~items then g = got[i]
  if i <= want~items then w = want[i]
  if g == w then iterate
  bad = bad + 1
  say "FAIL line" i "got <"g"> wanted <"w">"
end
if b~links~items \= 2 | b~controls~items \= 2 then do
  bad = bad + 1
  say "FAIL links and controls in shadow trees:" b~links~items b~controls~items
end
b~close
if bad > 0 then do
  say "FAIL test_elements" bad
  exit 1
end
say "PASS test_elements ("want~items + 1 "checks)"
exit 0
::requires "Browser.cls"
::resource PAGE
<body><p id=log></p>
<x-card title="First"><b slot=head>Head</b>body words</x-card>
<x-late n=2></x-late>
<script>
var log = [];
class XCard extends HTMLElement {
  static get observedAttributes() { return ['title']; }
  n = 1;
  constructor() { super(); log.push('ctor' + this.n + this.localName); this.attachShadow({ mode: 'open' }); }
  attributeChangedCallback(k, was, now) { log.push(k + '=' + was + '>' + now); }
  connectedCallback() {
    log.push('in' + this.isConnected + (this.shadowRoot instanceof ShadowRoot) + (this.shadowRoot.host === this));
    this.shadowRoot.innerHTML = '<style>.h{display:none} h3{display:block}</style><h3><slot name=head>none</slot>: ' + this.getAttribute('title') + '</h3><p class=h>hidden</p><div><slot></slot></div><x-inner></x-inner><a href=/go>go</a><input type=password name=pw value=secret>';
  }
}
customElements.define('x-card', XCard);
customElements.define('x-inner', class extends HTMLElement { connectedCallback() { this.textContent = 'inner made'; Promise.resolve().then(() => { this.appendChild(document.createElement('x-deep')); }); } });
customElements.define('x-deep', class extends HTMLElement { constructor() { super(); this.k = 'deep'; } connectedCallback() { this.textContent = ' ' + this.k + (this.getRootNode().host.localName); } });
var c = new XCard(); c.setAttribute('title', 'Made'); c.textContent = 'made by new'; document.body.appendChild(c);
document.querySelector('x-card').setAttribute('title', 'Changed');
customElements.whenDefined('x-late').then(function () { log.push('late'); });
setTimeout(function () { customElements.define('x-late', class extends HTMLElement { connectedCallback() { this.innerHTML = '<i>late ' + this.getAttribute('n') + '</i>'; } }); document.getElementById('log').textContent = log.join(' '); }, 10);
customElements.define('x-prop', class extends HTMLElement { get label() { return 'L' + this._l; } set label(v) { this._l = v; this.textContent = 'label is ' + this.label; } get value() { return 7; } remove() { return 'mine'; } });
var q = document.createElement('x-prop'); q.label = 'set'; document.body.appendChild(q); log.push(q.value + q.remove() + q.hasOwnProperty('label') + (delete q.label) + q.id + q.localName);
var u = document.createElement('x-un'); u.label = 'before'; document.body.appendChild(u); customElements.define('x-un', class extends HTMLElement { constructor() { super(); var v = this.label; delete this.label; this.label = v; } set label(v) { this.textContent = 'un ' + v; } });
</script></body>
::END
::resource WANT
ctor1x-card title=null>First intruetruetrue ctor1x-card title=null>Made
title=First>Changed intruetruetrue 7minefalsetruex-prop
Head: First
body words
inner made deepx-cardgo[********__________________________]
late 2
none: Made
made by new
inner made deepx-cardgo[********__________________________]
label is Lsetun before
::END
