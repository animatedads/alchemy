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
  }
  start(){this.status('Connecting…','connecting');}
  bind(comms, kinds){
    this.disposers.push(comms.onState(event=>{
      if(event.type==='connected'){this.connected=true;this.snapshotReceived=false;this.status('Transport connected','transport');}
      else if(event.type==='closed')this.noteClosed();
      else if(event.type==='sequence-gap'||event.type==='inbound-handler-error'){
        this.snapshotReceived=false;this.status('Resynchronising…','sync');
      }
    }));
    this.disposers.push(comms.onAny((payload,envelope)=>{
      if(envelope.kind===kinds.UI_RENDER_PROFILE)this.profileAccepted=true;
      if(envelope.kind===kinds.UI_VIEW_SNAPSHOT)this.snapshotReceived=true;
      if([kinds.UI_RENDER_PROFILE,kinds.UI_DEFINITION_MANIFEST,kinds.UI_DEFINITION,kinds.UI_VIEW_SNAPSHOT,kinds.UI_VIEW_PATCH,kinds.UI_JOURNEY_PLAN].includes(envelope.kind))this.refresh();
    }));
  }
  refresh(){
    if(!this.connected)return;
    if(!this.profileAccepted){this.status('Transport connected','transport');return;}
    const r=this.runtime;
    if(!this.snapshotReceived||!r||r.waitingForResync||r.actionsBlockedByAuthority||r.pendingSnapshot||r.pendingPatches?.length||!r.hasActiveManifest||!r.viewRef||!Number.isSafeInteger(r.revision)){
      this.status('Synchronising…','sync');return;
    }
    this.composition?.apply();
    const shell=this.mount?.querySelector?.('[data-wire-definition="WUIB_SHELL@1"]');
    if(!this.composition?.stateId||!shell||Number(shell.dataset.wireCompositionMatchCount)<=0||!Number.isFinite(Number(shell.dataset.wireCompositionMatchCount))){
      this.status('View composition incomplete','sync');return;
    }
    this.status('View ready','ready');
  }
  noteClosed(){this.connected=false;this.profileAccepted=false;this.snapshotReceived=false;this.status('Disconnected','closed');}
  stop(){for(const dispose of this.disposers.splice(0))dispose?.();this.noteClosed();}
}
