/* Local fixture presentation only; never resolves times, identities, media
 * or associations. All displayed evidence and scene matrices come from ooRexx. */
import {Wire3DRenderer} from './wire3d.js';
const $=id=>document.getElementById(id);
const fieldLabels=[
 ['recordId','Record'],['dateExpression','Civil date'],['timeResolution','Time resolution'],
 ['timeAuthority','Time authority'],['coordinates','Coordinate authority'],
 ['sourceIntegrity','Source integrity'],['spatialPrecision','Spatial precision'],
 ['temporalPrecision','Temporal precision'],['identityStatus','Identification'],
 ['mediaType','Media type'],['evidenceRef','Evidence reference'],['mediaSpan','Frame / sample interval'],
 ['automation','Automation evidence'],['methodStatus','Method qualification'],
 ['reviewState','Review state'],['contradictionStatus','Contradictions'],['reproducibility','Reproducibility']
];
const create=(tag,value)=>{const e=document.createElement(tag);e.textContent=value;return e};
async function start(){
 const response=await fetch('./scene.json',{cache:'no-store'});if(!response.ok)throw Error('Fixture unavailable');
 const p=await response.json();
 if(p.schema!=='poi.synthetic-workbench/0.3'||p.evidence!=='SYNTHETIC_FIXTURE')throw Error('Only synthetic workbench snapshots accepted');
 const scene=p.scene,rows=p.inspection;
 const renderer=new Wire3DRenderer($('scene'),$('renderInfo'),null,null,$('nav'));
 renderer.setScene(scene);
 const buttons=new Map();
 function select(id){
  const row=rows.find(r=>r.recordId===id);if(!row)return;
  $('selectedTitle').textContent=row.placeLabel;
  const facts=fieldLabels.map(([key,label])=>{const div=document.createElement('div');div.append(create('dt',label),create('dd',String(row[key]??'NOT_AVAILABLE')));return div});
  $('facts').replaceChildren(...facts);
  for(const [k,b] of buttons)b.setAttribute('aria-pressed',String(k===id));
  renderer.selectById(id);
 }
 for(const r of rows){
  const b=document.createElement('button');b.dataset.record=r.recordId;
  b.append(create('span',r.dateExpression),create('strong',r.placeLabel));
  b.addEventListener('click',()=>select(r.recordId));buttons.set(r.recordId,b);$('markers').append(b);
  const card=document.createElement('article');card.append(create('strong',r.mediaType+' · '+r.placeLabel),create('small',r.evidenceRef+' / '+r.mediaSpan));$('media').append(card);
 }
 $('scene').addEventListener('wire3d-select',e=>select(e.detail.id));
 // Native renderer intercepts Tab globally; keep keyboard focus navigation in this UI.
 document.addEventListener('keydown',e=>{if(e.key==='Tab')e.stopPropagation()});
 $('toggleLibrary').addEventListener('click',()=>{const panel=$('library');panel.hidden=!panel.hidden;$('toggleLibrary').setAttribute('aria-expanded',String(!panel.hidden));$('toggleLibrary').textContent=panel.hidden?'Show media library':'Hide media library'});
 if(rows.length)select(rows[0].recordId);
 document.body.dataset.ready='true';
}
start().catch(e=>{$('error').textContent=e.message;document.body.dataset.ready='error'});
