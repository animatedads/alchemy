function clipY(poly,Y,above){
 const out=[];
 for(let i=0;i<poly.length;i++){
  const a=poly[i],b=poly[(i+1)%poly.length];
  const ia=above?a.y>=Y:a.y<=Y,ib=above?b.y>=Y:b.y<=Y;
  if(ia)out.push(a);
  if(ia!==ib)out.push(a.clone().lerp(b,(Y-a.y)/(b.y-a.y)));
 }
 return out;
}
function slabBoxes(id,bone,bandCount){
 const box=island.get(id).bounds,step=(box.max.y-box.min.y)/bandCount,result=[];
 for(let band=0;band<bandCount;band++){
  const lo=box.min.y+step*band,hi=box.min.y+step*(band+1),bounds=new THREE.Box3();
  for(let i=0;i<n;i+=3)if(find(i)===id){
   let poly=clipY([xyz[i],xyz[i+1],xyz[i+2]],lo,true);
   if(poly.length)poly=clipY(poly,hi,false);
   for(const v of poly)bounds.expandByPoint(v);
  }
  if(!bounds.isEmpty())result.push({name:'island-'+id+'-'+band,bone,min:bounds.min.toArray(),max:bounds.max.toArray(),source:'rest mesh triangle-clipped horizontal slab'});
 }
 return result;
}
window.collisionCalibration={
 chest:slabBoxes(11812,'mixamorigSpine2',7),
 pelvis:slabBoxes(2962,'mixamorigHips',4),
 leftThigh:slabBoxes(18875,'mixamorigLeftUpLeg',4),
 rightThigh:slabBoxes(84761,'mixamorigRightUpLeg',4),
 head:{min:faceBox.min.toArray(),max:faceBox.max.toArray()}
};
