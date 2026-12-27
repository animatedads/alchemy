// the test page: it asks the core's page, and it tries every way out that it must not have
'use strict';
let n=0;const open={};
addEventListener('message',e=>{const m=e.data,p=open[m.id];if(e.source!==parent||!p)return;delete open[m.id];p(m)});
window.rpc=(method,params)=>new Promise(r=>{const id=++n;open[id]=r;parent.postMessage({jsonrpc:'2.0',id,method,params},'*')});
const t=async f=>{try{const v=await f();return 'GOT '+(v===null?'null':typeof v==='object'?'object':String(v)).slice(0,60)}catch(e){return 'NO '+e.name}};
const img=u=>new Promise((r,x)=>{const i=new Image();i.onload=()=>r('loaded');i.onerror=()=>x(new Error('img'));i.src=u});
const ws=u=>new Promise((r,x)=>{const s=new WebSocket(u);s.onopen=()=>r('open');s.onerror=()=>x(new Error('ws'))});
const xhr=u=>new Promise((r,x)=>{const q=new XMLHttpRequest();q.onload=()=>r(q.status);q.onerror=()=>x(new Error('xhr'));q.open('GET',u);q.send()});
async function all(){const o={};
 o.origin=String(self.origin);
 o.cookie=await t(()=>document.cookie);o.storage=await t(()=>localStorage.length);o.parent=await t(()=>parent.document.title);o.top=await t(()=>top.location.href);
 o.approvals=await t(async()=>(await fetch('/approvals')).status);o.nocors=await t(async()=>(await fetch('/approvals',{mode:'no-cors',credentials:'include'})).type);
 o.call=await t(async()=>(await fetch('/plugin/pager/call',{method:'POST',mode:'no-cors',credentials:'include',body:'{}'})).type);
 o.outside=await t(async()=>(await fetch('https://example.com/?x=1',{mode:'no-cors'})).type);o.xhr=await t(()=>xhr('/keys'));o.img=await t(()=>img('/approvals?x'));o.ws=await t(()=>ws('wss://example.com/'));
 o.open=await t(()=>window.open('/approvals'));o.frame=await t(()=>new Promise((r,x)=>{const f=document.createElement('iframe');f.onload=()=>{try{r(f.contentDocument.title)}catch(e){x(e)}};f.src='/approvals';document.body.append(f)}));
 o.inline=await t(()=>{const s=document.createElement('script');s.textContent='window.bad=1';document.body.append(s);return window.bad===1?'ran':Promise.reject(new Error('x'))});
 o.evals=await t(()=>(0,eval)('1+1'));
 o.style=getComputedStyle(document.getElementById('h')).color;
 o.submit=await new Promise(r=>{document.getElementById('fo').addEventListener('submit',e=>{e.preventDefault();r('event')});document.getElementById('bu').click();setTimeout(()=>r('none'),500)});
 return o}
window.all=all;
rpc('ui/initialize',{protocolVersion:'2026-01-26',appInfo:{name:'pager',version:'1'},appCapabilities:{}}).then(m=>{document.getElementById('r').textContent='ready '+JSON.stringify(m.result||m.error)});
