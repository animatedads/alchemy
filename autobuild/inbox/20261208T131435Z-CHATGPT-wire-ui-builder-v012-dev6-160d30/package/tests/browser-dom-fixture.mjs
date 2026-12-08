// Minimal DOM contract for executing the shared BrowserRenderer without a browser
// binary. Layout, CSS, MutationObserver and real event propagation are NOT tested.
export class FixtureNode {
  constructor(tag,document){this.tagName=tag.toUpperCase();this.ownerDocument=document;this.children=[];this.attributes=new Map();this.listeners=new Map();this.textContent='';this.value='';this.hidden=false;this.disabled=false;this.className='';this.parentElement=null;this.parent=null;}
  setAttribute(n,v){this.attributes.set(n,String(v));if(n==='value')this.value=String(v);}
  removeAttribute(n){this.attributes.delete(n);}
  addEventListener(n,h){this.listeners.set(n,h);}
  appendChild(c){c.remove();c.parent=c.parentElement=this;this.children.push(c);}
  insertBefore(c,b){c.remove();c.parent=c.parentElement=this;const i=this.children.indexOf(b);if(i<0)this.children.push(c);else this.children.splice(i,0,c);}
  replaceChildren(...cs){for(const c of this.children)c.parent=c.parentElement=null;this.children=[];for(const c of cs)this.appendChild(c);}
  remove(){if(!this.parent)return;this.parent.children=this.parent.children.filter(c=>c!==this);this.parent=this.parentElement=null;}
}
export class FixtureDocument {createElement(tag){return new FixtureNode(tag,this);}}
