// Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2).
// Software WebGL qualification: render exactly the ooRexx-selected track.
const fs=require('fs'),crypto=require('crypto'),assert=require('assert'),{chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const root=process.argv[2],track=JSON.parse(fs.readFileSync(root+'/player/body_motion.json')),spec=JSON.parse(fs.readFileSync(root+'/spec.json'));const data=new Map();
for(const c of spec.clips){for(const line of fs.readFileSync(c.raw,'utf8').trim().split('\n')){const r=JSON.parse(line);data.set(r.t,r);}}
const vsub=(a,b)=>a.map((x,i)=>x-b[i]),norm=a=>{let n=Math.hypot(...a);return a.map(x=>x/n)},dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
(async()=>{const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||'/tmp/chromium',headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader']});
try{const p=await browser.newPage({viewport:{width:640,height:360}}),errors=[];p.on('pageerror',e=>errors.push(e.message));
await p.goto('http://127.0.0.1:8765/?capture=1');await p.waitForFunction(()=>window.bodyPerformer,{},{timeout:30000});
const info=await p.evaluate(()=>({rig:bodyPerformer.inspection(),n:bodyPerformer.frameCount}));assert.equal(info.n,track.frames.length);assert.equal(info.rig.mount.parent,'mixamorigHead');assert.equal(info.rig.morphs.length,52);
let firstHead=null,maxHeadDelta=0,minHeadDot=1,minShoulderDot=1,minDirectionDot=1,minLength=Infinity,maxLength=0,checked=0;const hashes=new Set(),rows=[];
for(let i=0;i<track.frames.length;i++){const r=await p.evaluate(i=>bodyPerformer.renderFrame(i),i),f=track.frames[i],s=r.state;
 if(firstHead===null)firstHead=s.head;maxHeadDelta=Math.max(maxHeadDelta,Math.hypot(...vsub(s.head,firstHead)));
 minHeadDot=Math.min(minHeadDot,Math.abs(dot(norm(s.headWorldQ),norm(f.headWorldQ))));assert(Math.abs(dot(norm(s.headWorldQ),norm(f.headWorldQ)))>.999999);
 assert(Math.abs(s.mouth-f.w[track.names.indexOf('jawOpen')])<1e-6);
 if(i%2===0){const pose=data.get(f.sourceMs).pose.world;const source=vsub(pose[11].slice(0,3),pose[12].slice(0,3));source[1]*=-1;source[2]*=-1;const dest=vsub(s.armPoints.Left[0],s.armPoints.Right[0]);let sd=dot(norm(source),norm(dest));minShoulderDot=Math.min(minShoulderDot,sd);assert(sd>.99999);for(const side of ['Left','Right']){const n=side==='Left'?11:12,p=s.armPoints[side];for(let k=0;k<2;k++){const src=vsub(pose[n+2*k+2].slice(0,3),pose[n+2*k].slice(0,3));src[1]*=-1;src[2]*=-1;const dst=vsub(p[k+1],p[k]);const v=dot(norm(src),norm(dst));minDirectionDot=Math.min(minDirectionDot,v);checked++;let l=Math.hypot(...dst);minLength=Math.min(minLength,l);maxLength=Math.max(maxLength,l);assert(v>.99999);assert(l>27&&l<29);}}}
 const image=Buffer.from(r.image,'base64');hashes.add(crypto.createHash('sha256').update(image).digest('hex'));fs.writeFileSync(root+'/render/frame'+String(i).padStart(4,'0')+'.jpg',image);rows.push(s);
 if(i%50===0)console.log('Rendered',i,'/',track.frames.length);
}
assert(maxHeadDelta>1);assert.equal(errors.length,0);assert(hashes.size>100);
const report={framesRendered:track.frames.length,bodyNativeFrames:track.bodyFrames.length,armBoneDirectionsCrosschecked:checked,minimumDirectionDot:minDirectionDot,minBoneLengthCm:minLength,maxBoneLengthCm:maxLength,maximumHeadAnchorMotionCm:maxHeadDelta,minimumHeadQuaternionDot:minHeadDot,minimumShoulderDirectionDot:minShoulderDot,uniqueFrameImages:hashes.size,faceChannels:track.names.length,skin:info.rig.skin,headShell:info.rig.headShell,headMount:info.rig.mount,softwareWebGL:true,handObservedSides:track.handObservedSides,handHeldSides:track.handHeldSides,handBindSides:track.handBindSides,handBridgedSides:track.handBridgedSides,handCoarseSides:track.handCoarseSides,errors};
fs.writeFileSync(root+'/render_states.json',JSON.stringify(rows));
fs.writeFileSync(root+'/render_report.json',JSON.stringify(report,null,2));console.log(report);
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exitCode=1});
