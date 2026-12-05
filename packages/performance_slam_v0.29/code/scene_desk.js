// Architecture: Tom Dyer | Coding: ChatGPT.
// Scene renderer ONLY. Never changes bone rotations, IK, root or morphs.
import * as THREE from 'three';
const triplet = a => Array.isArray(a) && a.length === 3 && a.every(Number.isFinite);
export function parseDesk(d, trackSha256) {
  if (d?.schema !== 'performance-slam.scene-desk/1' || d.units !== 'cm' ||
      d.source !== 'author-calibrated' || !/^[a-f0-9]{64}$/.test(trackSha256) ||
      d.trackSha256 !== trackSha256 || !triplet(d.min) || !triplet(d.max))
    throw Error('Desk needs independently calibrated world bounds for this exact track');
  const size = d.max.map((v,i)=>v-d.min[i]);
  if(size[0]<60 || size[2]<20 || size[1]<1 || size[1]>15 || d.max[1]>150)
    throw Error('Invalid horizontal desktop dimensions in rig centimetres');
  return new THREE.Box3(new THREE.Vector3(...d.min), new THREE.Vector3(...d.max));
}
// Check actual posed triangles, not a guessed rest mesh or fingertips alone.
// 0.05 cm inset admits numerical surface contact, not interpenetration.
export function makeDeskAudit(box, meshes) {
  const interior=box.clone().expandByScalar(-.05);
  const v=new THREE.Vector3(), a=new THREE.Vector3(), b=new THREE.Vector3(), c=new THREE.Vector3();
  const tri=new THREE.Triangle(a,b,c);
  return () => {
    for(const mesh of meshes) {
      if(!mesh.isMesh || !mesh.geometry?.attributes?.position) continue;
      const g=mesh.geometry, pos=g.attributes.position, index=g.index;
      // World vertex cache per pose, with skinning and morphs applied by Three.
      const points=new Float64Array(pos.count*3);
      for(let j=0;j<pos.count;j++){
        mesh.getVertexPosition(j,v).applyMatrix4(mesh.matrixWorld);
        if(![v.x,v.y,v.z].every(Number.isFinite)) throw Error('Non-finite posed vertex');
        v.toArray(points,j*3);
      }
      const bounds=new THREE.Box3().setFromArray(points);
      if(!bounds.intersectsBox(interior)) continue;
      const count=index?index.count:pos.count;
      for(let i=0;i<count;i+=3){
        a.fromArray(points,(index?index.getX(i):i)*3);
        b.fromArray(points,(index?index.getX(i+1):i+1)*3);
        c.fromArray(points,(index?index.getX(i+2):i+2)*3);
        if(interior.intersectsTriangle(tri)) return mesh.name||'body mesh';
      }
    }
    return null;
  };
}
export function createDesk(box) {
  const size=box.getSize(new THREE.Vector3());
  const mesh=new THREE.Mesh(new THREE.BoxGeometry(...size.toArray()),
    new THREE.MeshStandardMaterial({color:0x8b6d50,roughness:.84,metalness:0}));
  mesh.name='Scene desktop (static)';
  mesh.position.copy(box.getCenter(new THREE.Vector3()));
  return mesh;
}
export async function trackDigest(bytes) {
  return [...new Uint8Array(await crypto.subtle.digest('SHA-256',bytes))]
    .map(b=>b.toString(16).padStart(2,'0')).join('');
}
export async function qualifyDesk({box,meshes,pose,frames,onProgress=()=>{}}) {
  const audit=makeDeskAudit(box,meshes);
  for(let i=0;i<frames;i++){
    pose(i,false);
    const hit=audit();
    if(hit) return {enabled:false,checkedFrames:i+1,reason:'Desktop intersects posed geometry',frame:i,mesh:hit};
    if(i%25===0){onProgress(i,frames); await new Promise(r=>setTimeout(r,0));}
  }
  return {enabled:true,checkedFrames:frames};
}
