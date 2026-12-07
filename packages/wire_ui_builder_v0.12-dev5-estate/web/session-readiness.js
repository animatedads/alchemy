export const BUILDER_DEFINITION_CACHE_PREFIX='alchemy.wireui.builder.definition.v4';
// A version string is not authority: dev7's colliding resource branch lacks
// the committed-view manifest and workspace-action safeguards in dev6.
export function requireBuilderRuntime(runtime,renderer) {
  if (!runtime || typeof runtime.hasActiveManifest !== 'boolean' ||
      typeof runtime.actionsBlockedByAuthority !== 'boolean' ||
      !(runtime.semanticInstances instanceof Map) ||
      typeof renderer?.actionSink !== 'function' ||
      typeof renderer?.setActionSink !== 'function') {
    throw new Error('BUILDER_RUNTIME_AUTHORITY_REQUIRED: use the authority-qualified Wire renderer runtime');
  }
}
export function bindBuilderActionGate(renderer,readiness) {
  const runtimeSink=renderer.actionSink;
  renderer.setActionSink(action=>{
    if(!readiness.canEmit())return;
    return runtimeSink(action);
  });
  // Decorated Builder controls must use the same renderer action path so that
  // revision, instance and authoritative workspace context are assembled there.
  return (action,{instanceId,detail={}}={})=>renderer.actionSink({instanceId,action,detail});
}

// Observe the estate runtime after its ordered message handlers have completed.
// DOM mutations alone are never proof of an authoritative committed view.
export class BuilderSessionReadiness {
  constructor({status, mount, runtime, composition}={}) {
    if(typeof status!=='function') throw new TypeError('status callback is required');
    Object.assign(this,{status,mount,runtime,composition});
    this.connected=false;
    this.profileAccepted=false;
    this.snapshotReceived=false;
    this.disposers=[];
    this.ready=false;
  }
  start(){this.status('Connecting…','connecting');}
  bind(comms, kinds){
    this.disposers.push(comms.onState(event=>{
      if(event.type==='connected'){this.connected=true;this.ready=false;this.profileAccepted=false;this.snapshotReceived=false;this.status('Transport connected','transport');}
      else if(event.type==='closed')this.noteClosed();
      else if(event.type==='sequence-gap'||event.type==='sequence-overflow'||event.type==='inbound-handler-error'){
        this.ready=false;this.snapshotReceived=false;this.status('Resynchronising…','sync');
      }
    }));
    this.disposers.push(comms.onAny((payload,envelope)=>{
      if(envelope.kind===kinds.UI_RENDER_PROFILE)this.profileAccepted=true;
      if(envelope.kind===kinds.UI_VIEW_SNAPSHOT)this.snapshotReceived=true;
      if([kinds.UI_RENDER_PROFILE,kinds.UI_DEFINITION_MANIFEST,kinds.UI_DEFINITION,kinds.UI_VIEW_SNAPSHOT,kinds.UI_VIEW_PATCH,kinds.UI_JOURNEY_PLAN].includes(envelope.kind))this.refresh();
    }));
  }
  committedPerspective(){
    const state=this.composition?.stateId;
    if(!state)return false;
    const shell=[...(this.runtime?.semanticInstances?.values()??[])].find(i=>i.definitionId==='WUIB_SHELL');
    return shell?.slots?.ariaLabel==='Builder Studio: '+state;
  }
  canEmit(){
    const r=this.runtime;
    return this.ready&&this.connected&&this.snapshotReceived&&this.committedPerspective()&&r?.hasActiveManifest===true&&r?.actionsBlockedByAuthority===false&&!r.waitingForResync&&!r.pendingSnapshot&&!r.pendingPatches?.length&&!!r.viewRef&&Number.isSafeInteger(r.revision);
  }
  refresh(){
    this.ready=false;
    if(!this.connected)return;
    if(!this.profileAccepted){this.status('Transport connected','transport');return;}
    const r=this.runtime;
    if(!this.snapshotReceived||!r||r.waitingForResync||r.actionsBlockedByAuthority||r.pendingSnapshot||r.pendingPatches?.length||!r.hasActiveManifest||!r.viewRef||!Number.isSafeInteger(r.revision)){
      this.status('Synchronising…','sync');return;
    }
    this.composition?.apply();
    const shell=this.mount?.querySelector?.('[data-wire-definition="WUIB_SHELL@1"]');
    if(!this.committedPerspective()||!shell||Number(shell.dataset.wireCompositionMatchCount)<=0||!Number.isFinite(Number(shell.dataset.wireCompositionMatchCount))){
      this.status('View composition incomplete','sync');return;
    }
    this.ready=true;this.status('View ready','ready');
  }
  noteClosed(){this.ready=false;this.connected=false;this.profileAccepted=false;this.snapshotReceived=false;this.status('Disconnected','closed');}
  stop(){for(const dispose of this.disposers.splice(0))dispose?.();this.noteClosed();}
}
