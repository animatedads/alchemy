// Architecture: Tom Dyer. Code: Claude (Opus 5.6). What Node writes for it is in node_cases_7.txt
[[1e21,36],[1e22,16],[123456789.123,2],[0.1,2],[0.1,3],[0.1,16],[1/3,7],[255.5,16],[-7.25,8],[Math.PI,16],[1e-7,36],[2**53,2],[2**60,32],[1e300,36],[0.5,36],[123.456,36],[0,2],[NaN,2],[Infinity,16],[1e-20,10]].forEach((x,i)=>console.log('r'+i,x[0].toString(x[1])));
for(var r of [1,37,0])try{(5).toString(r);console.log('e'+r,'none')}catch(e){console.log('e'+r,e.name)}
for(var i=0;i<12;i++)console.log('k'+i,(i*0.0123456789+i).toString(36),parseInt('zz',36));
for(const r of [3,7,32,36])[1.234567890123e17,98765432109876540000,4.44e25,7.7e19,123456789012345680,0.123456789,0.987654321,12.75,5e-5,1e15+0.5,0.7734921].forEach((v,i)=>console.log('p'+r+'_'+i,v.toString(r)));
