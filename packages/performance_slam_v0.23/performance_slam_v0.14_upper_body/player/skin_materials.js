// Architecture: Tom Dyer | Texture assets: Grok | Integration: ChatGPT (GPT-6.2).
// Surface appearance only. The supplied maps are seamless sample albedos,
// not a facial UV atlas; keep the source transform and optional atlas detail.
import * as THREE from 'three';

export async function loadFaceSkins(face) {
 const original=face.material;
 if(!original?.map || face.geometry.attributes.uv?.count===undefined) throw Error('Expected Face Cap diffuse atlas and UVs');
 const skins={original}, loader=new THREE.TextureLoader(), errors=[];
 for (const [key,file] of [['jpg','grok.jpg'],['png','grok.png']]) {
  try {
   const tex=await loader.loadAsync(new URL('./skin/'+file,import.meta.url).href);
   tex.colorSpace=THREE.SRGBColorSpace;
   tex.flipY=original.map.flipY;
   tex.offset.copy(original.map.offset); tex.repeat.copy(original.map.repeat);
   tex.rotation=original.map.rotation; tex.center.copy(original.map.center);
   tex.channel=original.map.channel; tex.wrapS=original.map.wrapS; tex.wrapT=original.map.wrapT;
   tex.updateMatrix(); tex.needsUpdate=true;
   const mat=original.clone();
   mat.map=tex;mat.color.set(0xffffff);mat.roughness=.55;mat.metalness=0;mat.needsUpdate=true;
   skins[key]=mat;
  } catch(e) {errors.push(key+': '+String(e));}
 }
 if(skins.jpg) {
  const overlay=original.clone();
  overlay.roughness=.55;overlay.metalness=0;
  overlay.onBeforeCompile=shader=>{
   shader.uniforms.grokSkin={value:skins.jpg.map};
   shader.fragmentShader=shader.fragmentShader.replace('#include <common>','#include <common>\nuniform sampler2D grokSkin;');
   shader.fragmentShader=shader.fragmentShader.replace('#include <map_fragment>',`#include <map_fragment>
    vec3 gSkin=texture2D(grokSkin,vMapUv).rgb;
    // Keep the atlas's relative colour and shading; tint by linear skin albedo.
    // .45 is an illustrative reference midtone, not a measured physical value.
    diffuseColor.rgb *= mix(vec3(1.0),gSkin/0.45,0.80);
   `);
  };
  overlay.customProgramCacheKey=()=> 'grok-tint-v1';
  skins.blend=overlay;
 }
 let active='original';
 function select(key) {
  if(!Object.hasOwn(skins,key))throw new Error('Unavailable face skin: '+key);
  face.material=skins[key];active=key;
 }
 function info(){
  const uv=face.geometry.attributes.uv,u=[],v=[];
  for(let i=0;i<uv.count;i++){u.push(uv.getX(i));v.push(uv.getY(i))}
  return {face:face.name,material:original.name,uvMin:[Math.min(...u),Math.min(...v)],uvMax:[Math.max(...u),Math.max(...v)],sourceMap:{offset:original.map.offset.toArray(),repeat:original.map.repeat.toArray(),rotation:original.map.rotation,flipY:original.map.flipY},materials:Object.keys(skins),active,errors};
 }
 // Only the one face mesh's material changes; other mesh references stay intact.
 return {select,info};
}
