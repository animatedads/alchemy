// Apply an exact, narrow overlay to the frozen v0.23 player.
import {readFileSync,writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
const file=process.argv[2];
let src=readFileSync(file,'utf8');
const sha=createHash('sha256').update(src).digest('hex');
if(sha!=='a0506ebc29a277728880461b724f4409d8cbb103821bd43b2465da4bf8d20edc')throw Error('Not the frozen v0.23 body_player.js');
function replace(a,b){
 if(src.split(a).length!==2)throw Error('Overlay anchor is not unique: '+a);
 src=src.replace(a,b);
}
replace("import {makeDirector} from './director_camera.js';","import {makeDirector} from './director_camera.js';\nimport {attachPhoebeHair} from './phoebe_hair.js';\nimport {installHairCapture} from './hair_capture.js';");
replace("const faceBox=new THREE.Box3().setFromObject(actor);","const faceBox=new THREE.Box3().setFromObject(actor);\nconst neutralHeadWorldQ=head.getWorldQuaternion(new THREE.Quaternion());");
replace(" const auditBefore=profile==='an'&&params.get('audit')==='before';"," const hair=profile==='ph'&&params.get('hair')!=='none'?await attachPhoebeHair(actor,face):null;\n const auditBefore=profile==='an'&&params.get('audit')==='before';");
replace(" at(0);\n if(!capture){"," if(capture)installHairCapture(window.bodyPerformer,{hair,actor,face,head,body,camera,renderer,render,at,neutralHeadWorldQ});\n at(0);\n if(!capture){");
writeFileSync(file,src);
