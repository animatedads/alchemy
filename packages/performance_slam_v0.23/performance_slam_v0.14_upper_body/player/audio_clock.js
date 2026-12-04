// Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
// The context clock is estimated at the output device, not at the render queue.
// Physical speaker/display skew still needs the flash/click measurement.
export class AudioClock {
  constructor(context) {
    this.context=context;this.buffer=null;this.node=null;
    this.offset=0;this.anchor=0;this.playing=false;this.lastOutput=0;
    this.method='not started';
  }
  async load(url) {
    const r=await fetch(url);if(!r.ok)throw Error('audio unavailable');
    this.buffer=await this.context.decodeAudioData(await r.arrayBuffer());
  }
  get duration(){return this.buffer?.duration??0}
  outputTime(){
    const c=this.context,stamp=c.getOutputTimestamp?.();
    let estimate;
    if(stamp&&stamp.performanceTime>0&&Number.isFinite(stamp.contextTime)){
      estimate=stamp.contextTime+(performance.now()-stamp.performanceTime)/1000;
      this.method='Web Audio output timestamp';
    } else {
      estimate=c.currentTime-(c.baseLatency||0)-(c.outputLatency||0);
      this.method='estimated output latency fallback';
    }
    this.lastOutput=Math.max(this.lastOutput,Math.max(0,Math.min(c.currentTime,estimate)));
    return this.lastOutput;
  }
  get time(){
    if(!this.playing)return this.offset;
    return Math.min(this.duration,Math.max(this.offset,this.offset+this.outputTime()-this.anchor));
  }
  async play(){
    if(this.playing)return;
    if(!this.buffer)throw Error('Audio buffer not loaded');
    await this.context.resume();
    if(this.offset>=this.duration)this.offset=0;
    this.node=this.context.createBufferSource();this.node.buffer=this.buffer;
    this.node.connect(this.context.destination);
    this.anchor=this.context.currentTime+.08;
    this.node.start(this.anchor,this.offset);this.playing=true;
  }
  pause(){
    if(!this.playing)return;
    this.offset=this.time;this.playing=false;
    if(this.node){try{this.node.stop()}catch{}this.node.disconnect();this.node=null}
  }
  seek(seconds){this.pause();this.offset=Math.max(0,Math.min(this.duration,seconds))}
  finish(){
    if(this.playing&&this.time>=this.duration){this.pause();this.offset=this.duration;return true}
    return false;
  }
}
export function motionTime(audioMs,leadMs,deviceOffsetMs,lastMs){
  return Math.max(0,Math.min(lastMs,audioMs+leadMs+deviceOffsetMs));
}
// Prepared performance synchronisation only. Live TTS is not implemented.
export function readProfile(storage,key){
  try{
    const x=JSON.parse(storage.getItem(key));
    if(x&&Number.isFinite(x.leadMs)&&Math.abs(x.leadMs)<=200&&Number.isFinite(x.deviceOffsetMs)&&Math.abs(x.deviceOffsetMs)<=500)return x;
  }catch{}
  return {leadMs:45,deviceOffsetMs:0,measured:false,recordedAt:null};
}
