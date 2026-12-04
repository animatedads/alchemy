import * as THREE from 'three';
import {FBXLoader} from 'three/addons/loaders/FBXLoader.js';
import fs from 'node:fs';
for(const [tag,file] of [['X','base/performance_slam_v0.14_upper_body/player/xbot.fbx'],['Y','upload/Y Bot.fbx']]){
 const d=fs.readFileSync(file),b=d.buffer.slice(d.byteOffset,d.byteOffset+d.byteLength);const body=new FBXLoader().parse(b,'');body.updateMatrixWorld(true);
 const bones=[],meshes=[];
 body.traverse(o=>{if(o.isBone)bones.push({name:o.name,parent:o.parent.name,position:o.getWorldPosition(new THREE.Vector3()).toArray(),quaternion:o.getWorldQuaternion(new THREE.Quaternion()).toArray(),local:o.position.toArray(),localQ:o.quaternion.toArray()});else if(o.isMesh)meshes.push({name:o.name,skinned:o.isSkinnedMesh,vertices:o.geometry.attributes.position.count,bbox:new THREE.Box3().setFromObject(o,true).getSize(new THREE.Vector3()).toArray()})});
 fs.writeFileSync('ybot-study/'+tag+'.json',JSON.stringify({bones,meshes},null,2));
 console.log(tag,meshes,bones.length,bones.filter(o=>/Head$|Neck$|Spine2$|(?:Left|Right)(?:Arm|ForeArm|Shoulder|Hand)$/.test(o.name)));
}
