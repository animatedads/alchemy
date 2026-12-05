// Capture-only measurement hooks. No mutation of performance tracks.
import * as THREE from 'three';
export function installHairCapture(api,{hair,actor,face,head,body,camera,renderer,render,at,neutralHeadWorldQ}){
 const cap=actor.getObjectByName('grp_transform');
 function inspection(){
  const weights=Array.from(face.morphTargetInfluences);
  if(!hair)return {hair:null,weights};
  hair.updateWorldMatrix(true,true);
  const relatives=[hair,...hair.children].map(o=>{
   const rel=o.parent.matrixWorld.clone().invert().multiply(o.matrixWorld).elements;
   return Math.max(...rel.map((x,i)=>Math.abs(x-o.matrix.elements[i])));
  });
  const chain=[];for(let p=hair;p;p=p.parent){chain.push(p.name||p.type);if(p===head)break;}
  return {hair:{
   chain,attached:hair.parent===cap&&actor.parent===head,
   localPosition:hair.position.toArray(),localQuaternion:hair.quaternion.toArray(),localScale:hair.scale.toArray(),
   error:Math.max(...relatives),vertices:hair.children.reduce((n,o)=>n+o.geometry.attributes.position.count,0),
   triangles:hair.children.reduce((n,o)=>n+o.geometry.index.count/3,0),
   worldPosition:hair.getWorldPosition(new THREE.Vector3()).toArray(),
   headWorldQ:head.getWorldQuaternion(new THREE.Quaternion()).toArray()
  },weights};
 }
 api.hairInspection=inspection;
 if(!hair)return;
 api.hairTurn=(i,yaw,pitch,roll)=>{
  at(i,false);
  const savedQ=head.quaternion.clone(),savedCam=camera.position.clone(),savedRot=camera.quaternion.clone(),savedFov=camera.fov;
  try{
   const q=new THREE.Quaternion().setFromEuler(new THREE.Euler(pitch*Math.PI/180,yaw*Math.PI/180,roll*Math.PI/180,'YXZ')).multiply(neutralHeadWorldQ);
   head.quaternion.copy(head.parent.getWorldQuaternion(new THREE.Quaternion()).invert().multiply(q));
   body.updateMatrixWorld(true);
   const target=cap.localToWorld(new THREE.Vector3(0,-4,-1));
   camera.position.copy(target).add(new THREE.Vector3(0,0,93));
   camera.fov=32;camera.lookAt(target);camera.updateProjectionMatrix();camera.updateMatrixWorld(true);
   render();
   return {angles:[yaw,pitch,roll],inspection:inspection().hair,
    requestedHeadQ:q.toArray(),image:renderer.domElement.toDataURL('image/jpeg',.94).split(',')[1]};
  }finally{
   head.quaternion.copy(savedQ);body.updateMatrixWorld(true);
   camera.position.copy(savedCam);camera.quaternion.copy(savedRot);camera.fov=savedFov;
   camera.updateProjectionMatrix();camera.updateMatrixWorld(true);render();
  }
 };
}
