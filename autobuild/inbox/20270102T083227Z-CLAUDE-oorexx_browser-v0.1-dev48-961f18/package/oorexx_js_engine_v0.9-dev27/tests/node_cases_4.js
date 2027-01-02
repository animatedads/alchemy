// Architecture: Tom Dyer. Code: Claude (Opus 5.6). What Node writes for it is in node_cases_4.txt
function c(f,x,y){console.log(f+'('+x+(y!==undefined?','+y:'')+')',Math[f](x,y))}
for(var f of ['log1p','expm1','sinh','cosh','tanh','asinh','acosh','atanh','cbrt','sqrt','log','log2','log10','exp','sign','trunc'])for(var x of [Infinity,-Infinity,NaN,0,0.5,1000])c(f,x);
for(x of [1,2,4,8,16,1024,65536])c('log2',x);for(x of [1,10,100,1000,1e6,1e15])c('log10',x);for(x of [1,8,27,64,125,1000,-27])c('cbrt',x);for(x of [0.01,0.04,2,3,9,2.25,10])c('sqrt',x);
for(x of [Infinity,-Infinity,1,-1,0])for(var y of [Infinity,-Infinity,2,-2])c('atan2',y,x);
c('sin',1);c('cos',1);c('sin',3);c('log',10);c('log',1000);c('hypot',3,4);c('hypot',1,1);c('pow',2,0.5);c('pow',10,15);c('pow',2,-3);
