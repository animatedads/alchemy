// Architecture: Tom Dyer | Coding: ChatGPT. Director cut-plan interpreter only.
export function makeDirector(plan,duration,camera){
 if(plan.schema!=='performance-slam.director/1'||+plan.materialDurationMs!==duration||!plan.forPurpose||!plan.cutPlan?.length)throw Error('Invalid Director plan');
 let end=0;
 for(const shot of plan.cutPlan){
  if(shot.startMs!==end||shot.endMs<=shot.startMs||shot.startMs%40!==0||shot.transition!=='cut'||!shot.purpose)throw Error('Invalid cut timeline');
  for(const v of [shot.camera.position,shot.camera.target])if(v.length!==3||v.some(x=>!Number.isFinite(x)))throw Error('Invalid camera');
  if(!Number.isFinite(shot.camera.fov)||shot.camera.fov<10||shot.camera.fov>90)throw Error('Invalid camera FOV');
  end=shot.endMs;
 }
 if(end!==duration)throw Error('Incomplete cut plan');
 return t=>{
  const shot=plan.cutPlan.find(s=>t>=s.startMs&&t<s.endMs);if(!shot)throw Error('No shot at '+t);
  camera.position.fromArray(shot.camera.position);camera.fov=shot.camera.fov;camera.lookAt(...shot.camera.target);camera.updateProjectionMatrix();camera.updateMatrixWorld(true);
  return shot.shotId;
 };
}
