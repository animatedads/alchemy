/* numbers as text, fields of a class, RegExp.$1, the text of a function, array functions on what is no array, letters */
(function () {
function T(n,f){try{console.log(n,JSON.stringify(f()))}catch(e){console.log(n,'!'+e)}}
T('num',()=>[+"0.6250"+"em",String(+"1.50"),parseFloat("0.6250em")+"",Number("2.00")+"",(1.5).toFixed(4)*1+"",+(0.625).toFixed(4)+"em",+"007"+"",+"1e3"+"",+" 5.0 "+"",+"-0.50"+"",+".50"+"",+"5."+"",+"0.000"+"",1.50+"",0.10+"",+"100.0"+"",+"1.0e2"+"",Math.max("1.50","1.20")+"","1.50"*1+"","1.50"-0+"",-"1.50"+"",+"0.1000000000000000000000000"+""]);
T('cls',()=>{eval('class A{\nparts\nsubstrs\nstart;get x(){return 1}\nstatic\ny=2\nb\n*g(){yield 1}\n}');return 1});
T('cls2',()=>{class A{
parts
substrs
start = 1
'q' = 3
static
z = 4
get;

set;
k = 5
};return [Object.keys(new A),A.z]});

})();
(function () {
console.log(1.25-0.25+"",2.5*4+"",`${0.5*0.2}`, (1.25-0.25).toString(), String(2.5*4))

})();
(function () {
console.log([0.5*0.2+"",0.25*0.4+"",1.25-0.25+"",1.5+1.5+"",10/4+"",2.5*4+"",String(0.5*0.2),`${0.25*0.4}`,JSON.stringify({a:+"1.50",b:0.5*0.2}),JSON.parse("[1.50,2.0]")+"",[+"1.50"]+"",Object.keys({[+"1.50"]:1})+"",(+"1.50").toString(),+"1.50"===1.5,new Map([[1.5,1]]).get(+"1.50"),({1.5:2})[+"1.50"],new Set([+"2.0",2]).size,[1,2,3][+"1.0"],Number.isInteger(+"2.00"),"abc".charAt(+"1.0"),(+"2.50").toFixed(1),parseFloat("3.140")+"",parseFloat("-.50")+"",Math.abs("-1.50")+"",isNaN("1.50"),switchy(+"1.0")].join('|'));
function switchy(x){switch(x){case 1:return 'one'}return 'none'}

})();
(function () {
var o=[];
/(a)(b)?(c)/.exec('xxacyy');o.push(RegExp.$1+'|'+RegExp.$2+'|'+RegExp.$3+'|'+RegExp.$4+'|'+RegExp['$&']+'|'+RegExp['$`']+'|'+RegExp["$'"]+'|'+RegExp.lastParen+'|'+RegExp.input+'|'+RegExp.lastMatch);
/zz/.test('a');o.push(RegExp.$1);/(\d+)/.test('ab12');o.push(RegExp.$1+RegExp.leftContext);
'k=v'.replace(/(\w)=(\w)/,function(m,a){o.push(RegExp.$2);return ''});'x9'.match(/x(\d)/);o.push(RegExp.$1);'x8 x7'.match(/x(\d)/g);o.push(RegExp.$1);'a-b'.search(/(-)/);o.push(RegExp.$1);
console.log(o.join('\n'));
var S=function(f){var m=String(f).replace(/\s+/g,'').match(/^(async )?(function ?\*? ?\w*|class \w*)? ?(\([^)]*\))?/);return ''+m[1]+m[2]+m[3]};
function two(a,b){} class K{constructor(q){} m(x,y){}}
console.log([S(two),S(function(a){}),S(async function(z){}),S((a,b)=>a),S(function*g(a){}),S(K).slice(0,16),S(class{}).slice(0,14),/^class\b/.test(K),/^class\b/.test(two+''),(function(a,...r){}).toString().replace(/\s+/g,'').slice(0,17)].join('\n'));
console.log((function(a=()=>1,{b}={},[c]=[]){return a.name+arguments.length})(),(function(a=function(){}){return a.name})(),((a=class{})=>a.name)());

})();
(function () {
function T(n,f){try{console.log(n,JSON.stringify(f()))}catch(e){console.log(n,'!'+e)}}
var A=Array.prototype;
'slice map filter forEach indexOf some every includes find'.split(' ').forEach(m=>{
 T(m+' str',()=>A[m].call('ab',(m=='join'||m=='indexOf'||m=='concat')?'b':x=>x));
 T(m+' num',()=>A[m].call(5,x=>x));
 T(m+' fn',()=>A[m].call(function(a){},x=>x));
 T(m+' args',()=>(function(){return A[m].call(arguments,x=>x)})(1,2));
});
T('strlen',()=>A.slice.call({length:'2',0:'a',1:'b'}));T('hole',()=>{var n=0;A.forEach.call({length:3,1:1},()=>n++);return n});

})();
(function () {
var h=s=>[...s].map(c=>c.codePointAt(0).toString(16)).join(' ');
var W=['Čeština ŽLUŤOUČKÝ','Łódź','ΟΔΥΣΣΕΥΣ ΣΑΣ. Σ Σ1','straße ŉ ﬁ','İstanbul Iı','ДЖон','ԱԲև','Ǆ ǅ ǆ','𐐀𐐨','Ÿ ÿ µ','ḀẞỚ','a\u0301e\u0323\u0302','Å Å','한국어','각','ﬃ ½ ① ｱ','\u0344','ẛ̣','q\u0307\u0323','\u0958','naïve Café','ΐ','\ud800x','x\udc00É','😀É','Σ','ας ΑΣ\'Α','ΑΣ\u0301','ά','𝐀','אּ'];
W.forEach((w,i)=>{console.log(i,h(w.toLowerCase()),'|',h(w.toUpperCase()));['NFC','NFD','NFKC','NFKD'].forEach(f=>console.log(i,f,h(w.normalize(f))))});
console.log('title'.toLocaleUpperCase('tr'),'TITLE I\u0307 İ'.toLocaleLowerCase('tr-TR'),'i'.toLocaleUpperCase(),'I'.toLocaleLowerCase(['az']),'x'.toLocaleUpperCase(undefined));
try{'a'.normalize('x')}catch(e){console.log(e.name)}
console.log(/č/i.test('Č'),/[à-ž]/i.test('Č'),/ß/i.test('ẞ'),/ß/iu.test('ẞ'),/ſ/i.test('s'),/ſ/iu.test('s'),/K/i.test('k'),/K/iu.test('k'),/σ/i.test('ς'),/ł/i.test('Ł'),/µ/i.test('μ'),/é/i.test('É'),/𐐀/iu.test('𐐨'),/ǆ/i.test('ǅ'));
console.log('ŠČŘŽ příliš'.split('').map(c=>c.toLowerCase()).join(''),"crème brûlée".normalize('NFD').replace(/[\u0300-\u036f]/g,''));
var bad=0;for(var c=0x80;c<0x600;c++){var s=String.fromCharCode(c);bad=(bad*31+s.toLowerCase().charCodeAt(0)*7+s.toUpperCase().length+s.normalize('NFD').length*3+s.toUpperCase().charCodeAt(0))%1000003}console.log(bad);

})();
