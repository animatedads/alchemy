// Apply renderer-only extension; no source tracks or motion logic edited.
import {readFileSync,writeFileSync} from 'node:fs';
const file=process.argv[2];
let src=readFileSync(file,'utf8');
function replace(a,b){
 if(src.split(a).length!==2)throw Error('Overlay anchor not unique: '+a);
 src=src.replace(a,b);
}
replace("import {makeDirector} from './director_camera.js';",
 "import {makeDirector} from './director_camera.js';\nimport {parseDesk,createDesk,trackDigest,qualifyDesk} from './scene_desk.js';");
replace("const track=await fetch('./'+(profile==='ph'&&params.get('trial')==='before'?'ph_before':profile)+'.json').then(r=>{if(!r.ok)throw Error('Profile motion unavailable');return r.json()});",
 "const trackBytes=await fetch('./'+(profile==='ph'&&params.get('trial')==='before'?'ph_before':profile)+'.json').then(r=>{if(!r.ok)throw Error('Profile motion unavailable');return r.arrayBuffer()});\n const track=JSON.parse(new TextDecoder().decode(trackBytes));");
replace(" at(0);\n if(!capture){",` // Optional independently authored static world context, scoped to exact track.
 let deskInspection={enabled:false,checkedFrames:0,reason:'Desk not requested'};
 if(params.get('desk')==='1'){
  try{
   if(auditBefore)throw Error('Desktop unavailable for unsafe diagnostic playback');
   const d=await fetch('./scene_desk.json').then(r=>{if(!r.ok)throw Error('No calibrated desk manifest');return r.json()});
   const bounds=parseDesk(d,await trackDigest(trackBytes));
   const meshes=[];body.traverse(o=>{if(o.isMesh)meshes.push(o)});
   deskInspection=await qualifyDesk({box:bounds,meshes,pose:at,frames:track.frames.length,
    onProgress:(i,n)=>{document.getElementById('status').textContent='Checking desktop geometry '+i+'/'+n}});
   if(deskInspection.enabled)scene.add(createDesk(bounds));
  }catch(e){deskInspection={enabled:false,checkedFrames:0,reason:String(e.message)};}
 }
 window.bodyPerformer.deskInspection=()=>({...deskInspection});
 at(0);
 if(params.get('desk')==='1'){
  const deskStatus=document.createElement('div');deskStatus.textContent=deskInspection.enabled?'Calibrated desktop: geometry qualified':'Desktop disabled: '+deskInspection.reason;
  deskStatus.style='position:fixed;top:4px;right:6px;color:white;background:#202e36;padding:4px;font:12px sans-serif';document.body.append(deskStatus);
 }
 if(!capture){`);
writeFileSync(file,src);
