/* test_controls.rex - what a field, a tick and a choice hold now is apart from how the
   page began them; reset; new FormData(form). The expected lines are jsdom's (29, Node 22),
   but for one: a disabled option is not sent (HTML standard), jsdom sends it.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
b0 = .RexxmasBrowser~new(100, .nil)
b0~loadHTML("<body><script>" || .resources["JS"]~toString("L", "0a"x) || "</script></body>", 1, "http://a.test/")
got = b0~documentNode~bodyNode~getAttributeValue("data-out")~makeArray("0a"x)
want = .resources["WANT"]
bad = 0
do n over b0~notices
  say "FAIL a notice:" n
  bad = bad + 1
end
do i = 1 to max(got~items, want~items)
  g = ""; w = ""
  if i <= got~items then g = got[i]
  if i <= want~items then w = want[i]
  if g == w then iterate
  bad = bad + 1
  say "FAIL <"g"> wanted <"w">"
end
b0~close
if bad > 0 then do
  say "FAIL test_controls" bad
  exit 1
end
say "PASS test_controls ("want~items "checks)"
::requires "Browser.cls"
::resource JS
(function(){var r=[];function t(n,f){var v;try{v=f()}catch(e){v='!'+e.name}r.push(n+' => '+v)}
function el(h){var d=document.createElement('form');d.innerHTML=h;document.body.appendChild(d);return d}
t('value set, attribute',function(){var i=el('<input value=a>').firstChild;i.value='b';return i.value+i.getAttribute('value')+i.defaultValue});
t('attribute set after value',function(){var i=el('<input value=a>').firstChild;i.value='b';i.setAttribute('value','c');return i.value+i.defaultValue});
t('attribute set before value',function(){var i=el('<input value=a>').firstChild;i.setAttribute('value','c');return i.value+i.defaultValue});
t('defaultValue set',function(){var i=el('<input value=a>').firstChild;i.defaultValue='z';return i.value+i.getAttribute('value')});
t('reset after script',function(){var f=el('<input value=a>'),i=f.firstChild;i.value='b';f.reset();return i.value});
t('textarea',function(){var i=el('<textarea>a</textarea>').firstChild;i.value='b';return i.value+i.textContent+i.defaultValue});
t('textarea reset',function(){var f=el('<textarea>a</textarea>'),i=f.firstChild;i.value='b';f.reset();return i.value});
t('checked set, attribute',function(){var i=el('<input type=checkbox checked>').firstChild;i.checked=false;return i.checked+','+i.hasAttribute('checked')+','+i.defaultChecked});
t('checked reset',function(){var f=el('<input type=checkbox checked>'),i=f.firstChild;i.checked=false;f.reset();return i.checked});
t('selector value',function(){var f=el('<input value=a>');f.firstChild.value='b';return !!f.querySelector('[value=a]')});
t('selector :checked',function(){var f=el('<input type=checkbox>');f.firstChild.checked=true;return !!f.querySelector(':checked')+','+!!f.querySelector('[checked]')});
t('innerHTML',function(){var f=el('<input value=a>');f.firstChild.value='b';return f.innerHTML});
t('clone',function(){var i=el('<input value=a>').firstChild;i.value='b';var c=i.cloneNode();return c.value+c.getAttribute('value')});
t('hidden',function(){var i=el('<input type=hidden value=a>').firstChild;i.value='b';return i.value+i.getAttribute('value')});
t('button',function(){var i=el('<button value=a>x</button>').firstChild;i.value='b';return i.value+i.getAttribute('value')});
t('select',function(){var s=el('<select><option>a<option selected>b</select>').firstChild;s.value='a';return s.value+s.selectedIndex+s.options[1].hasAttribute('selected')+s.options[1].selected});
t('select reset',function(){var f=el('<select><option>a<option selected>b</select>'),s=f.firstChild;s.value='a';f.reset();return s.value});
t('step from default',function(){var i=el('<input type=number value=0.5>').firstChild;i.value='1.5';var a=i.checkValidity();i.value='2';return a+','+i.checkValidity()});
t('step none',function(){var i=el('<input type=number>').firstChild;i.value='1.5';return i.checkValidity()});
t('radio',function(){var f=el('<input type=radio name=q checked><input type=radio name=q>');f.children[1].checked=true;return f.children[0].checked+','+f.children[0].hasAttribute('checked')+','+f.children[1].hasAttribute('checked')});
t('FormData',function(){var f=el('<input name=n value=a>');f.firstChild.value='b';return new FormData(f).get('n')});
t('FormData of a form',function(){var f=el('<input name=a value=1><input name=b type=checkbox checked><input name=c type=checkbox><input name=d type=radio value=x><input name=d type=radio value=y checked><textarea name=e>t</textarea><select name=f multiple><option selected>p<option>q<option selected>r</select><select name=g><option disabled selected value=0>none<option>z</select><input name=h disabled value=9><button name=i value=8>s</button><input type=submit name=j value=7><input value=noname><input type=hidden name=k value="ü &">');return Array.from(new FormData(f).entries()).map(function(e){return e.join('=')}).join('|')});
t('FormData with its button',function(){var f=el('<input name=a value=1><button name=i value=8>s</button>');return Array.from(new FormData(f,f.lastChild).entries()).join('|')});
t('FormData of nothing',function(){return Array.from(new FormData().entries()).length});
t('FormData of no form',function(){return new FormData(document.body)});
t('FormData kind',function(){var d=new FormData(el('<input name=a value=1>'));d.append('b','2');return (d instanceof FormData)+','+d.get('b')+','+(d.constructor===FormData)});
t('radio group by form',function(){var f=el('<input type=radio name=q checked>'),g=el('<input type=radio name=q>');g.firstChild.checked=true;return f.firstChild.checked+','+g.firstChild.checked});
t('radio reset',function(){var f=el('<input type=radio name=q checked><input type=radio name=q>');f.children[1].checked=true;f.reset();return f.children[0].checked+','+f.children[1].checked});
t('option selected',function(){var s=el('<select><option selected>a<option>b</select>').firstChild;s.options[1].selected=true;return s.value+s.options[0].selected+s.options[0].defaultSelected});
t('multiple',function(){var s=el('<select multiple><option selected>a<option>b</select>').firstChild;s.options[1].selected=true;return s.value+s.options[0].selected+s.options[1].selected+s.selectedIndex});
t('multiple none',function(){var s=el('<select multiple><option>a</select>').firstChild;return '['+s.value+']'+s.selectedIndex});
t('selectedIndex -1',function(){var s=el('<select><option>a<option>b</select>').firstChild;s.selectedIndex=-1;return '['+s.value+']'+s.selectedIndex});
t('no such value',function(){var s=el('<select><option>a<option>b</select>').firstChild;s.value='zz';return '['+s.value+']'+s.selectedIndex});
t('last selected wins',function(){var s=el('<select><option selected>a<option selected>b</select>').firstChild;return s.value+s.selectedIndex});
t('defaultChecked',function(){var i=el('<input type=checkbox>').firstChild;i.defaultChecked=true;var a=i.checked;i.checked=false;i.defaultChecked=true;return a+','+i.checked});
t('clone ticked',function(){var i=el('<input type=checkbox>').firstChild;i.checked=true;var c=i.cloneNode();return c.checked+','+c.hasAttribute('checked')});
t('textarea text after value',function(){var i=el('<textarea>a</textarea>').firstChild;i.value='b';i.textContent='c';return i.value+i.defaultValue});
t('textarea text before value',function(){var i=el('<textarea>a</textarea>').firstChild;i.textContent='c';return i.value});
t('required by value',function(){var i=el('<input required value=a>').firstChild;i.value='';var a=i.checkValidity();i.value='x';return a+','+i.checkValidity()});
t('required by tick',function(){var i=el('<input type=checkbox required>').firstChild;var a=i.checkValidity();i.checked=true;return a+','+i.checkValidity()});
t('null value',function(){var i=el('<input value=a>').firstChild;i.value=null;return '['+i.value+']'});
document.body.setAttribute('data-out',r.join('\n'));})()
::END
::resource WANT
value set, attribute => baa
attribute set after value => bc
attribute set before value => cc
defaultValue set => zz
reset after script => a
textarea => baa
textarea reset => a
checked set, attribute => false,true,true
checked reset => true
selector value => true
selector :checked => true,false
innerHTML => <input value="a">
clone => ba
hidden => bb
button => bb
select => a0truefalse
select reset => b
step from default => true,false
step none => false
radio => false,true,false
FormData => b
FormData of a form => a=1|b=on|d=y|e=t|f=p|f=r|k=ü &
FormData with its button => a,1|i,8
FormData of nothing => 0
FormData of no form => !TypeError
FormData kind => true,2,true
radio group by form => true,true
radio reset => true,false
option selected => bfalsetrue
multiple => atruetrue0
multiple none => []-1
selectedIndex -1 => []-1
no such value => []-1
last selected wins => b1
defaultChecked => true,false
clone ticked => true,false
textarea text after value => bc
textarea text before value => c
required by value => false,true
required by tick => false,true
null value => []
::END
