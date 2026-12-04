// Architecture: Tom Dyer | Coding: ChatGPT.
// Browser display guard only; correction lives in the ooRexx/native provider.
// Verify current actual world transformations before drawing a frame.
import * as THREE from 'three';
export function makeCollisionGuard(config,bones,bindReport){
 const V=x=>new THREE.Vector3().fromArray(x),Q=x=>new THREE.Quaternion().fromArray(x).normalize();
 const bind=new Map(bindReport.map(b=>[b.name,{p:V(b.position),q:Q(b.quaternion)}]));
 const geom=config.geometry;
 const boxes=config.boxes.map(b=>({...b,lo:V(b.min),hi:V(b.max),rest:bind.get(b.bone)}));
 function pointDistance2(p,lo,hi){
  let d=0;for(let i=0;i<3;i++){const x=p.getComponent(i),v=Math.max(lo.getComponent(i)-x,0,x-hi.getComponent(i));d+=v*v;}return d;
 }
 // Distance squared is convex on the segment. Ternary minimisation is
 // independent of the native piecewise-quadratic implementation.
 function distance2(a,b,lo,hi,rr){
  const d=b.clone().sub(a);let l=0,r=1;
  function evalAt(t){return pointDistance2(a.clone().addScaledVector(d,t),lo,hi)}
  // Broad rejection avoids repeated minimisations for distant boxes.
  for(let i=0;i<3;i++){
   const x=a.getComponent(i),y=b.getComponent(i);if(Math.max(x,y)<lo.getComponent(i)-rr||Math.min(x,y)>hi.getComponent(i)+rr)return Infinity;
  }
  for(let i=0;i<36;i++){const x=l+(r-l)/3,y=r-(r-l)/3;if(evalAt(x)<=evalAt(y))r=y;else l=x;}
  return Math.min(evalAt(0),evalAt(1),evalAt((l+r)/2));
 }
 return function guard(){
  const tf=new Map();
  function bone(n){if(tf.has(n))return tf.get(n);const b=bones.get(n);if(!b)throw Error('Collision rig bone missing '+n);const v={p:b.getWorldPosition(new THREE.Vector3()),q:b.getWorldQuaternion(new THREE.Quaternion()).normalize()};tf.set(n,v);return v}
  const transformed=boxes.map(b=>{const t=bone(b.bone),q=b.rest.q.clone().multiply(t.q.clone().invert());return {b,t,q}});
  const hits=[];
  for(const side of ['Left','Right']){
   const pre='mixamorig'+side,J=n=>bone(pre+n).p;
   const s=J('Arm'),e=J('ForeArm'),w=J('Hand'),segments=[
    ['upper',s.clone().lerp(e,geom.upperSocketFraction),e,geom.upperRadius],
    ['fore',e,w,geom.foreRadius],['palm',w,J('HandMiddle1'),geom.palmRadius]
   ];
   for(const finger of ['Thumb','Index','Middle','Ring','Pinky'])for(let i=1;i<=3;i++)segments.push(['finger',J('Hand'+finger+i),J('Hand'+finger+(i+1)),geom.fingerRadius]);
   for(const [kind,a,b,rad] of segments)for(const box of transformed){
    const p=a.clone().sub(box.t.p).applyQuaternion(box.q).add(box.b.rest.p),q=b.clone().sub(box.t.p).applyQuaternion(box.q).add(box.b.rest.p);
    const rr=rad+geom.clearance-.01; // 0.01 cm numerical tolerance; still positive margin.
    if(distance2(p,q,box.b.lo,box.b.hi,rr)<rr*rr)hits.push({side,part:kind,box:box.b.name});
   }
  }
  return hits;
 };
}
