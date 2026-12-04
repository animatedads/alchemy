// Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2).
// Loader, asset-specific geometry adaptation and renderer only; the ooRexx
// controller supplies local bone quaternions and observed Face Cap weights.
import * as THREE from 'three';
import {FBXLoader} from 'three/addons/loaders/FBXLoader.js';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {KTX2Loader} from 'three/addons/loaders/KTX2Loader.js';
import {MeshoptDecoder} from 'three/addons/libs/meshopt_decoder.module.js';
import {loadFaceSkins} from './skin_materials.js';
import {AudioClock,readProfile} from './audio_clock.js';
import {makeCollisionGuard} from './collision_guard.js';
import {verifyTrajectory} from './trajectory_guard.js';
import {makeDirector} from './director_camera.js';
const params=new URLSearchParams(location.search),capture=params.has('capture'),calibrate=params.has('calibrate');
const framing=await fetch('./framing.json').then(r=>{if(!r.ok)throw Error('Missing framing.json');return r.json()});
const renderer=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});
function sizeCanvas(){const w=Math.max(1,Math.min(innerWidth,innerHeight*16/9));renderer.setSize(Math.round(w),Math.round(w*9/16));}
renderer.setPixelRatio(1);sizeCanvas();renderer.outputColorSpace=THREE.SRGBColorSpace;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.20;document.body.prepend(renderer.domElement);
const scene=new THREE.Scene();scene.background=new THREE.Color(0x202e36);
const camera=new THREE.PerspectiveCamera(32,16/9,.1,2000);
scene.add(new THREE.HemisphereLight(0xfff8ec,0x60768d,2.1));
for(const [color,power,p] of [[0xffe3cc,2,[-3,4,5]],[0xdbe9ff,1.05,[3,1,3]],[0xc9d9f0,1.5,[1,3,-4]]]){
 const l=new THREE.DirectionalLight(color,power);l.position.set(...p);scene.add(l);
}
const gl=new GLTFLoader().setKTX2Loader(new KTX2Loader().setTranscoderPath('./node_modules/three/examples/jsm/libs/basis/').detectSupport(renderer)).setMeshoptDecoder(MeshoptDecoder);
const [body,gltf]=await Promise.all([new FBXLoader().loadAsync('./ybot.fbx'),gl.loadAsync('./facecap.glb')]);
const actor=gltf.scene;scene.add(body);scene.add(actor);body.updateMatrixWorld(true);actor.updateMatrixWorld(true);
const bones=new Map(), bind=new Map();body.traverse(o=>{if(o.isBone&&o.parent?.name!==o.name&&!bones.has(o.name)){bones.set(o.name,o);bind.set(o.name,o.quaternion.clone());}});
const head=bones.get('mixamorigHead');if(!head)throw Error('Head bone not found');
const boneReport=[...bones].map(([name,b])=>({name,parent:b.parent.name,position:b.getWorldPosition(new THREE.Vector3()).toArray(),quaternion:b.getWorldQuaternion(new THREE.Quaternion()).toArray(),local:b.position.toArray(),localQ:b.quaternion.toArray()}));
const surface=body.getObjectByName('Alpha_Surface'),joints=body.getObjectByName('Alpha_Joints');
if(!surface?.isSkinnedMesh||!joints?.isSkinnedMesh)throw Error('Unexpected FBX skinned mesh structure');
// The robot shell is one skinned mesh consisting of connected islands.
// Weld position-equivalent corners for island identification only, then
// index the kept triangles without changing skinning attributes.
const pos=surface.geometry.attributes.position, n=pos.count;
if(surface.geometry.index||n%3)throw Error('Expected the supplied nonindexed FBX');
const groups=new Int32Array(n);for(let i=0;i<n;i++)groups[i]=i;
const find=i=>{while(groups[i]!==i){groups[i]=groups[groups[i]];i=groups[i]}return i};
const unite=(a,b)=>{a=find(a);b=find(b);if(a!==b)groups[b]=a};
const welded=new Map(),v=new THREE.Vector3();
const xyz=[];
for(let i=0;i<n;i++){
 v.fromBufferAttribute(pos,i);const k=[v.x,v.y,v.z].map(x=>Math.round(x*10000)).join(',');
 if(welded.has(k))unite(i,welded.get(k));else welded.set(k,i);
 surface.getVertexPosition(i,v);surface.localToWorld(v);xyz.push(v.clone());
}
for(let i=0;i<n;i+=3){unite(i,i+1);unite(i,i+2)}
const island=new Map();
for(let i=0;i<n;i++){const k=find(i);if(!island.has(k))island.set(k,{bounds:new THREE.Box3(),count:0});const g=island.get(k);g.count++;g.bounds.expandByPoint(xyz[i]);}
const islandReport=[...island].map(([id,g])=>({id,count:g.count,min:g.bounds.min.toArray(),max:g.bounds.max.toArray()}));
// Head shell is wholly above neck, unlike shoulders and torso. Keep neck
// and the separate joint mesh intact. Explicitly require a single island.
const headIslands=[...island].filter(([id,g])=>g.bounds.max.y>175&&g.bounds.min.y>150);
if(headIslands.length!==1)throw Error('Expected one isolated head shell; found '+headIslands.length);
const [hid,hmesh]=headIslands[0],kept=[];for(let i=0;i<n;i+=3)if(find(i)!==hid)kept.push(i,i+1,i+2);
surface.geometry.setIndex(kept);surface.geometry.clearGroups();surface.geometry.addGroup(0,kept.length,0);
surface.material=new THREE.MeshStandardMaterial({color:0x718591,metalness:.22,roughness:.52});
joints.material=new THREE.MeshStandardMaterial({color:0x293c46,metalness:.28,roughness:.5});
let face;actor.traverse(o=>{if(o.isMesh&&o.morphTargetDictionary)face=o});
const skins=await loadFaceSkins(face);skins.select('blend');
const hb=hmesh.bounds,fb=new THREE.Box3().setFromObject(actor),fc=fb.getCenter(new THREE.Vector3()),fs=fb.getSize(new THREE.Vector3());
const mountBottom=hb.min.y-0.6,mountHeight=27.252544652158072,scale=mountHeight/fs.y;
actor.scale.setScalar(scale);
// Fit the head shell volume (centimeter FBX) while preserving all Face Cap
// authored transforms. Do not remove grp_scale or the eye/teeth hierarchy.
actor.position.set(hb.getCenter(new THREE.Vector3()).x-scale*fc.x,mountBottom-scale*fb.min.y,hb.getCenter(new THREE.Vector3()).z-scale*fc.z);
// Static rig fit. Calibrate the actual visible face mesh, not the
// aggregate scene bounds (which include eyes, teeth and authored transforms).
// Keep the neck and skeleton unmodified. Mount before playback.
actor.scale.multiplyScalar(framing.rig.scale);
actor.position.set(actor.position.x*framing.rig.scale,framing.rig.chin+(actor.position.y-157)*framing.rig.scale,actor.position.z*framing.rig.scale);
actor.updateMatrixWorld(true);head.attach(actor);body.updateMatrixWorld(true);
const faceBox=new THREE.Box3().setFromObject(actor);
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
 chest:slabBoxes(49849,'mixamorigSpine2',7),
 pelvis:slabBoxes(34308,'mixamorigHips',4),
 leftThigh:slabBoxes(26154,'mixamorigLeftUpLeg',4),
 rightThigh:slabBoxes(30942,'mixamorigRightUpLeg',4),
 waist:slabBoxes(38553,'mixamorigSpine',4),
 head:{min:faceBox.min.toArray(),max:faceBox.max.toArray()}
};

const eyeGroups=[actor.getObjectByName('grp_eyeLeft'),actor.getObjectByName('grp_eyeRight')].sort((a,b)=>b.getWorldPosition(new THREE.Vector3()).x-a.getWorldPosition(new THREE.Vector3()).x);
const cal=await fetch('./reference_calibration.json').then(r=>r.json());
const rig=face.morphTargetDictionary;
function gaze(){for(let k=0;k<2;k++){const e=eyeGroups[k],side=k?'R':'L',w=n=>face.morphTargetInfluences[rig[n+'_'+side]]||0;
 const yaw=(w('eyeLookIn')-w('eyeLookOut'))*(k===0?-1:1)*cal.rig.gazeYawGain,pitch=(w('eyeLookUp')-w('eyeLookDown'))*cal.rig.gazePitchGain;
 // Consistent with face-only anatomical eye orientation correction.
 e.quaternion.setFromAxisAngle(new THREE.Vector3(0,0,-1),yaw).multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(1,0,0),-pitch));
}}
camera.position.set(0,139,183);camera.lookAt(0,139,0);
const render=()=>renderer.render(scene,camera);
if(!capture)addEventListener("resize",()=>{sizeCanvas();render();});
function shotCamera(id){const shot=framing.clips[id];if(!shot)throw Error('No camera calibration for '+id);
 camera.position.fromArray(shot.position);camera.fov=shot.fov;camera.lookAt(shot.position[0],shot.position[1],0);camera.updateProjectionMatrix();camera.updateMatrixWorld(true);
}
const report={bones:boneReport,islands:islandReport,headShell:{id:hid,min:hb.min.toArray(),max:hb.max.toArray(),removedTriangles:hmesh.count/3,remainingSurfaceTriangles:kept.length/3},mount:{parent:actor.parent.name,scale:scale*framing.rig.scale,framingRig:framing.rig,localPosition:actor.position.toArray(),localQuaternion:actor.quaternion.toArray(),bbox:{min:faceBox.min.toArray(),max:faceBox.max.toArray()}},jointsTriangles:joints.geometry.attributes.position.count/3,faceVertices:face.geometry.attributes.position.count,morphs:Object.keys(rig),skin:skins.info().active};
window.rigCalibration=report;
document.getElementById('status').textContent='Y Bot body + Face Cap head | frame-matched';
if(calibrate)render();
if(!calibrate){
 const permitted=['ollie'];
 const profile=permitted.includes(params.get('profile'))?params.get('profile'):'ollie';
 const auditBefore=profile==='an'&&params.get('audit')==='before';
 const track=await fetch('./'+(auditBefore?'an_before':profile)+'.json').then(r=>{if(!r.ok)throw Error('Profile motion unavailable');return r.json()});
 if(!auditBefore&&(!track.collisionGuard||!track.collisionReport||track.collisionReport.collisionAfterFrames!==0||track.frames.some(f=>f.bodyAlpha!==0)||track.bodyFrames.some(f=>f.guard!=='checked-display-pose')))throw Error('Track is not collision-qualified');
 const policy=await fetch("./trajectory_policy.json").then(r=>r.json());
 const rateQualification=verifyTrajectory(track,bind,policy);
 const director=params.get("director")==="1"?makeDirector(await fetch("./director_plan.json").then(r=>r.json()),+track.durationMs,camera):null;
 const collisionConfig=await fetch('./collision_rig.json').then(r=>{if(!r.ok)throw Error('Missing collision calibration');return r.json()});
 const guard=makeCollisionGuard(collisionConfig,bones,boneReport);
 const ids=track.names.map(n=>{if(rig[n]===undefined)throw Error('Unknown morph '+n);return rig[n]});
 const frameMap=new Map(track.bodyFrames.map(f=>[f.t,f]));
 const temp=new THREE.Quaternion();
 const hips=bones.get('mixamorigHips'),hipsRest=hips.position.clone(),rootA=new THREE.Vector3(),rootB=new THREE.Vector3();
 let expressive=params.has("expressive"),currentIndex=0;
 function at(index,draw=true){
  index=Math.max(0,Math.min(track.frames.length-1,index));currentIndex=index;const f=track.frames[index];let shotId="fixed";if(director)shotId=director(f.t);else shotCamera(f.clip);
  for(const [n,b] of bones)b.quaternion.copy(bind.get(n));
  let a=frameMap.get(f.bodyTime),b=frameMap.get(f.bodyNext);
  if(!a)throw Error('Missing body frame '+f.bodyTime);
  hips.position.copy(hipsRest);
  if(a.rootOffset){rootA.fromArray(a.rootOffset);if(f.bodyAlpha&&b?.clip===a.clip&&b.rootOffset)rootA.lerp(rootB.fromArray(b.rootOffset),f.bodyAlpha);hips.position.add(rootA);}
  
  for(const [name,q] of Object.entries(a.bones)){
   const bone=bones.get(name);if(!bone)throw Error('Missing bone '+name);bone.quaternion.fromArray(q).normalize();
   // Interpolate the ooRexx-selected local rotations only within a cut.
   // Gap estimates remain marked in the controller track.
   if(f.bodyAlpha&&b&&b.clip===a.clip&&Object.hasOwn(b.bones,name))bone.quaternion.slerp(temp.fromArray(b.bones[name]).normalize(),f.bodyAlpha);
  }
  const weights=expressive?f.expressiveW:f.w;
  face.morphTargetInfluences.fill(0);for(let i=0;i<ids.length;i++)face.morphTargetInfluences[ids[i]]=weights[i];
  // f.headWorldQ is computed in ooRexx at 25fps, independent of chest.
  // Convert its coordinate frame to the current parent for rendering only.
  gaze();body.updateMatrixWorld(true);
  head.quaternion.copy(head.parent.getWorldQuaternion(new THREE.Quaternion()).invert().multiply(temp.fromArray(f.headWorldQ).normalize()));
  body.updateMatrixWorld(true);const hits=guard();
  if(!auditBefore&&hits.length)throw Error('Display blocked by body collision guard at '+f.t+'ms: '+JSON.stringify(hits[0]));
  if(draw)render();
  document.getElementById('status').textContent=(auditBefore?'DIAGNOSTIC UNSAFE: Adventures and Naps':track.characterParameters?.name||'Trajectory-qualified')+' | '+(f.t/1000).toFixed(2)+'s';
  const visibility=[];for(const side of ["Left","Right"])for(const nm of ["Hand","HandThumb4","HandIndex4","HandMiddle4","HandRing4","HandPinky4"]){const b=bones.get("mixamorig"+side+nm);if(b){const q=b.getWorldPosition(new THREE.Vector3()).project(camera);visibility.push(Math.abs(q.x)<=1&&Math.abs(q.y)<=1&&q.z>=-1&&q.z<=1)}}
  return {frame:index,shotId,handPointsInFrame:visibility.filter(Boolean).length,handPointsTotal:visibility.length,rateQualification,collisionHits:hits.length,collisionParts:Object.fromEntries(["upper","fore","palm","finger"].map(k=>[k,hits.filter(h=>h.part===k).length])),head:head.getWorldPosition(new THREE.Vector3()).toArray(),headWorldQ:head.getWorldQuaternion(new THREE.Quaternion()).toArray(),mouth:face.morphTargetInfluences[rig.jawOpen],left:bones.get('mixamorigLeftHand').getWorldPosition(new THREE.Vector3()).toArray(),right:bones.get('mixamorigRightHand').getWorldPosition(new THREE.Vector3()).toArray(),bodyValid:a.valid,armPoints:Object.fromEntries(["Left","Right"].map(side=>[side,["Arm","ForeArm","Hand"].map(n=>bones.get("mixamorig"+side+n).getWorldPosition(new THREE.Vector3()).toArray())]))};
 }
 function measurements(i, vertices=false){
  const state=at(i),project=p=>{const v=new THREE.Vector3().fromArray(p).project(camera);return [(v.x+1)*320,(1-v.y)*180]};
  const points=[];for(let j=0;j<face.geometry.attributes.position.count;j++){face.getVertexPosition(j,v);face.localToWorld(v);points.push(v.toArray());}
  const projected=points.map(project), xs=projected.map(p=>p[0]),ys=projected.map(p=>p[1]);
  const fingertips=Object.fromEntries(["Left","Right"].map(side=>[side,["Thumb","Index","Middle","Ring","Pinky"].map(f=>bones.get("mixamorig"+side+"Hand"+f+"4")||bones.get("mixamorig"+side+"Hand"+f+"3")).filter(Boolean).map(b=>b.getWorldPosition(new THREE.Vector3()).toArray())]));
  return {...state, headBox:[Math.min(...xs),Math.min(...ys),Math.max(...xs),Math.max(...ys)],vertices:vertices?points:undefined,fingertips};
 }
 window.bodyPerformer={poseFrame:i=>at(i,false),measurements,setExpressive(value){expressive=Boolean(value);at(currentIndex)},renderFrame(i){const state=at(i);return {state,image:renderer.domElement.toDataURL('image/jpeg',.93).split(',')[1]}},inspection:()=>report,frameCount:track.frames.length};
 at(0);
 if(!capture){
  const ac=new AudioClock(new AudioContext());await ac.load('./audio.wav');
  const controls=document.createElement('div');controls.style='position:fixed;bottom:0;left:0;right:0;background:#0c1822cc;padding:8px;display:flex;gap:12px;align-items:center';
  controls.innerHTML='<button id="play">Play</button><input id="seek" type="range" min="0" max="'+(track.frames.length-1)+'" value="0" style="flex:1"><span id="time">0.00s</span><label>Lead (ms) <input id="lead" type="number" min="-200" max="200" value="0" style="width:64px"></label><label>Device offset (ms) <input id="offset" type="number" min="-500" max="500" value="0" style="width:64px"></label>';
  document.body.append(controls);
  const select=document.createElement('select');select.setAttribute('aria-label','Character');for(const id of permitted){let opt=document.createElement('option');opt.value=id;opt.textContent='Ollie motion — Phoebe audio';opt.selected=id===profile;select.append(opt)}select.onchange=()=>location.search='?profile='+select.value;controls.prepend(select);
  const play=controls.querySelector('#play'),seek=controls.querySelector('#seek'),time=controls.querySelector('#time'),lead=controls.querySelector('#lead'),offset=controls.querySelector('#offset');
  const prior=readProfile(localStorage,'performance-slam-v06-sync');offset.value=prior.measured?prior.deviceOffsetMs:0;
  let previous=-1;
  play.onclick=async()=>{if(ac.playing)ac.pause();else await ac.play();};seek.oninput=()=>{ac.seek(Number(seek.value)*.04);at(Number(seek.value));};
  function tick(){if(ac.playing){ac.finish();const ms=ac.time*1000+Math.max(-200,Math.min(200,Number(lead.value)||0))+Math.max(-500,Math.min(500,Number(offset.value)||0));const i=Math.max(0,Math.min(track.frames.length-1,Math.floor(ms/40)));if(i!==previous){at(i);previous=i;}seek.value=i;time.textContent=ac.time.toFixed(2)+'s';}play.textContent=ac.playing?'Pause':'Play';requestAnimationFrame(tick);}
  tick();
 }
}
