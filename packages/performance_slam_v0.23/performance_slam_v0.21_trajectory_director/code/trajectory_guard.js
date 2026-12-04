// Architecture: Tom Dyer | Coding: ChatGPT.
// Independent browser verification of serialized local quaternion rates.
export function verifyTrajectory(track,rest,expected){
 const names=['Shoulder','Arm','ForeArm','Hand'],caps=expected.rateCapsDegSec;
 const policy=track.trajectoryPolicy;
 if(!policy||policy.lookAheadFrames!==expected.lookAheadFrames||JSON.stringify(policy.rateCapsDegSec)!==JSON.stringify(caps))throw Error('Missing or mismatched trajectory policy');
 const frames=track.bodyFrames;
 const q=(f,k)=>{const a=f.bones[k]||rest.get(k)?.toArray();if(!a||a.length!==4||a.some(x=>!Number.isFinite(+x))||Math.hypot(...a)<1e-10)throw Error('Invalid rotation '+k);return a.map(Number)};
 const angle=(a,b)=>2*Math.acos(Math.min(1,Math.abs(a.reduce((s,x,i)=>s+x*b[i],0))/(Math.hypot(...a)*Math.hypot(...b))))*180/Math.PI;
 const peak=[0,0,0,0];
 for(let i=0;i<frames.length;i++){
  if(track.frames[i].t!==frames[i].t||track.frames[i].bodyTime!==frames[i].t||track.frames[i].bodyAlpha!==0)throw Error('Nonfinal trajectory frame');
  if(!i)continue;
  const dt=(frames[i].t-frames[i-1].t)/1000;if(dt<=0)throw Error('Bad trajectory clock');
  for(const side of ['Left','Right'])for(let j=0;j<4;j++){
   const k='mixamorig'+side+names[j],rate=angle(q(frames[i-1],k),q(frames[i],k))/dt;
   peak[j]=Math.max(peak[j],rate);if(rate>caps[j]+.005)throw Error('Trajectory rate guard rejected '+k+' at '+frames[i].t+'ms: '+rate);
  }
 }
 return {peakDegSec:peak,rateCapsDegSec:caps,frames:frames.length};
}
