/* What well-known libraries ask of a page: getters on the prototypes, templates, MathML, canvas, attribute nodes.
   The expected answers are in lib_expected.txt, taken from jsdom. Code: Claude (Opus 5.6). */
(function(){var r=[];function t(n,f){var v;try{v=f();if(v&&typeof v==='object')v=JSON.stringify(v)}catch(e){v='!'+(e&&e.name)}r.push(n+' => '+String(v).replace(/\n/g,'|'))}
var H=function(h){var d=document.createElement('div');d.innerHTML=h;return d};
function look(p,k){for(;p;p=Object.getPrototypeOf(p)){var d=Object.getOwnPropertyDescriptor(p,k);if(d)return d}return null}
t('getters',function(){var e=H('<b id=x class=c>t<i></i></b>').firstChild;return 'nodeType nodeName childNodes firstChild nextSibling parentNode textContent'.split(' ').map(function(k){var v=look(Element.prototype,k).get.call(e);return v&&v.nodeName||(v&&v.length)||v})});
t('attributes getter',function(){var e=H('<b id=x class=c></b>').firstChild;return look(Element.prototype,'attributes').get.call(e).length});
t('methods',function(){return 'cloneNode removeChild insertBefore hasChildNodes getAttributeNode removeAttributeNode setAttribute append before'.split(' ').map(function(k){return typeof look(Element.prototype,k).value})});
t('value set past a tracker',function(){var i=document.createElement('input');var d=look(HTMLInputElement.prototype,'value');var got=[];Object.defineProperty(i,'value',{configurable:true,get:function(){return d.get.call(this)},set:function(v){got.push(v);d.set.call(this,v)}});i.value='a';d.set.call(i,'b');return [got,i.value,d.get.call(i)]});
t('checked',function(){var i=document.createElement('input');i.type='checkbox';var d=look(HTMLInputElement.prototype,'checked');d.set.call(i,true);return [i.checked,d.get.call(i)]});
t('innerHTML set',function(){var e=document.createElement('p');look(Element.prototype,'innerHTML').set.call(e,'<b>1</b>');return e.innerHTML});
t('same attribute node',function(){var e=H('<b id=x></b>').firstChild;return [e.getAttributeNode('id')===e.attributes[0],e.attributes===e.attributes,e.attributes.id===e.getAttributeNode('id')]});
t('attributes live',function(){var e=H('<b id=x></b>').firstChild,a=e.attributes;e.setAttribute('k','1');e.removeAttribute('id');return [].map.call(e.attributes,function(a){return a.name+a.value})});
t('removeAttributeNode',function(){var e=H('<b id=x k=1></b>').firstChild;e.removeAttributeNode(e.getAttributeNode('id'));return e.outerHTML});
t('attributes backwards',function(){var e=H('<b a=1 c=2 d=3></b>').firstChild;var l=e.attributes,o=[];for(var i=l.length;i--;){o.push(l[i].name);e.removeAttribute(l[i].name)}return o.join()+e.outerHTML});
t('template',function(){var d=H('<template><p class=q>1</p></template><p class=q>2</p>');return [d.querySelectorAll('.q').length,d.firstChild.childNodes.length,d.firstChild.content.querySelectorAll('.q').length,d.innerHTML]});
t('template in template',function(){var d=H('<template><p>1</p><template><i>2</i></template></template>');return [d.querySelectorAll('*').length,d.firstChild.content.querySelector('template').content.firstChild.nodeName]});
t('template clone',function(){var d=H('<template><p>1</p></template>');return [d.firstChild.cloneNode(true).content.childNodes.length,document.importNode(d.firstChild.content,true).childNodes.length]});
t('math',function(){var d=H('<math><mi>x</mi><mrow><mn>1</mn></mrow></math>');return [].map.call(d.querySelectorAll('*'),function(e){return e.nodeName+(e.namespaceURI==='http://www.w3.org/1998/Math/MathML')})});
t('offsetParent of body',function(){return [document.body.offsetParent,document.documentElement.offsetParent]});
t('canvas',function(){var c=document.createElement('canvas');return [c.width,c.height,typeof c.getContext]});
t('media',function(){var v=document.createElement('video');return [v.paused,typeof v.play,typeof v.pause,v.canPlayType('a/b')]});
t('constants',function(){return [Node.ELEMENT_NODE,document.TEXT_NODE,Node.prototype.COMMENT_NODE,Range.START_TO_END,Event.prototype.AT_TARGET,XMLHttpRequest.DONE,new XMLHttpRequest().OPENED]});
t('iterator',function(){var d=H('<b onclick=x>1<!--c--></b><i></i>'),i=document.createNodeIterator(d,NodeFilter.SHOW_ELEMENT|NodeFilter.SHOW_COMMENT|NodeFilter.SHOW_TEXT,null),n,o=[];while(n=i.nextNode())o.push(n.nodeName);return o});
t('inert document',function(){var d=document.implementation.createHTMLDocument('');d.body.innerHTML='<form id=f><input name=nodeName></form>';return [d.body.firstChild.attributes.length,d.forms.length,look(Node.prototype,'nodeName').get.call(d.body.firstChild)]});
t('instanceof',function(){return [document.body instanceof Node,document.body instanceof Element.bind(null),document.body instanceof HTMLElement,Object.getPrototypeOf(Uint8Array).name]});
document.body.setAttribute('data-out',r.join('\n'));document.documentElement.setAttribute('data-done','1')})()
