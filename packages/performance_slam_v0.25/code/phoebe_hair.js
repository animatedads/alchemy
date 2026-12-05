// Architecture: Tom Dyer | Coding: ChatGPT.
// Fitted short undercut, from Phoebe's supplied texture (not a supplied mesh).
import * as THREE from 'three';

const TAU=2*Math.PI, rad=Math.PI/180, clamp=THREE.MathUtils.clamp;
const smooth=(a,b,x)=>{const t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t);};
const N=96, TOP=24, SIDE=12;
// Authored in Face Cap grp_transform coordinates: +Y forward, -Z up.
// The group already inherits the animated Mixamo head. No world-space updates.
const origin=new THREE.Vector3(0,-5,-4);
function crop(image,x,y,w,h){
 const c=document.createElement('canvas');c.width=w;c.height=h;
 c.getContext('2d').drawImage(image,x,y,w,h,0,0,w,h);
 const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;
 t.anisotropy=8;return t;
}
function fitSurface(face,parent){
 parent.updateWorldMatrix(true,true);
 const inv=parent.matrixWorld.clone().invert().multiply(face.matrixWorld);
 const p=face.geometry.attributes.position,ix=face.geometry.index;
 if(!ix||p.count!==2694)throw Error('Phoebe hair requires the qualified Face Cap geometry');
 const v=Array.from({length:p.count},(_,i)=>new THREE.Vector3().fromBufferAttribute(p,i).applyMatrix4(inv));
 const tris=[];for(let i=0;i<ix.count;i+=3)tris.push([v[ix.getX(i)],v[ix.getX(i+1)],v[ix.getX(i+2)]]);
 const ray=new THREE.Ray(origin.clone()),hit=new THREE.Vector3();
 return (a,theta)=>{
  // Cast from within the cranium onto the actual neutral scalp, not a generic
  // sphere. Use closest outward crossing so unrelated ear geometry cannot win.
  ray.direction.set(Math.sin(a)*Math.sin(theta),Math.cos(a)*Math.sin(theta),-Math.cos(theta));
  let best=Infinity;
  for(const [x,y,z] of tris){if(ray.intersectTriangle(x,y,z,false,hit)){
   const d=hit.distanceToSquared(origin);if(d>1e-6&&d<best)best=d;
  }}
  if(!Number.isFinite(best))throw Error('Missing scalp intersection at '+a+','+theta);
  return ray.at(Math.sqrt(best),new THREE.Vector3());
 };
}
function edges(a){
 const c=Math.cos(a),rear=smooth(0,1,-c),side=smooth(.96,.10,c),front=smooth(.20,.90,c);
 const fringe=front*(.45*Math.sin(13*a)+.28*Math.sin(28*a)+.22*Math.sin(43*a));
 const top=(66+7*front+10*rear+2.5*Math.sin(a)*front+fringe)*rad;
 // Temple/ear line stays above ears. Back tapers toward the nape.
 const bottom=(top/rad+1.5+17*side+13*rear)*rad;
 return [top,bottom];
}
function shell(sample,section){
 const isTop=section==='crop',rows=isTop?TOP:SIDE;
 const positions=[],uv=[],colors=[],indices=[];
 for(let r=0;r<=rows;r++){
  const f=r/rows;
  for(let j=0;j<=N;j++){
   const a=(j/N-.5)*TAU,[top,bottom]=edges(a);
   const theta=isTop?Math.max(.001,top*f):THREE.MathUtils.lerp(top,bottom,f);
   const v=sample(a,theta),direction=v.clone().sub(origin).normalize();
   const front=Math.max(0,Math.cos(a)),frontFade=smooth(.25,.90,front);
   const edgeVolume=THREE.MathUtils.lerp(.32,.065,frontFade);
   // Top is softly raised, with more body in the swept front. Fade
   // clipped sides into the skin; no floating rim.
   const ridge=.065*Math.sin(3.5*v.x+1.35*v.y+.5*Math.sin(v.y))*Math.sin(Math.PI*f);
   const depth=isTop?edgeVolume+(1.08+.28*front-edgeVolume)*(1-smooth(.45,1,f))+ridge
       :THREE.MathUtils.lerp(edgeVolume,-.025,smooth(0,.44,f))+.10*Math.sin(Math.PI*f);
   v.addScaledVector(direction,depth);
   positions.push(v.x,v.y,v.z);
   if(isTop){
    const rr=Math.tan(theta/2)/Math.tan(40*rad);
    const px=Math.sin(a)*rr,py=Math.cos(a)*rr;
    uv.push(.5+.42*(px+.17*py),.5+.42*(py-.17*px));
   }
   else uv.push(j/N*2,1-f);
   const alpha=isTop?1:(1-smooth(.32,1,f))*(1-.70*frontFade);
   colors.push(1,1,1,alpha);
  }
 }
 const stride=N+1;
 for(let r=0;r<rows;r++)for(let j=0;j<N;j++){
  const a=r*stride+j,b=a+stride;indices.push(a,b,a+1,b,b+1,a+1);
 }
 const g=new THREE.BufferGeometry();
 g.setAttribute('position',new THREE.Float32BufferAttribute(positions,3));
 g.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2));
 g.setAttribute('color',new THREE.Float32BufferAttribute(colors,4));
 g.setIndex(indices);g.computeVertexNormals();
 // The azimuth seam is at the back. Weld seam normals (not UVs).
 const normal=g.attributes.normal;
 for(let r=0;r<=rows;r++){
  const a=r*stride,b=a+N;
  const n=new THREE.Vector3().fromBufferAttribute(normal,a).add(new THREE.Vector3().fromBufferAttribute(normal,b)).normalize();
  normal.setXYZ(a,...n.toArray());normal.setXYZ(b,...n.toArray());
 }
 return g;
}
export async function attachPhoebeHair(actor,face,url='./phoebe_short_hair_undercut_albedo.jpg'){
 const parent=actor.getObjectByName('grp_transform');
 if(!parent||!actor.parent?.isBone||!['mixamorigHead','mixamorig:Head'].includes(actor.parent.name))
  throw Error('Phoebe hair requires Face Cap under the animated Mixamo head');
 if(parent.getObjectByName('PhoebeShortHair'))throw Error('Hair already attached');
 const image=await new THREE.ImageLoader().loadAsync(url);
 if(image.width!==1024||image.height!==1024)throw Error('Unexpected Phoebe albedo dimensions');
 // JPEG has a baked checkerboard, not alpha. Sample only interior hair
 // pixels, using the cropped short-side strip and long swept top region.
 const topTex=crop(image,320,360,420,245),sideTex=crop(image,250,670,540,65);
 // Single continuous UV field: no mirrored seams over the crown.
 sideTex.wrapS=THREE.RepeatWrapping;
 const sample=fitSurface(face,parent),root=new THREE.Group();root.name='PhoebeShortHair';
 const topMat=new THREE.MeshStandardMaterial({map:topTex,color:0xbebebe,roughness:.72,metalness:0});
 const sideMat=new THREE.MeshStandardMaterial({map:sideTex,roughness:.74,metalness:0,vertexColors:true,transparent:true,depthWrite:false});
 const top=new THREE.Mesh(shell(sample,'crop'),topMat);top.name='PhoebeSweptCrop';
 const sides=new THREE.Mesh(shell(sample,'side'),sideMat);sides.name='PhoebeUndercut';
 root.add(top,sides);
 parent.add(root);root.position.set(0,0,0);root.quaternion.identity();root.scale.setScalar(1);
 root.updateWorldMatrix(true,true);
 return root;
}
