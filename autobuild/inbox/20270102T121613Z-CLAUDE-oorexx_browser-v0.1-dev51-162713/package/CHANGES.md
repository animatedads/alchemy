# From rexxmas-browser v3.0.21 to these packages

Architecture: Tom Dyer. Written by Claude (Opus 5.6), 23 December 2026.

## dev51, 2 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. Engine v0.9-dev29, browser
v0.1-dev40, plugin v0.1-dev48 (its manifest). Twenty-nine more JavaScript libraries were compared with jsdom (AngularJS,
jQuery UI, DataTables, Tippy, Choices, Leaflet, KaTeX, markdown-it, CodeMirror, Quill, Vue Router and others), and about 130
values of styles.

Wrong in the engine until now, in every version before:
- a number made by a calculation or from a text kept its zeros at the end when it became text: 2.5 * 4 was "10.0",
  1.25 - 0.25 was "1.00", Number("1.50") was "1.50". Prices and sizes that a page works out were shown so, and such a
  number did not find its key in an object;
- toLowerCase, toUpperCase, normalize and regular expressions with i knew West European, Greek and Russian letters only.
  They know all scripts now, from a table made from the Unicode database;
- a class with fields that end with their line, as compressed scripts have them, was a syntax error (Tom Select);
- RegExp.$1 to $9 and the like did not exist (Showdown); the text of a function has its parameters now, AngularJS reads
  them; a function given as the value of a parameter gets its name;
- array functions on a number, on an object whose length is a text, and on one with gaps.

In the page: a style takes only values that the property can have, and the one before it stays, as in browsers
(color: nocolor, width: 10); colours and lengths are given back in the browsers' form; webkitTransform is transform; a name
that is no property is a thing of the script's own. Properties that are not named in the table CSSKINDS are not judged.

Known to differ: Tom Select reads 65,000 characters when it is first searched and meets the 10-second limit; jQuery UI with
five widgets does as well. Ten values of styles, named in test_dom, most of them because jsdom is not as browsers are.

## dev50, 2 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. Engine v0.9-dev28, browser
v0.1-dev39, plugin v0.1-dev47 (its manifest). Forty-six well-known JavaScript libraries (jQuery, React, Vue 2 and 3, Alpine,
htmx, Backbone, Knockout, Mithril, D3, RxJS, MobX, DOMPurify, axios, Select2, Bootstrap and others) each did a small task
here and in jsdom, and the answers were compared. What differed is mended, apart from what stands at the end.

Wrong in the engine until now:
- Math.round gave one too much or too little for negative numbers (-1.7 and the like), and -0 was lost;
- an array behind a Proxy lost changes: shift, unshift, splice, sort, reverse and fill did not reach the traps. Vue 3,
  Alpine and MobX keep their lists so, and the page did not follow;
- a function called by its name inside `with (box)` did not get the box as this;
- `instanceof` with a bound function was false; an object with Symbol.hasInstance was refused; the class above the typed
  arrays did not exist (axios stopped on it);
- the constructors of async functions and generators, which scripts take from a prototype, could not be called;
- a date of one letter stopped the script; indexOf, includes and startsWith with a negative start;
- splice on a long array is about 800 times faster.

Wrong in the page until now:
- querySelectorAll found what stands in a <template>;
- XML was read as HTML: DOMParser with text/xml, responseXML and XMLSerializer keep the names' capitals, name spaces and
  CDATA, and XML with a fault gives a parsererror;
- DOMPurify did not take out onerror and javascript: links here. It reads the page by way of the getters on the
  prototypes; these are there now, and the same attribute is the same object each time;
- body.offsetParent was the body itself, so a script that climbs by it never ended (Select2);
- elements of a formula (MathML) have their own name space; canvas, video, more attributes and constants.

Known to differ: lodash's isArguments says no; jQuery's :visible, where jsdom has no sizes; seven more lines in
node_known.txt, six of them only the order in which a Proxy is asked; two cases of XML.

## dev49, 2 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The browser is v0.1-dev38, the
plugin v0.1-dev46 (its manifest). The reading of HTML and the nodes were compared with jsdom, 116 cases; they are now a part
of test_dom ("tree").

How a page is read, as browsers do it now:
- a form inside a form is no form: before, its fields were sent by the inner one, or not at all by the outer;
- a link ends one that was left open, a heading ends a heading, a button a button;
- text and other things that stand loose in a table are shown before it; table parts without a table are left out; a col
  gets its colgroup;
- what stands in an iframe is text and no part of the page: before, its links and fields were;
- </br> is a <br>; <!-->, <!x> and </ x> are comments; NUL is left out;
- &nbsp; in an attribute, such as a field's value, stays what it is and is sent so.

What a script sees: DOMParser keeps title and head; a node moved to another document belongs to it; children.name;
style.marginTop after margin; innerText = with line ends makes <br>; getAttributeNS finds xlink:href by href.

Known to differ: nine of the 116, named in test_dom. In two of them browsers do as we do.

## dev48, 2 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. Addresses v0.1-dev3, engine
v0.9-dev27, browser v0.1-dev37, plugin v0.1-dev45 (its manifest). Addresses were compared with Node 22: 507 pairs of a base
and a reference for the engine's URL, 305 of them for the browser's own WebUrl (test_url, test_node part 8).

Where the browser WENT was wrong in these cases, and is right now:
- "/a//b" lost its empty part and became /a/b; a link such as /web/2020/http://e.test/ came out damaged;
- "#part" on a page whose address had a # kept the old one;
- "\\" was not read as "/"; "http:x" and "https:/host" were no address; %2e%2e was not read as "..";
- a name in letters of another script (https://www.münchen.de, .рф) was refused; it goes as xn-- now, and is shown so. A letter
  that only looks like another (full width and so on) is still refused;
- a number as a host (2130706433, 0x7f.1) is shown as the address it is. It was refused as private before, and is now.

The engine's URL: brackets, ', | and \ escaped as the standard says; href = nonsense is a TypeError.
The engine and the browser each read host names (JSHostName, WebHost), since neither needs the other; test_names fails
when they differ.

An event cannot be sent again while it is being sent, and is heard again when it is sent a second time after that;
script.async is true for a script that a script made; image.complete is false for a picture with an address, for none is fetched.

## dev47, 2 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The browser is v0.1-dev36, the
plugin v0.1-dev44 (its manifest). Forms were compared with jsdom, 79 cases; they are now a part of test_dom.

What a form SENT was wrong in these cases, and is right now (test_person PE22 to PE25):
- a text area whose text begins on the next line sent one line end too many;
- line ends go as CR LF, as the standard says;
- a field inside a datalist was sent, and is not any more;
- a select of several lines with nothing chosen sent its first option; it sends nothing;
- an option in a disabled optgroup was sent;
- a slider that nobody moved sent nothing or "", and sends its middle; a colour field sends #000000;
- a file field sends its name with nothing in it;
- a number, date, month, week or time field holds only such a value. What a person types there that is none is not sent:
  the answer says "must be a number" or "must be written as 2027-01-31".

What a script sees:
- form.elements.size.value of radio buttons, document.forms.name, form.method, enctype and action as browsers give them;
- String(link) is its address, and link.search, hash, pathname and so on can be set;
- valueAsDate, valueAsNumber for dates, input.list, files, indeterminate, progress and meter as numbers, output's default value;
- :valid, :invalid, :default, :indeterminate, :placeholder-shown; :disabled counts the fieldset;
- a radio button that is on already tells nobody of a change; stepUp keeps to the steps; setRangeText with one argument works
  (it ended the script before);
- new FormData(form, button) refuses a button of another form.

Known to differ from jsdom: eight of the 79, named in test_dom. In four browsers do as we do. Four are ours to mend: "http:foo" as
an address within an http page, an event sent again while it is being sent (InvalidStateError), image.complete, and script.async of
a script that was made by a script.

## dev46, 2 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev26,
the plugin v0.1-dev43 (its manifest). The engine was compared with Node 22, line by line; the cases are now a test.

- JSON.stringify IGNORED its second and third argument (the list or function that picks the fields, and the indent). A page
  that names the fields it means to send has sent all of them. It now picks, calls and indents as Node does, calls
  toJSON with its key and unwraps new String and its like.
- Numbers of more than 15 digits were written wrongly ("1.2345678901E+19", in JSON too), and a product above 2 ** 53 was
  not rounded to 53 bits, so that hashes with |0 and >>>0 came out differently. Both are as in Node now, also %, 1e-7,
  Infinity from 1e300 * 1e10, toFixed (1.005 gives 1.00), Number('0b101') and toString(2 to 36).
- a?.b.c.d is undefined when a is null or undefined; before, .c threw a TypeError. The same for calls and delete.
- Math works with 24 digits inside: Math.log10(1000) is 3 and Math.log2(8) is 3, not a little less. The hyperbolic functions
  are in ooRexx now. Each call of sqrt, sin or pow takes about 0.1 ms longer.
- class A extends Array: A.from, A.of, map, filter, slice, splice and concat give an A.
- A repeated group in a regular expression forgets its captures at each turn. RegExp('/').source is \/.
- localeCompare and Intl.Collator put signs before digits before letters, and small letters before capitals.
- new Array(-1) is a RangeError, 'a' in 'b' a TypeError; lastIndexOf takes its second argument; Object.assign takes a text;
  concat knows Symbol.isConcatSpreadable.
- tests/test_node.rex: 1,184 lines as Node 22 wrote them, in seven files. tests/node_known.txt lists the 29 that differ, and the
  test fails when one of them comes right, so that the list stays true. test_perf had three values of Math with a wrong last
  digit in it; they are Node's now.
- Known to differ: 0.1 + 0.2 is 0.3 (we count in decimal); a function's text is not its source; arguments[0] = x does not
  change the parameter; reading a let before its line gives no error; arguments calls itself an Array; a class that extends Promise
  gets plain Promises back; the last digit of some fractions in toString(3) and the like.

## dev45, 2 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev25,
the plugin v0.1-dev42 (its README, and the new names in its manifest).

- A regular expression without the flag u or v works in units of 16 bits, as in JavaScript. Before, it took whole
  characters, so [\ud800-\udbff][\udc00-\udfff], by which most libraries find an emoji, found none, and . took one
  character where JavaScript takes half. What is found is put together again. Long loops are no slower. Six checks of
  Lodash's own pattern for a character agree with Node.
- {...'text'} gives an object its characters. replaceAll joins two halves that meet.
- The README says what a notice with "Rexxmas internal error 98.941" is (see dev44), as the clarify chat asked.
- handover tool raise_gc.rex shows the fault of ooRexx r13762 without the browser: 129 of 300 raises are wrong there, none
  on r14252.
- Still wrong: two halves that meet in a template text (`${half}${half}`).

## dev44, 2 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev24,
the browser v0.1-dev35, the transport v0.1-dev17, the plugin v0.1-dev41.

dev43 FAILED on Autobuild and is not on main; its changes come with this one. THE CAUSE IS FOUND, for dev27 and dev39 too:
a fault of ooRexx 5.3.0 r13762 (17d0d8c), which Autobuild runs. RAISE SYNTAX makes the error's number first and then works
out ADDITIONAL; when the garbage collector runs in between, the number is gone, and the program ends with 98.941 "Unknown
error number ... found 0.0" or with a value that has turned into another. The ooRexx developers mended it in r13920
(10 December 2026). A JavaScript engine in ooRexx raises for each exception of a script, so it meets this often.

- All parts make what they raise BEFORE the RAISE now, so that nothing is left to be worked out (113 places).
- Measured with Autobuild's revision, test_round7_typed and test_collections: before, 3 of 150 runs failed; now 0 of 440.
  With r14252 before the change: 0 of 450.
- One place is left: throw in a script (execStmt), which this lane was told not to touch. The cure for it, and for every
  other ooRexx program of the estate, is ooRexx r13920 or later on the machine.

## dev43, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev23,
the browser v0.1-dev34, the plugin v0.1-dev40 (the new names in its manifest only). Found by whole tasks on public pages.

- WRONG TEXT, mended: a character above the first 65536 that a script writes as two escapes (\ud83d\ude00, as most
  packed scripts do) became two broken ones, on the page and in what was sent. So did two
  halves that met by join, replace or padStart. Array functions on a text that is not all ASCII took bytes for characters.
- eval("...") by that name sees the names of the place where it stands. To dev42 it saw the page's only, so scripts packed
  by webpack for development (nhs.uk search) did not run. Its var and function go to the function around it, in strict code
  they stay in it. The time budget and the limits count for it as before.
- \p{...} in a regular expression: all categories, scripts and yes/no properties, from the Unicode database
  (src/JSUnicode.cls, made by a program). Before, 30 were refused, such as Emoji_Presentation (rfc-editor.org), and the
  rest were rough: many capital letters were not \p{Lu}. tests/test_unicode.rex has 69 lines as Node has them.
- URIError and EvalError are there; decodeURIComponent of a broken text throws, as it must. reportError. Object.keys,
  values, entries and the like take a text or a number.
- The panel's test (v0.1-dev5, test only) gives the panel 10 seconds to end after Escape. It takes 1.3. The test
  stopped waiting when the terminal closed, which is earlier, so it failed by chance.
- Still wrong: two halves that meet in a template text, a regular expression over halves without the flag u, {...'text'}.

## dev42, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The transport is
v0.1-dev16, the browser v0.1-dev33, the plugin v0.1-dev39.

- A YES WENT TOO FAR, mended. Without a uMI, a person's yes to the data of a script was for the address and the method
  only. A script that made other data at the second click sent data that the person had not seen: shown item=1, sent
  item=2. The README promised "only with the same body as shown"; with a uMI it was so, and for forms it was so. Now a
  changed body or a changed header asks again, in both (WT66, WT67, BH73, UH73). All versions to dev41 have the fault.
- Headers that a page's script sets (Accept, X-CSRF-Token, X-Requested-With ...) go to the page's own site. To dev41
  they were dropped and nothing was said, so a site that wants a token refused the data. A person who is asked for a
  yes sees each as "(header) name" (WT60, BH70 to BH72, UH70 to UH72).
- What does not go: Cookie, Host, Origin, Referer, User-Agent, Sec-..., Proxy-... and the like; X-HTTP-Method-Override
  on a GET, as it would make a GET change something; all of them to another origin, with a notice (WT61 to WT65, AD19).
  The network's side decides that, also when the page is in a uMI.
- Correction to dev40 below: the suite was repeated about 120 times here, not 160.

## dev41, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev22,
the browser v0.1-dev32, the plugin v0.1-dev38 (the new names in its manifest only).

- WRONG REQUEST, mended: fetch(new Request(address, options)) asked for the address "[object Request]" with GET; the
  method and the data of the page were lost. Nothing went to another host. new Request with a relative address failed (AD18).
- WHOLE PAGE LOST, mended: a page that watches its own attributes, and whose scripts were stopped after 10 seconds, came
  back as INTERNAL. It is shown now; the browser's own marks (data-rexxmas-...) are no longer told to the page (AD16, AD17).
- Import maps (script type=importmap, with prefixes and scopes). To dev40 a module by name was not found, so no script
  of such a page ran. The site list decides as before: a map opens no other host (AD11, AD13 to AD15).
- A module is asked for once, however many name it (AD12). To dev40 each import asked again and used up page-requests.
  A page of HTML in the place of a module is not run; a notice says so.
- Dates, times and numbers as Node writes them in en-GB, en-US, de, el, fr and ru, and every IANA time zone with summer
  time (src/JSIntl.cls; the data is made by a program from the Unicode CLDR and the IANA database). tests/test_intl.rex
  has 347 lines. Of 4000 random cases 98 in 100 were as in Node. Not as in Node: rare mixtures of fields (an era without
  a year, a weekday with seconds), and some names of zones in the past. Before, every language came out as English, a
  time zone that was asked for was ignored, and toLocaleTimeString added seconds.
- "en" alone is written as en-US, as browsers do; it was en-GB.
- Other languages (es, it ...) are still written as en-GB. formatRange writes both dates in full. getTimezoneOffset is 0.

## dev40, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev21
(its tests only), the plugin v0.1-dev37 (the new names in its manifest only). All else is as in dev39.

dev39 FAILED on Autobuild and is not on main; its changes come with this one. The engine's test_collections ended with
"Unknown error number specified on RAISE SYNTAX; found 0.0", where the program says 93.900. dev27 had failed in the same
suite, lines later, with a value that had turned into another. Both came after the test makes a second engine in one
program. Autobuild runs ooRexx 5.3.0 r13762; here it is r14252, with no failure in 160 runs. So it is taken for a fault of
that interpreter, not proved. The check of a second engine is now a program of its own, tests/test_second.rex. The plugin
has one engine in each worker.

## dev39, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev20,
the browser v0.1-dev31, the plugin v0.1-dev36. Transport, panel and url have not changed.

TEXT THAT IS NOT ALL ASCII, mended in the engine. It counted bytes where JavaScript counts letters. So '\xe9', which
minified scripts use for every accent, and String.fromCharCode(233) gave a broken byte; btoa(unescape(encodeURIComponent(x)))
was encoded twice, WRONG DATA SENT by pages that log in or report in that way; Greek and Russian text was cut in the midst
of a letter. Length, places, cutting, regular expressions, base64 and a page's own texts count in units of UTF-16 now.
Text that is all ASCII goes the way it went, as fast. New in the engine: tests/test_text.rex, 30 cases as Node has them.
The engine's own tests that stood for bytes (11 lines in three files) say now what JavaScript says.

A TIMER THAT FAILED STOPPED ALL OTHER TIMERS of the page until the next step. Now each stands alone; window hears "error"
(onerror too) and "unhandledrejection", and when the page has dealt with it the user is not told.

ENTER. The tool submit gives a field the Enter key, as a person would. A page that uses the key itself (a list, a chat)
works: todomvc.com takes a new item. WRONG SEND, mended: a page that says no to Enter was not asked. KEYS: a page that
listens to keys hears them one by one as the tool types, and can refuse one.

OWN ELEMENTS hear at once that they came into the page or left it (after the script before). WHAT PAGES TAKE FOR GRANTED:
console.group and the like (they failed), FileReader, Selection, createObjectURL, performance.measure, nineteen kinds of
event, Response.formData, closed shadow trees, setTimeout with a text, localStorage's keys, dates as mail and HTTP write
them, the order of words with accents, getComputedStyle with rgb() and margin-left.

tests/test_dom.rex has a second set, api_cases.js: 109 cases. Together 263, 251 as in jsdom; of the 12 others 11 are not
faults of ours. The twelfth: dates by Intl are still simple, and time zones are not known.

## dev38, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The browser is v0.1-dev30,
the plugin v0.1-dev35 (the new names in its manifest only). Engine, transport, panel and url have not changed.

A PERSON'S CLICK is heard as a browser tells it: pointerdown, mousedown, the focus, pointerup, mouseup, click, with the
button and the keys (they were undefined). Menus that open on pointerdown open. Typing gives a field the focus first. A
page may keep the focus by saying no to mousedown. isTrusted stays false, as before.

THE EVENT formdata comes before a form is sent and for new FormData(form): a page that adds its token there is served.
What it adds is sent; whether and where a form goes is decided after that by the same rules. A guard still holds.

link.sheet and the links in document.styleSheets: their rules can be read and changed; those of another site are refused
with a SecurityError, as the standard says. A disabled link does not count.

PARSING: <b>1<i>2</b>3</i> as the standard has it, also over the end of a paragraph. In drawings (svg) the names have
their capitals: linearGradient, viewBox.

TWO BROWSERS IN ONE PROGRAM: an element moved while a page was read got its class from the other browser's engine
(k instanceof HTMLElement was false). The plugin has one browser in each worker and was not touched by it.

tests/test_person.rex: 12 checks. tests/test_dom.rex: 154 cases, 150 as in jsdom; none of the 4 others is a fault of ours.

## dev37, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The browser is v0.1-dev29,
the plugin v0.1-dev34 (the new names in its manifest only). Engine, transport, panel and url have not changed.

SCRIPTS AND STYLE SHEETS THAT A SCRIPT ADDS are fetched and run (they never were), in their order, each told "load" or
"error". They come by the same way and under the same rules as the page's own: site list, profile, size, number of
requests; 24 of them for a page. On a page of 200 words or more as it was sent, added scripts wait until something is done
on the page (a click, a word typed) and run before it: on Wikipedia they took twice the time and added no word. The page
says how many wait. tests/test_added.rex: 10 checks.

PAGES LACKED SCRIPTS WITHOUT A WORD. Only 12 scripts and style sheets of a page were fetched and nothing said so:
developer.mozilla.org and mozilla.org each lacked five. Now 40, and a notice counts what is beyond.

STYLE. element.style and the attribute are one: what a script writes stands in outerHTML and is told to observers. An
!important of a style sheet is stronger than what a script sets without it; the inline !important counts.

FORMS AND TABLES: form.elements by name, form.q, labels, label.control, form="id", new Option, select.add, select.options
as a list that can be written, selectedOptions, the selection in a field, stepUp, valueAsNumber; insertRow, rows, cells and
the rest. TEXT: Range does what it says (its methods were empty). ADDRESS: history.pushState, back, location.hash and
popstate, for addresses of the same site only; nothing is fetched by it.

OBSERVERS: what an IntersectionObserver or a ResizeObserver watches is reported once, as in view: the whole page is. A
list that goes on without end is told so three times.

PARSING: tbody and tr put in where they were left out; the next li, dd, td ends the one before; attributes keep their
order; document.doctype. An element's id is a global name.

tests/test_dom.rex: 152 cases, 145 as in jsdom. Of the 7 others three are jsdom's own, one is on purpose, three are ours.

## dev36, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The browser is v0.1-dev28,
the plugin v0.1-dev33, the transport v0.1-dev15 (its test site only). The engine has not changed.

WRONG DATA SENT, mended. To dev35 a form was sent although the page's own guard said no, when that guard was
- a listener on window, in either phase, or window.onsubmit;
- event.returnValue = false;
- an onsubmit or onclick attribute that a script wrote after the page had loaded (innerHTML, setAttribute).
BS130 looks at what the server got for thirteen guards (one page has none, and is sent).

THE PROXY. The keys of HTTPS connections are passed back to the proxy only when its settings file says "keys on". In
dev34 and dev35 they were unless it said "keys off". Tom Dyer's decision of 1 January (REQ-00018659); PX25 and PX26.

EVENTS go as the DOM standard has it: down from the window, at the target, up again; capture, once, passive and signal;
a listener that is removed while the event is on its way is not called; window.on... and <body on...>; composed.

CLICKS BY A SCRIPT, element.click(): a disabled button does nothing; a box is ticked before its click is heard; a label
passes the click on; a summary opens its details; a submit button sends by the same rules as form.requestSubmit().
A person's click on a label reaches its field too.

OBSERVERS. MutationObserver reports (it was an empty shell), with records as jsdom gives them.

COMMENTS in HTML that a script gives: those at the top of it, and <?mark>, were thrown away. Lit finds the places in its
templates by those marks.

SELECTORS: :is, :where, :has, :scope, :not with a list, the -of-type family, of in nth-child, escapes (Tailwind's
.sm\:hidden), names beyond ASCII, [a=b i], quotes with brackets in them. A wrong selector is an error, as a page expects.

LISTS. childNodes, children and getElementsBy... are live, and one object each: while (list.length) came to no end.
Also: DOMException for what may not be done to the tree, splitText and the other methods of texts, the focus and its
events, HTMLDivElement and the other interfaces, element.attributes by name, classList as the standard has it.

tests/test_dom.rex runs 139 cases and compares them with jsdom: 107 agree, 32 are known to differ and are named in it.

## dev35, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev19,
the browser v0.1-dev27, the panel v0.1-dev4, the plugin v0.1-dev32, the transport v0.1-dev14 (its test site only).

WRONG DATA SENT, mended. To dev34:
- a script that ticked one radio button left the other ticked too, and both were sent;
- new FormData(form) was empty, so a page that sends its form with fetch sent nothing of it;
- new URLSearchParams(formData) was empty (the engine);
- a select with several choices sent only one; a disabled option was sent.
What a field holds, and whether it is ticked or chosen, is now kept apart from the attributes, which say only how the
page began it (HTML standard). So reset, defaultValue, defaultChecked, the step of a number, getAttribute, innerHTML and
cloneNode are right too, and a typed password no longer stands in the page's HTML. A script's reset() works at once,
also while the page loads: it sends nothing. tests/test_controls.rex: 41 cases as jsdom has them, but for the disabled
option, where jsdom differs from the standard. BS125 to BS129 look at what the server got.

SHADOW TREES. :host, :host(...), :host-context(...) and ::slotted(...) count, below the page's own rules as the standard
has it. What a component hid in that way was shown. getComputedStyle within a shadow tree answered by the page's rules.
tests/test_sheets.rex: 35 checks.

## dev34, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The plugin is v0.1-dev31.
Nothing else has changed.

THE PROXY (Tom Dyer's design and yes, 1 January; asked for by lane cornerman-proxy, REQ-00018239). The rules line
"proxy FILE" sends all traffic by oorexx_cornerman_proxy; FILE has the address, user, token, route, and whether HTTPS keys
are passed back (yes unless it says no). See README, "By the estate's proxy", and src/TransportChoice.cls. Without the
line nothing is different. With it nothing goes direct, whatever is wrong.
Tests: tests/test_proxy.rex, against the proxy package as it is on main: TCP with a user for each worker, TCP with µMIs,
encrypted XTP; HTTPS with keys on and off. For programs: BrowserSession~new refuses rules with a proxy when it is not
given a transport; .TransportChoice~make makes it.

## dev33, 1 January 2027

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The browser is v0.1-dev26,
the plugin v0.1-dev30. Tests: tests/test_sheets.rex, 16 checks.

- Style sheets made by a script count now: new CSSStyleSheet, replaceSync, replace, insertRule, deleteRule, disabled,
  media, and document.adoptedStyleSheets and shadowRoot.adoptedStyleSheets. They were accepted and drew nothing, so what
  a page hid that way was shown.
- style.sheet and document.styleSheets exist: style libraries add their rules with style.sheet.insertRule, which failed
  ("undefined"). The rules count until the element's text is changed, as in a browser.
- The browser reads these sheets as plain properties; no code of the page runs for it.

LOST ORDER (the host, BrowserHost.cls). A worker that took an order just as the host ended it (too much memory, too long,
or it stopped by itself) lost that order: the host had looked before the worker said what it was doing, and nobody told
whoever asked, who waited until his own time was up. The host now looks again once the worker has ended. An order that
was answered in time is not answered a second time. In all versions to dev32; found because a full test failed once on
it. Test tests/test_lost.rex makes it happen each time. Check BH26 of test_host compared a text with a number and could
not fail; it can now.

Not there: link.sheet (null), :host and ::slotted in a shadow tree's sheet, rule.style.

## dev32, 31 December 2026

Written and coded by Claude (Opus 5.6); architecture Tom Dyer; engine and first browser Muse. The engine is v0.9-dev18,
the browser v0.1-dev25, the plugin v0.1-dev29, the transport v0.1-dev13 (its test site only).

SAFETY. A page's own check of a form was overruled. element.setCustomValidity(reason) was thrown away and
checkValidity() always answered true, so a form that the page had marked as wrong ("the passwords differ") was sent.
To dev31. Both are obeyed now (BS115, BS116).

FORMS. Before sending, as the HTML standard says and not only "required": type email, url and number, pattern, min, max,
step, minlength and maxlength (these two only for what was typed), and the page's own reason. The notice says which field
and why. element.validity, validationMessage and willValidate exist, invalid events are raised, novalidate and
formnovalidate send as before. BS115 to BS124; 81 values compared with jsdom, 78 agree. The other three: a script sets a
number that is off its step and has no min. A browser refuses it; here it is sent, because the page model does not keep
a control's first value apart from what a script sets.

ENGINE. for..of asks an iterator for one value at a time, so an endless generator with a break works, and a loop left by
break, return, continue of an outer loop or a throw calls the iterator's return(), so its finally runs. An array that
grows or shrinks in the loop is walked as it stands. [a, b] = iterator takes two values and closes it. To dev31 the
iterator was read to its end first and never closed. 32 cases, all as Node 22 (test_collections). An endless loop still
meets the script limit.

LOOKED INTO, nothing to mend
- open-wc.org's second script error (reading 'id') is the site's own: Node 22 with jsdom throws it at the same place.
- www.bbc.co.uk/news in the live round of dev29 was not an empty page. The network of the test workspace refuses that
  host (403, "Blocked by egress policy"), and the browser had said so.

## dev31, 31 December 2026

Written and coded by Claude (Sonnet 5.6); architecture Tom Dyer; engine and first browser Muse. The browser is
v0.1-dev24, the plugin v0.1-dev28, the transport v0.1-dev12 (its test site only). Test BS114.

- element.slot was missing, so a script could not find a child by its slot. It answers the slot attribute, and setting
  it sets the attribute. Found on open-wc.org.
- open-wc.org still has a script error after this one ("reading 'id'" of undefined). Its cause is not established.

## dev30, 31 December 2026

Written and coded by Claude (Sonnet 5.6); architecture Tom Dyer; engine and first browser Muse. The browser is
v0.1-dev23, the plugin v0.1-dev27, the transport v0.1-dev11 (its test site only). Tests BS106 to BS113.

- meta refresh of 5 seconds or less is followed, once, under the same rules as any page, with a notice. It was ignored.
  Not followed, with a notice: a longer delay, a second step, an address that is refused. A refresh inside noscript
  is not read when scripts run.
- window.open made the script fail ("open is not a function"). It now answers null, as a blocked pop-up does, with a
  notice.
- window.location = address was dropped without a word. It now gives the notice that location.href gives.
- A file field was drawn as a text box. It is drawn as "[ file: none can be sent ]". No file is ever read.
- Tested, no change needed: choosing in a select raises input and change; a download link is refused as not a page.

Not changed: a script that sets location is told to the user and not obeyed.

## dev29, 31 December 2026

Written and coded by Claude (Sonnet 5.6); architecture Tom Dyer; engine and first browser Muse. The plugin is v0.1-dev26,
the transport v0.1-dev10 (its test site only).

- A page that comes back with nothing on it now says so in a notice, with the HTTP status. It was "OK" and silent.
- Tested, no change needed: an approval that was asked for and then left (session closed, another page read, a newer
  approval, back) refuses its old number and sends nothing (BS103).
- The engine's test_collections failed once on Autobuild in dev27 ("does not understand message ISOBJECT", WeakSet part),
  with the engine of dev26 unchanged. 40 reruns here had no failure. Not found; not changed.

LIVE ROUND, 31 December, one fetch of each front page (the round used dev28). Line counts were not recorded.

| page | code | s | notices | what a reader would miss |
|---|---|---|---|---|
| www.gov.uk | OK | 6.1 | none | nothing seen in notices |
| www.gov.uk/browse/tax | OK | 5.9 | none | nothing seen in notices |
| www.python.org | OK | 3.1 | jQuery not on the site list; one document.write | what jQuery and document.write add |
| en.wikipedia.org/wiki/Rexx | OK | 5.9 | none | nothing seen in notices |
| react.dev | OK | 15.7 | scripts had more to do | what later scripts add |
| vuejs.org | OK | 12.9 | scripts stopped at 10 s | what the scripts add after that |
| developer.mozilla.org | OK | 2.7 | none | nothing seen in notices |
| www.bbc.co.uk/news | OK | 0.4 | none; no title, no text | all of it |
| news.ycombinator.com | OK | 2.5 | none | nothing seen in notices |
| www.rexxla.org | OK | 1.7 | style sheets off the list; jQuery not there | what jQuery adds |
| news-cy.com | OK | 2.1 | none | nothing seen in notices |
| www.legislation.gov.uk | OK | 11.3 | the site's own SyntaxError; more to do | unknown |
| archive.org | OK | 12.5 | scripts stopped at 10 s | most of it: the page is built by scripts |
| open-wc.org | OK | 7.7 | fonts off the list; TypeError in a script (removeAttribute of undefined), not yet looked into | unknown |
| material-web.dev | OK | 13.5 | scripts stopped at 10 s; fonts off the list | what the components draw |

Each title matched its site, bbc's apart, which had none.

## dev28, 31 December 2026

Written and coded by Claude (Sonnet 5.6); architecture Tom Dyer; engine and first browser Muse. Gaps in the page model.
The engine is v0.9-dev17, the browser v0.1-dev22, the plugin v0.1-dev25.

ENGINE
- for..of over a Map or a Set walks it as it stands: what the loop adds is visited, what it deletes is not. So do the
  iterators of keys(), values() and entries(). Besides JSCollections and the iterator's next in JSBuiltins this took a
  branch in JSInterpreter execForOf (not evalExpr, execStmt or callFunction).
- Object.prototype.toString of a proxied Date is [object Object]. Date.prototype has no toStringTag, as in a browser.

BROWSER
- isConnected answered a string, so a removed element still said it was in the page. It answers false now.
- disconnectedCallback runs, after the script or timers that removed the element have ended (not in the middle of
  them; an element moved within the page gets neither callback again).
- Customised built-ins: define(name, class, {extends: "button"}), <button is="name">, createElement(tag, {is}).
- Drawn: [ frame: SRC ] (never fetched), [ video: ... ], [ audio: ... ], progress and meter as a bar with a percentage.
- A closed <details> shows its summary only, and the summary is a button that opens and closes it. One with no summary
  is shown whole.

OPEN
- adoptedStyleSheets: an assignment is accepted and the sheets draw nothing. Applying them needs their rules kept to the
  shadow tree they were given to, which the style reader does not do yet.
- for..of over anything else still reads it to the end before the loop starts, so an endless generator with a break
  does not work there. Found while doing the Map and Set case; not changed.

## dev27, 31 December 2026

Written and coded by Claude (Sonnet 5.6); architecture Tom Dyer; engine and first browser Muse. Forms and controls as the
HTML standard has them. The browser is v0.1-dev21, the plugin v0.1-dev24, the transport v0.1-dev9 (its test site only);
the engine is v0.9-dev16 as before. Found by writing what the standard says first and then testing (BS80 to BS102).

| case | ours before | ours now (as the standard) |
|---|---|---|
| session submit, the form's button has onclick="return false" or confirm() | SENT (the button's guard was never run) | the button is clicked; guard holds |
| control in a disabled fieldset (click, submit) | clicked and sent, its fields sent | refused; fields left out; first legend excepted |
| checkbox or radio, click canceled | stayed changed | as before the click |
| radio clicked twice; others of its group | unticked itself; others stayed ticked | stays; others unticked |
| required field empty | sent | not sent, the notice names it (novalidate and formnovalidate send) |
| script form.submit(), requestSubmit(), reset() | did nothing | done after the script ends, under the rules; submit() raises no submit event |
| formaction, formmethod | ignored | obeyed |
| button or field outside the form with form="id" | ignored | belongs to the form |
| two submit buttons, session submit | neither one's name sent | the one pointed at, else the first |
| input type=image | not a button | sends name.x=0, name.y=0 |
| reset button | nothing | the fields as they were before a person changed them |
| a handler throws | silent | notice "a script failed" |
| link or form with target=_blank | silent | notice; shown in the same window |
| fields of type time, color, range, month, week, datetime-local | left out | sent |
| method get with a query in the action | appended to it | replaces it |

Kept different from a browser, on purpose:
- A page does not send or empty a form while it loads (a script's auto-post): a notice says so.
- A javascript: link is not run; the notice says it was not followed.

Not done: pattern, length and address-form checks (only "required"); reset does not undo a value a script set;
method=dialog only says it was not sent; select multiple sends one value.

## dev26, 30 December 2026

Written and coded by Claude (Fable 5.2). SAFETY. The browser is v0.1-dev20, the plugin v0.1-dev23, the transport v0.1-dev8
(its test site only); the engine is v0.9-dev16 as before. Reported by Claude (Opus 5.6), lane sleeper-hold / ringside,
REQ-00016963 and REQ-00016965, with the cause of the first half.

THE FAULT, in every version to dev25
- A handler set by attribute or by property that returns false did not cancel its event. So a form guarded by
  onsubmit="return confirm('Sure?')", by onsubmit="return false", by a button's onclick="return confirm(...)" or by
  form.onsubmit = function ... was SENT, and the page's question was thrown away with the old page. A browser asks and does
  not send. Only a guard with addEventListener and preventDefault held. The same for a link with onclick="return false".
  With effects HOLD the person still saw an approval; with effects ALLOW the data went.

BROWSER
- Such a handler's false cancels the event (DOMNode dispatchEventObject). The five guards of the report answer as Chrome.
- A page's question (confirm, prompt) is kept in browser~asked with its answer, and is no longer lost with the page.
  The answer is no. browser~answerYes(text) gives yes once, to a confirm with exactly those words.
- A form with no named field is sent, with nothing in it, after its submit event (it was dropped in silence: Delete, Lend,
  Log out). With method get its address is opened as it stands.
- A form that the page's script stopped or took over gives a notice; before, the caller was told nothing.

PLUGIN
- An answer has "questions" (kind, text, answer) when the page asked, and a notice that what it guards was not done.
- click and submit take yes_to: the exact text of a question that an earlier answer showed. Yes holds for one question
  of that one action. What the page then sends goes through the rules as always: NEEDS_APPROVAL with effects HOLD,
  REFUSED with NEVER.
- A form that waits for approval since an earlier action was given again as the result of the next click (a second
  NEEDS_APPROVAL for a click that sent nothing). Now only the action that led to it says so.
- Checks BS60 to BS71 (test_session), page /guard of the test site; the manifest's credit names both models.

## dev25, 29 December 2026

Written and coded by Claude (Fable 5.2). The engine is v0.9-dev16, the browser v0.1-dev19, the plugin v0.1-dev22 (only the
list of files for an MI). Found on vuejs.org, vitepress.dev and vitest.dev.

ENGINE
- Map, Set, WeakMap and WeakSet read their whole list for every get, has, set and delete, and counted it for size. A Map of
  10,000 numbers, each set and read once: more than five minutes before, 1.7 seconds now. Each list has a table from key to
  place (JSEntryList); the order of the entries and what is deleted during a walk are as before. Vue keeps every reactive
  object in one WeakMap, React its fibres in Maps.
- A proxy said that it was a Function: Object.prototype.toString gave [object Function] for every proxy, and JSON.stringify
  left a proxy out. Now a proxy is an Array or a Function if what it stands for is one, else an Object, and JSON writes it
  through its traps. VitePress chooses its site data by that test: vuejs.org lost its site data and its scripts emptied the
  page.

BROWSER
- link.relList and a.relList (contains, add, remove, toggle, supports; supports answers false: nothing is fetched ahead).
  VitePress asks relList.supports('prefetch') when it starts and stopped there.
- vuejs.org, vitepress.dev and vitest.dev keep their text and their scripts go on; all three still meet the ten seconds
  of a step while Vue takes the page over (hydration).

FOR WHOEVER BUILDS AN INTERPRETER (measured here on ooRexx master of 29 Dec 2026, 5.4.0, built twice)
- interpreter/memory/MemorySegment.cpp, NormalSegmentSet::NormalMemoryExpansionThreshold: .30 as it is, .60 in the trial.
  The eight kept pages with .30 and .60: gov.uk 6.2 and 4.0 s, gov.uk/browse/tax 3.1 and 2.2, python.org 2.6 and 1.3, the
  Wikipedia article 6.8 and 5.8, react.dev 15.1 and 13.4. Memory of the process at the end: 903 MB and 1427 MB.
  It is one constant; no node has such a build, and it is not in this package.

## dev24, 29 December 2026

Written and coded by Claude (Fable 5.2). The engine is v0.9-dev15, the browser v0.1-dev18, the plugin v0.1-dev21 (only the list of files for an MI names the new
parts); the other parts are as in dev23.
What a page shows is the same, byte for byte, on the eight kept pages. This version is about speed.

WHERE THE TIME GOES (measured, 29 Dec 2026)
- Of the time of a page about 40% is the interpreter's garbage collection and 16% the making of objects (sampled with gdb on
  gov.uk). ooRexx collects when no free block fits and enlarges the heap only when less than 30% is free after it, so the cost
  goes with how much is made. A directory or a table takes about 1 KB, an object with instance variables 2.3 KB, each call of
  a Rexx method makes about half a KB. The JavaScript that a page runs is small against that: gov.uk makes 2 million method
  calls in all and evaluates 75,000 expressions.
- REXXMAS_HEAP_ROOM_MB (192) is the lever for memory against time: with 768 gov.uk as a second page takes 3.8 s and not 7.2,
  and the process 2.6 GB and not 1 GB.

ENGINE
- A function's own properties (length, name, prototype, and arguments and caller of a strict one) are made when somebody
  looks at them. Making a function took 227 microseconds and takes 10; an engine takes 25 MB and not 37.
- In the body of a function no record is made of the value of each statement: nobody can ask for it.
- What a call needs to know of its function is asked for once (plan), and plain parameters are bound in one step.
- 20,000 closures 9.1 s before, 2.0 s now; map and filter with callbacks over 20,000 items 17.0 s, 4.4 s; 20,000 object
  literals 8.9 s, 5.0 s. Calls of a plain function are as before (110 microseconds in that test).
- gov.uk 10.6 s before, 8.4 s now; gov.uk/browse/tax 5.1, 3.8; python.org 3.8, 2.7; react.dev 17.7, 15.5 (cut off as before);
  the Wikipedia article 8.5, 8.8 (the same within what the machine varies).

BROWSER
- browser~laps: milliseconds for each stage of the pages of this browser (page read, engine made, fetched, styles read,
  scripts, events and timers, styles applied, laid out; scripts read is the part of the others that reads script text).
  On gov.uk reading the scripts is 2.3 s of 8.4 and the first engine of a process 0.9 s.

## dev23, 28 December 2026

Written and coded by Claude (Fable 5.2). The engine is v0.9-dev14, the browser v0.1-dev17, the transport v0.1-dev7 (only its
test site), the plugin v0.1-dev20.

ELEMENTS OF A PAGE'S OWN
- customElements.define, get, getName, whenDefined, upgrade. An element in the page becomes one of its class when the class is
  there; constructor, connectedCallback and attributeChangedCallback are called, also for elements that scripts add later and
  for those inside shadow trees. new MyElement() and document.createElement('my-element') give one. disconnectedCallback and
  adoptedCallback are not called, and a class that extends a built-in element (is="...") is not known.
- element.attachShadow: a script makes a shadow tree, and it is drawn with its slots and its own style elements. shadowRoot,
  host, getRootNode, isConnected, slot.assignedNodes and assignedElements, attachInternals (it does nothing).
- What a class defines belongs to the class: an element x-menu with a label or value of its own is not taken for a field.
- python.org shows its banner, lit.dev its cookie notice, shoelace.style its menu.

SAFEGUARDS IN SHADOW TREES
- Links, fields and buttons inside a shadow tree are in the list of elements; a click bubbles out of the tree to the page; a
  password field there is refused like any other, and a form there waits for approval. 2 checks in tests/test_session.rex.

SCRIPTS
- A page whose scripts were stopped went on fetching the modules they had asked for: shoelace.style took 40 seconds, 16 now.
- A fault inside the engine was shown as "The NIL object"; the fault itself is shown.
- nextElementSibling and previousElementSibling of a text or a comment. Lit's hydration needs them.
- The notice that a script was cut off came once for each script; "the page's scripts were stopped" says it once.

## dev22, 28 December 2026

The engine is v0.9-dev13, the browser v0.1-dev16, the transport v0.1-dev6, the addresses v0.1-dev2, the plugin v0.1-dev19. Found
by using live sites (search, forms, links), not only opening them.

CLASSES (engine)
- 36 of 51 cases about classes were wrong. An object of a class that extends another had none of the fields of the class above;
  fields were set before super() instead of after it; new.target, static { }, private getters and setters, private static methods
  and the # names of a class around another were not there; a class made from Error, Promise, RegExp or Array was not a whole one;
  Reflect.construct ignored its third argument. All that is done as the standard says. A class called without new is an error,
  and so is this before super().
- foo() { return foo() } called itself, not the foo outside. A function gets the name of the variable or property it is given to.
- new Error(text, { cause }) keeps the cause. The engine's own hidden properties are not listed by getOwnPropertyNames.
- 85 checks in tests/test_classes.rex. Calls and new are 10 to 25% faster than before.

SCRIPTS OF A PAGE
- Only the first <script type="module"> with its code in the page was run; the others had the same address and were taken for it.
- Classes made from Event, CustomEvent and EventTarget work with the page's events. New: document.createRange (what scripts ask of
  it when they start; it does not cut a page), new CSSStyleSheet (kept, draws nothing).

WHAT A PAGE SHOWS
- Fields, buttons, lists of choices and pictures were lost when the style sheet made them blocks, parts of a flex row or of a
  grid. Bootstrap does that to every field. They are drawn in all seven ways of display.
- <a><h3>Title</h3><p>Text</p></a>: title and text have lines of their own. A button that shows only an icon has its name
  (aria-label, title, hidden text). Hidden words in a button are not shown.
- <template shadowrootmode="open">: the parts of a page that come as shadow trees are drawn, with their slots and their own
  styles; lit.dev showed no line before, 162 now. (attachShadow and customElements by script: dev23.)

THE ANSWER
- A result as "26 December 12 people" ended the step with INTERNAL (Wikipedia's Main Page). A fault while a search is recorded is
  only logged now and never costs the page.
- A number that a page's script writes as 1.50 is printed as 1.5, as in other browsers.

## dev21, 27 December 2026

The engine is v0.9-dev12, the browser v0.1-dev15, the plugin v0.1-dev18. Found by opening 25 live sites.

SECURITY
- JSON.parse gave a text that is no JSON to the JavaScript evaluator, and Response.json() did so with every text. Code in it was
  run in the page. Now one strict reader (src/JSJson.cls) refuses all that is no JSON, and nothing is run. 67 checks in
  tests/test_json.rex. A reviver is called; it was not. Reading took time with the square of the size; it does not now.

WHAT A PAGE SHOWS
- A tag's name ended only at a blank. A tag written over several lines (<a, new line, href=...>) had a wrong name, and the link,
  picture or title was lost. www.github.com: 92 lines before, 214 now; developer.mozilla.org: 70 and 144.
- &pound; &euro; &eacute; and 2,100 more names of characters are decoded, by the table of the HTML standard. Ten were before.
- <div/> is an open div as in other browsers; only in a drawing or a formula does a tag close itself. A < that begins no tag is
  text. What stands after </html> is shown. The first of two equal attributes counts.

SCRIPTS
- document.querySelectorAll(...).forEach, and every other array method of a list that a page's script gets, was "not a function".
  Lists are NodeList and HTMLCollection now. classList has forEach.
- Scripts with defer, and modules, run after the others. document.currentScript is the running script. New: createAttribute,
  setAttributeNode, DocumentType, document.fonts (nothing is loaded). style.setProperty is a function also when it is only read.
- One step takes at most ten seconds of the page's own time; later timers wait for the next step. A script that polls had
  thousands of turns at once.

THE ANSWER
- page.status is there when the site answered with an error, as 404. Many style sheets that fail alike give one notice, and the
  same notice comes once.

More scripts really run now, so some pages take longer: GOV.UK's home page, all scripts on, 7 seconds before and 10 to 12 now.
The profile relentless (no script at all) and the script profiles are for that.

## dev20, 27 December 2026

The browser is v0.1-dev14, the panel v0.1-dev3, the plugin v0.1-dev17. The other parts have no change in their source.

- A program ends also when a script of the last page still waits for something (await, a generator). Such a script has a
  thread, and the process stayed: browser.sh on react.dev hung after its output, and so could a worker whose host had
  stopped. In dev18 too, and I expect in all before. New: close on the browser and on the session; every program here calls it.
- New: tests/test_end.sh of the browser. Found by a live test of dev19.

## dev19, 27 December 2026

The engine is v0.9-dev11, the browser v0.1-dev13. The other parts have no change in their source.

- A message (MessageChannel, BroadcastChannel) is a task of its own. It was a microtask, so a page that posts to itself without
  end, as React's scheduler does, never gave control back.
- Of a page's script only the microtasks run before the next script. Timers and messages come after load, as in other
  browsers. The engine alone behaves as before; a host asks for it with setTasksWait(1).
- No new task begins after four fifths of the script time. The rest goes on with the next step on the page, and a notice says
  so. Before, the limit cut a page's program off in the middle, and after that it was often of no use.
- When its scripts take away a page of 50 words or more, the page is shown as it was sent, with a notice.
- performance.now() of a page: timers move it in full, work moves it by a fiftieth. A script that works for 5 ms and then
  hands over does more than one small step at a time.
- window.postMessage sends to the page itself; it did nothing.
- A page with more than 500,000 bytes of script gets more free heap: about 150 MB more. REXXMAS_HEAP_ROOM_MB=0 still means none.
- react.dev, all scripts on, opened alone: 18.7 seconds and stopped by the limit before, 14.9 now and left in good order. After
  other pages in the same process it can still meet the limit. Its scripts would need about a minute to finish.
- Eight kept pages look the same as with dev18. New: tests/test_waiting.rex, 14 checks.

## dev18, 26 December 2026

The plugin is v0.1-dev16. The other parts have no change in their source.

- New tool browser.searches: which searches held a figure that no page had shown before ("search smuggling", after Dan Shapiro).
  Wanted by Tom Dyer; proposal by the Cornerman chat, REQ-00015677. src/SearchRecord.cls, 19 checks in tests/test_searches.rex.
  Tried on www.gov.uk: 12,570 pounds and 43% were flagged, 20% and 50,270 pounds, which a page had shown, were not.
- The plugin host is stopped and started between two presses of yes, and the core has forgotten the outcome: the first
  outcome comes back and nothing is sent (check OB17; no change in the source).
- The plugin with the real core v0.1-dev42: 18 of 18.

## dev17, 25 December 2026

The browser is v0.1-dev12, the plugin v0.1-dev15. The other parts have no change in their source.

- A person says yes or no on Cornerman's own approvals page (Cornerman v0.1-dev40; its design is that chat's, REQ-00015437).
  The plugin for an own MI has the two methods for it: what waits, with address and fields whole, and the answer. No tool
  has them. A second press sends nothing twice. When the page has changed the answer is GONE and nothing is sent.
- What waited for a yes is dropped when the account opens another page. Before, it stayed listed until its time was over;
  a yes to it sent nothing then either.
- With scripts on, a page is styled with only what a screen of text depends on. A script that asks for an element's style
  gets all properties, for that element and those above it. Eight kept pages look the same as with dev16.
- Seconds, dev16 and dev17 in turn, three rounds, all scripts on: a long Wikipedia article 9.2 and 8.3; GOV.UK 8.5 and
  8.6, so nothing gained there.
- getComputedStyle(x).getPropertyValue(name) could never be called: it was "not a function". It can now, CSS variables from
  the elements above included. Found by the new tests/test_styles.rex (9 checks).
- The plugin with the real core v0.1-dev40: 16 of 16.

## dev16, 25 December 2026

The engine is v0.9-dev10. The other parts have no change in their source.

- A page with scripts was never let go: the class JSPlatform kept each engine's fetcher, the fetcher knows its page, and
  the page everything on it. www.gov.uk six times in one process, all scripts on: the sixth load took 12.1 seconds at
  1015 MB, now 6.5 at 404. Eight pages one after another: 1343 MB before, 680 now. Prepared pages did not have this.
- Two numbers are compared, added and so on directly; the general way is kept for NaN, infinity, zero's sign and all
  other types. Whole numbers from 0 to 999 are made once.
- A for loop with var made a scope for each turn (it read declKind of the wrong node). Now a turn or a block has a scope of
  its own only when a name or a function in it needs one. What a function declares is looked for once, not at each call.
- A table takes about 1 KB, empty or not. Objects share one empty table until they need theirs, and eight descriptors serve
  all plain properties. A name or a constant has one node in a program.
- The lexer's tokens are arrays, and words and , ; : take a short way. The tokens of 27 kept scripts are the same as before.
- Seconds, dev15 and dev16, two rounds in turn, all scripts on: GOV.UK 8.7 and 6.5, a long Wikipedia article 16.6 and 11.0,
  python.org 4.4 and 3.7. An engine's start 1.2 and 0.8, a turn of an empty loop 95 and 42 microseconds.
- react.dev still uses up its 10 seconds.
- Corrected: on 24 December this file's author said that running the scripts takes most of the time. More than half was
  making objects and clearing them away, and on GOV.UK the lexer was the largest single part.
- 43 new checks in tests/test_scopes.rex; dev15 gives the same answers to them. The plugin in Cornerman v0.1-dev39: 12 of 12.

## dev15, 24 December 2026

The engine is v0.9-dev9, the transport v0.1-dev5, the browser v0.1-dev11, the plugin v0.1-dev14. Ideas: Tom Dyer (keep style
sheets and common scripts, keep blocks in the page) and Gemini (keep parsed scripts, look-ups).

- Style sheets and scripts of a page are fetched once and kept as long as their server allows (KeptFiles in the transport).
  After that the server is asked with the ETag. Each account has its own; close forgets them.
- The rules of a page's style sheets are kept for the next page with the same texts, blocks in the page included.
- Prepared pages, live, dev14 and dev15, seconds: the third GOV.UK page 0.83 and 0.27, the second python.org page 0.73 and
  0.42. One file is asked for on that GOV.UK page, before 3; with all scripts on 1, before 8.
- Large scripts: the body of a function is read when it is called first. About 30% of a parsed script was ever used on
  eight pages. Reading 16 scripts: 24.2 seconds before, 7.2 now. Pages with all scripts on: little faster (GOV.UK 11.1 and
  9.8), as the bodies that are called are read then; memory after eight pages 1715 and 1360 MB.
  A mistake in the grammar of such a body is told at its call, not before the script runs.
- Scripts of 200 characters or more are kept parsed, before 5,000: small blocks come back on each page of a site.
- An element is found by its id without a list of all elements; querySelector stops at the first.
- The eight kept pages have the same text and links as with dev14.
- Tried and left: a parsed script written out and read back takes half the time of parsing and ten times the room.

## dev14, 24 December 2026

The transport is v0.1-dev4, the plugin v0.1-dev13.

- The browser as a Cornerman plugin in an MI of its own (Tom Dyer's decision; core and plugin host: Cornerman chat,
  v0.1-dev38): plugin_own_mi/. A tool answers with the page, without a ticket. 12 checks in the real core. The plugin for
  the core's MI stays for older cores.
- Names are looked up one at a time in a process. The system's old call keeps its answer in one place for all threads;
  the Cornerman chat saw a program end that way. It was not seen here in 870,000 look-ups.
- ChatGPT's native guest dev38, compiled with -O2, tried in a private copy: a Wikipedia article 12.0 seconds, 22.5 with
  dev37; react.dev 2.2 and 5.9 (tests/native/README.md).

## dev13, 24 December 2026

The browser is v0.1-dev10, the plugin v0.1-dev12, the engine dev12's.

- A prepared page gets free memory before it is read, once for each process (192 MB, REXXMAS_HEAP_ROOM_MB). The Wikipedia
  article now takes 3.8 seconds, with the same text; dev11 took 22.7. A process then takes 270 MB, not 170.
- Why ChatGPT's native guest is slow: its interpreter is compiled without optimisation (tests/native/README.md).

## dev12, 24 December 2026

The engine is v0.9-dev8, the browser v0.1-dev9, the plugin v0.1-dev11.

- Prepared pages (Tom Dyer's idea): for a page whose scripts are all out of action no JavaScript engine is made, and only
  what is read is kept. Eight kept pages under the profile relentless gave the same text and links as dev11, in seconds
  for loading and drawing together: a Wikipedia article 22.7 before, 7.2 now; gov.uk 2.9 and 1.6; react.dev 8.6 and
  1.4; python.org 6.4 and 0.5. The first page's process: 555 MB before, 170 now.
- All pages: selectors such as ".x a" are tried only where an x stands above; brothers are counted once. Drawing a flex
  row no longer counts as a change of the page, which styled it anew at every drawing: the article 18 seconds, now 1.7.
- An engine that is done with is let go. Before, 45 MB and all of its page stayed for each page of a process. Eight pages
  with all scripts on ended at 1.9 GB; in one browser they now end at about 1 GB, and stay there.
- Correction: I had put the slow second drawing down to garbage collection. It was the styling above.
- tests/native/speed.rex: ChatGPT's guest is 20 to 27 times slower in QEMU without KVM. A browser there needs KVM.
- Three accounts at the same moment, in both kinds of µMI.

## dev11, 24 December 2026

The plugin is v0.1-dev10; its behaviour is dev9's.

- tests/native: the browser in ChatGPT's native ooRexx guest (rexxos_micro_mi dev37), in a private copy with a
  larger heap, a running clock and one routine more: 36 of 36 checks, and four real pages. With the plan for a large µMI.
- Correction to dev10: a µMI needs up to 1 GiB, not 640 MB. The 1 MiB for a source is no obstacle, because a class
  slot takes the browser. A guest that stays is none either.

## dev10, 24 December 2026

The engine is v0.9-dev7, the browser v0.1-dev8, the plugin v0.1-dev9.

- Network in an MI, page and JavaScript in a µMI (architecture: Tom Dyer, 24 December).
  `host.rex ... umi`. The µMI has no network, file or key; it asks the MI for each request.
  Tested in the MI and µMI emulator of rexxos_grid_emulator dev65, which is unchanged, not on
  a node.
- The approval of data that is sent is held, shown and let through by the MI. It believes
  nothing that the µMI says about it.
- A log-in lives on when a µMI is thrown away: the cookies are the MI's.
- The host needs no /proc. A real MI has none, so dev9 would have started no worker there.
  This was my error: I had tested without a shell, not without /proc.
- tools/mi/MANIFEST.txt no longer asks for 2.5 GB. An MI has at most 1 GB.

Open: ChatGPT's native µMI guest (rexxos_micro_mi dev37) cannot run this yet. Its limits are a
source of 1 MiB, 64 MiB of memory and no questions to the MI. The bundle is 1.1 MiB and the
browser uses 300 to 600 MB. The engine alone ends there with "System resources exhausted".

## dev9, 24 December 2026

The plugin is v0.1-dev8; the rest is dev8's.

- The browser host starts and ends its workers without a shell, because Cornerman runs in an
  MI that has none. bin/worker.sh is gone. dev4 to dev8 could not have run there.
- `users=N`: every account's worker is a user of its own on the machine. Before, all of them ran
  as the user of the host.
- The memory limit counts memory in use, 1.5 GB for a worker, and is looked at by the host. The
  limit on the size of a file that a worker writes is gone: it needed the shell.
- When the host ends, its workers end.
- tools/mi/MANIFEST.txt: an MI image for the browser host.

## dev8, 24 December 2026

The plugin is v0.1-dev7: tests, readme and the example rules. Its behaviour is dev7's.

- tests/run_core.sh WORKDIR try: a signed install on a throwaway node, and real sites.
- Correction: run_core.sh tested in core dev34 unless told otherwise, so what was said here
  and in messages about dev35 had not been run. It takes the newest core now. The plugin of
  dev7 was run in dev35 and dev36 on 24 December: 13 of 13 in both.

## dev7, 24 December 2026

The transport is v0.1-dev3, the browser v0.1-dev7, the plugin v0.1-dev6; the engine is dev6's.

- Our own user-agent is what every site gets (Tom Dyer's ruling). For a site that turns
  away names it does not know, the rules line `compatible-name HOST` sends our name in the
  form of the common browsers. See the plugin's README.
- Correction: the Guardian and the BBC did not refuse this browser on 24 December. The
  network filter of the workspace where it was tested did.

## dev6, 24 December 2026

The engine is v0.9-dev6, the browser v0.1-dev6, the plugin v0.1-dev5.

- Profiles put a page's JavaScript out of action (Tom Dyer's idea). The plugin's README
  says how; the rules are at the top of ScriptProfile.cls. Loading a page the second time,
  two slow processors, seconds in full and under `relentless`:

      www.gov.uk             5.7   2.4   the cookie and survey questions go
      en.wikipedia.org/Rexx 14.6   7.2   one word less of 2,693
      react.dev             14.2   5.4   the same words and links
      www.rexxla.org         3.9   1.7   six words less of 195
      todomvc (React)        6.1   8.6   empty without scripts: read again with them

- A list of known trackers alone gained nothing measurable on GOV.UK, Wikipedia or
  rexxla.org: there the time goes into the sites' own scripts.
- bin/profile.rex proposes a profile for one page by trying.
- REXXMAS_HEAP_ROOM_MB reaches the host's workers. In dev5 it did not.
- `typeof` a proxy of a function is "function".

## dev5, 24 December 2026

The engine is v0.9-dev5 and the browser v0.1-dev5. The plugin, the panel, the
transport and the URL package are the published ones, unchanged. This version is about
the scripts of real pages: libraries that the web is made of are loaded in a page and
then used. In dev4, 2 of 27 worked. Now 26 do: jQuery 1.12, 2.2 and 3.7, underscore, lodash, mustache,
handlebars, moment, dayjs, axios, react and react-dom, preact, vue, alpine, angular,
bootstrap, htmx, knockout, backbone, d3, cash, dompurify, marked, zone, rxjs. The
27th, the whole of core-js in one file, needs more than the 10 seconds a script gets.
The libraries are not in this package; the tests hold small cases of our own.

Wrong answers put right:

- A function declaration made its function a second time when the program reached it.
  What was set on the first one (`exports.F = F; F.prototype = {...}`) was lost.
- `a["#x"]` was taken for the private field `a.#x`.
- Taking a node out of a page left a gap: `childNodes.length` and `nextSibling` of its
  neighbours were wrong. DOMPurify walks over a page while it takes nodes out, and
  stopped at the first gap: what came after was not cleaned. Its result is right now.
- `f.call(other)` for a function of a node acted on the node that f came from.
- `self` was another object than `window`, and names set on it were not names of the program.
- `o.__proto__ = p` did nothing.
- `removeEventListener` could end in an internal error.

New in the engine: `eval` (global scope), `new Function`, `with`, tagged templates and
`String.raw`, `#x in o`, `for (x = "a" in b ? 1 : 2; ...)`, a regular expression after
`if (...)` or a block, `\p{P}` and the other general categories, and the standard
functions that were missing (reduceRight, toPrecision, encodeURI, Math.imul, WeakRef...).

New in the browser: the classes of nodes and events with their prototypes, comments and
fragments, cloneNode, replaceChild, append, before, after and their kin, dataset,
template, form values, XMLHttpRequest on fetch, tree walkers, a small XPath.

Speed: three quarters of the time went to clearing away short-lived objects. The engine
makes fewer of them, and the browser asks once for room (README there). toLowerCase and
nine more functions of text run in ooRexx for ASCII text: 11 milliseconds before, 0.1 now.
lodash loads in 2.4 seconds
(dev4: 5.9), rxjs in 0.8 (2.3), GOV.UK's front page 9 (13).

## dev4, 24 December 2026

The engine is v0.9-dev4, browser and plugin v0.1-dev4. The rest is as in dev2.
dev3 was not published; its changes are in here.

- Speed, on two slow processors: GOV.UK's front page 13 seconds the first time
  (dev3: 33) and 7 with its scripts already read (dev3: 14). Starting an engine
  takes 3 seconds the first time (dev3: 8).
  - Scripts are read about four times faster. The old and the new reader gave the
    same tree for 1,428 scripts; the engine's own suites pass.
  - Style rules that can never fit (:hover, :before), or that ask for a class, an id
    or a tag that is not on the page, are not tried.
- The engine reads `a?.[b]`, a bracket inside a text among an arrow function's
  parameters, `1?.5:2`, names with letters beyond ASCII, and a byte order mark.
- CSS: `a:link` fits, and `var(--name, fallback)` is resolved.
- The plugin is tested in Cornerman dev34.

## dev3, 24 December 2026

The engine is v0.9-dev3, browser and plugin v0.1-dev3. The rest is as in dev2.

- An assignment evaluated its target after the right side, and twice for `+=`,
  `++` and the like. `a[i++] += 1` moved i by two: a wrong answer without an
  error. The wrapper that many libraries come in, `(t = globalThis).X = t.X || {}`,
  failed. This is what stopped GOV.UK's main script.
- `[].push.call({length: 4294967296}, 1)`, a check that the core-js library makes,
  started to copy four billion elements and the time budget did not see it: the
  browser hung. push and pop on such an object work at its end now.
- An array holds at most 10 million elements, and copying loops inside the engine
  count for the time budget: Array.from, concat, slice and spread.
- Reading a script is not running it: that time is given back to the time budget,
  up to three times the budget. When the budget is used up, no more scripts are read.
- `performance` has getEntries, getEntriesByType, getEntriesByName (always empty),
  mark, measure, clearMarks and clearMeasures (do nothing).
- GOV.UK's front page loads without a script error.
- The plugin is tested in Cornerman dev33.

## dev2, 23 December 2026, afternoon

- Tom Dyer: an interface for a model has fetch and show. `browser.fetch` and
  `browser.show` take the place of open and find: numbered lines, words with
  the lines around them, a limit in tokens, and more looks in a page by its fetch
  id with no new request.
- Tom Dyer: the panel's fields and drop-downs are in the page, not in a field at
  the bottom. The browser says on which line, column and width each stands (`screen`).
- Google went to Gmail: before a line was chosen the first button was the page's
  first link, and Enter or a double click followed the first link of a line. Now
  nothing is offered before a line is chosen, and a line with several asks which.
- The styles inside `noscript` were applied although scripts run. A page that hid
  its text there (Google's does) was blank.
- Tables keep their links and wrap; a stray quote in a tag no longer swallows what
  follows; text such as "01" from the page is not turned into a number.
- A script may give a function of the page more arguments than it takes, as
  JavaScript allows (`addEventListener` with three stopped scripts).
- `navigator.sendBeacon` exists, answers false and sends nothing.
- Tom Dyer: the transport uses several threads. `fetchAll` takes a list, runs up to
  six requests at the same time (`parallel N`, at most 16) and answers in order. The
  browser fetches the style sheets and scripts that a page names together, then
  uses them in the page's order. `import` and a script's own fetch() still go one
  at a time.
- What the threads share (budgets, addresses, cookies, approvals, log) is behind
  guarded methods. No guarded method waits for the network.
- Measured on ooRexx 5.3.0 r14252, 2 processors: activities overlap fully while
  they wait, but Rexx code takes turns, whatever is unguarded: two activities were
  slower than one after the other (0.6 to 0.8 times). Two processes used both
  processors. So threads are for waiting; CSS or JavaScript would need processes.
- A page's modules are parsed once for a process, as its other scripts were, and
  that store now has a limit (8 million characters).
- BrowserFiles~write could not replace a file that was there, and manifest.rex
  said "written" all the same. Both fixed.
- The panel offered "Transparency" twice more on the line "Transparency documents":
  words inside a longer link were taken for links of their own.
- The panel's address line stays filled while a page loads.

## Security faults found and fixed

| Fault in v3.0.21 | Now |
|---|---|
| A page's script could call any ooRexx method of a DOM object that was not in a list of 13 names. `document.instanceMethod` led to .Stream and .Routine: files and shell commands | A host class names what may be called (`jsHostMethods`). Without such a list only methods written in ooRexx source are callable, never ooRexx's own |
| The same by a second way: a script could rewrite the hidden method name of a host function | Checked again at the call |
| A script that caught the budget's error in a loop ran for ever | A used-up budget cannot be caught |
| Deep recursion took minutes to unwind | A depth limit, 200 in the browser |
| Pages could ask this computer and its network for anything | Every request and redirect is examined; the examined address is the one connected to |
| A script could read other sites' answers, with cookies | Same-origin rules; no cookies across origins |
| Cookies: only the last of several was kept, attributes were ignored, all browsers in a process shared them | A cookie store for each transport, with path, Secure, HttpOnly, expiry and host |
| gzip went through a shell and files with guessable names in /tmp | Read in ooRexx, with a size limit |
| `import()` in a page fell back to local files | Off in the browser |

## Other faults fixed

- The security manager broke on methods named by a symbol: `fetch` with options,
  `new Request` and generators in `for...of` failed in every page.
- Module scripts that touched the page could stop the browser for ever: a
  guarded method was called from the module's thread.
- Every `import` in a page failed (ModuleResolver had no lastStatus).
- Style scores have more than nine digits: source order was lost.
- Style sheets were fetched and read again at every redraw.
- GOV.UK: `document.cookie`, "The NIL object" for undefined, console text over
  the address line, the hidden skip link, the empty request list.
- `window.foo = 1` now makes `foo` readable, and `var foo` makes `window.foo`.

GOV.UK's home page: over 200 seconds in an early build of mine without the CSS
work; now 22 seconds, of which about 7 are the engine's first start in a process.

Muse's time budget is merged. Its patch notes are in TIME-BUDGET.md; "not merged"
there is history.

## Still open

- Google's results: Google answers this browser with its check for automated clients
  instead of results. The browser shows that message; it does not try to pass.

1. It is not installed anywhere. Cornerman needs a line in plugins.book, signed by
   Tom Dyer (bin/manifest.rex prints it), and the host must run beside it.
2. Approval is a command for the operator (bin/approve.rex). Cornerman has no
   Console yet, so a customer cannot approve in Cornerman itself.
3. One rules file serves every customer of a host.
4. A worker has a memory limit, an empty environment and a time limit. It is not
   walled off from files: run the host as a user of its own. In an MI the host
   would need the no-shell way of starting a worker (OWN_MI, not in the core yet).
5. A GET is taken as harmless. A site that changes something on a GET breaks HTTP's
   own rule, and is not caught.
6. Nobody can sign in with a password through it: the fields are refused.
7. IPv4 only. No WebSocket, no canvas, no uploads or downloads.
8. Some work inside the engine is still not seen by the script budget (sorting,
   joining, regular expressions up to their own limit). In Cornerman the worker's
   time limit ends it, 90 seconds by default. The panel has no worker.
9. A page with much JavaScript is slow the first time: GOV.UK took 13 seconds on
   two slow processors, then 7 with its scripts already read. Some sites need more
   than the 10 seconds that their scripts get; the page is shown without the rest.
