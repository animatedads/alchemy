// DOM-contract fixture, not a real-browser/visual qualification.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import vm from 'node:vm';
const root=new URL('../web/noc/',import.meta.url);
const fixture=JSON.parse(await readFile(new URL('world-noc.json',root),'utf8'));
const src=await readFile(new URL('world-noc.js',root),'utf8');
const html=await readFile(new URL('world-noc.html',root),'utf8');
class Element{
  constructor(tag='div'){this.tag=tag;this.children=[];this.attrs={};this.events={};this.dataset={};this.value='ALL';this.checked=true;this.textContent=''}
  append(...child){this.children.push(...child)}
  replaceChildren(...child){this.children=child;this.textContent=''}
  setAttribute(k,v){this.attrs[k]=v}
  removeAttribute(k){delete this.attrs[k]}
  addEventListener(k,v){this.events[k]=v}
}
const nodes=Object.fromEntries([...html.matchAll(/id="([^"]+)"/g)].map(m=>[m[1],new Element()]));
const document={
  getElementById(id){assert.ok(nodes[id],'HTML missing '+id);return nodes[id]},
  createElementNS(_ns,tag){return new Element(tag)},
  createElement(tag){return new Element(tag)},
  createTextNode(v){return {textContent:v}}
};
assert.ok(!/Date\.now\(|Date\.parse\(|joinCollector|projectionFile/.test(src));
assert.ok(!/type="file"/.test(html));
const fetch=async(path,options)=>{assert.equal(path,'./world-noc.json');assert.equal(options.cache,'no-store');return {ok:true,json:async()=>structuredClone(fixture)}};
const ctx=vm.createContext({document,fetch,console});
await vm.runInContext(src+'\nrestore()',ctx);
const allText=node=>String(node.textContent??'')+' '+(node.children??[]).map(allText).join(' ');
assert.match(nodes.notice.textContent,/QUALIFICATION FIXTURE/);
assert.equal(nodes.centres.children.length,4);
assert.match(allText(nodes.cards),/UNAVAILABLE/);
assert.match(allText(nodes.centres),/UNKNOWN/);
nodes.centres.children[0].events.click();
assert.match(allText(nodes.cards),/SELECTED QUEUE DEPTH +7/);
assert.match(allText(nodes.details),/LATEST_REPORTED_SAMPLES_NOT_ATOMIC/);
assert.match(nodes.historyStatus.textContent,/2 observed points/);
nodes.centres.children[1].events.click();
assert.match(allText(nodes.cards),/SELECTED QUEUE DEPTH +UNAVAILABLE/);
nodes.provider.value='Google';
nodes.provider.events.change();
assert.equal(nodes.centres.children.length,2);
assert.match(allText(nodes.cards),/SELECTED QUEUE DEPTH +UNAVAILABLE/);
assert.throws(()=>vm.runInContext("validateProjection({schema:'wire3d.world-noc/0.3',evidence:'OBSERVED_INSTRUMENTATION',centres:[],links:[]})",ctx),/Expected native qualification fixture/);
console.log('PASS fixture-only renderer DOM contract: filters, native gauges, time-series, no client importer or clock');
