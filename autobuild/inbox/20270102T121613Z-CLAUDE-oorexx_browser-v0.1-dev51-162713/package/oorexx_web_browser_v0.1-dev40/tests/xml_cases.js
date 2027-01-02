/* XML in DOMParser. The expected answers are in xml_expected.txt, taken from jsdom. Code: Claude (Opus 5.6). */
(function(){var r=[];function t(n,f){var v;try{v=f();if(v&&typeof v==='object')v=JSON.stringify(v)}catch(e){v='!'+(e&&e.name)}r.push(n+' => '+String(v).replace(/\n/g,'|'))}
var X=function(s,k){return new DOMParser().parseFromString(s,k||'text/xml')};
var RSS='<?xml version="1.0" encoding="UTF-8"?>\n<!-- c --><rss version="2.0" xmlns:media="http://m.test/"><channel><title>A &amp; B</title><link>http://a.test/</link><item><title><![CDATA[x <b>y</b>]]></title><link>http://a.test/1</link><pubDate>Mon</pubDate><media:thumbnail url="u.png"/></item><item><title>Two</title></item></channel></rss>';
t('root',function(){var d=X(RSS);return [d.documentElement.tagName,d.documentElement.nodeName,d.documentElement.getAttribute('version'),d.contentType,d.nodeType]});
t('items',function(){var d=X(RSS);return [].map.call(d.querySelectorAll('item'),function(i){return i.querySelector('title').textContent})});
t('link text',function(){var d=X(RSS);return [].map.call(d.getElementsByTagName('link'),function(i){return i.textContent})});
t('case',function(){var d=X(RSS);return [d.getElementsByTagName('pubDate').length,d.querySelector('pubDate').textContent,d.querySelector('pubDate').tagName]});
t('prefix',function(){var d=X(RSS),m=d.getElementsByTagName('media:thumbnail')[0];return [m.tagName,m.localName,m.prefix,m.namespaceURI,m.getAttribute('url')]});
t('tagNS',function(){var d=X(RSS);return [d.getElementsByTagNameNS('http://m.test/','thumbnail').length,d.getElementsByTagNameNS('*','item').length]});
t('selector ns',function(){return X(RSS).querySelector('media\\:thumbnail, thumbnail').getAttribute('url')});
t('attrs case',function(){var e=X('<a Bc="1" d:E="2" xmlns:d="q"/>').documentElement;return [e.getAttribute('Bc'),e.attributes[0].name,e.getAttribute('d:E')]});
t('children',function(){var e=X('<a> <b/>t<!--c--><c>u</c></a>').documentElement;return [e.childNodes.length,e.children.length,e.firstElementChild.tagName,e.lastChild.textContent]});
t('default ns',function(){var d=X('<feed xmlns="http://www.w3.org/2005/Atom"><entry><id>1</id></entry></feed>');return [d.documentElement.namespaceURI,d.querySelector('entry > id').textContent]});
t('entities',function(){return X('<a b="&lt;&quot;">&#65;&#x42;&apos;&gt;</a>').documentElement.textContent+X('<a b="&lt;&quot;"/>').documentElement.getAttribute('b')});
t('serialize',function(){return new XMLSerializer().serializeToString(X('<a x="1&lt;"><B/><c>t&amp;</c></a>'))});
t('serialize empty',function(){return new XMLSerializer().serializeToString(X('<a><link/><p></p></a>').documentElement)});
t('outerHTML',function(){return X('<a><B c="1"/></a>').documentElement.outerHTML});
t('bad',function(){return X('<a><b></a>').getElementsByTagName('parsererror').length>0});
t('bad text',function(){return X('hello').getElementsByTagName('parsererror').length>0});
t('bad two',function(){return X('<a/><b/>').getElementsByTagName('parsererror').length>0});
t('good',function(){return X('<a/>').getElementsByTagName('parsererror').length});
t('svg',function(){var d=X('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1 1"><linearGradient id="g"/></svg>','image/svg+xml');return [d.documentElement.tagName,d.documentElement.getAttribute('viewBox'),d.querySelector('linearGradient').id,d.getElementById('g')!==null]});
t('kinds',function(){return ['text/xml','application/xml','application/xhtml+xml','image/svg+xml','text/html'].map(function(k){return X('<a/>',k).contentType})});
t('bad kind',function(){X('<a/>','text/plain')});
t('firstChild',function(){return X('<?xml version="1.0"?><!DOCTYPE a><a/>').firstChild.nodeType});
t('body',function(){return [X('<a/>').body,X('<a/>').title]});
t('create',function(){var d=document.implementation.createDocument('','root',null),e=d.createElement('aB');e.setAttribute('xY','1');d.documentElement.appendChild(e);return new XMLSerializer().serializeToString(d)});
t('import',function(){var n=document.importNode(X('<item><b>x</b></item>').documentElement,true),d=document.createElement('div');d.appendChild(n);return d.innerHTML});
t('cdata',function(){var e=X('<a><![CDATA[<x>]]></a>').documentElement;return [e.textContent,e.firstChild.data]});
t('nested same',function(){return X('<a><a><a>1</a></a></a>').getElementsByTagName('a').length});
t('space',function(){return X('<a>\r\n b </a>').documentElement.textContent});
document.body.setAttribute('data-out',r.join('\n'));document.documentElement.setAttribute('data-done','1')})()
