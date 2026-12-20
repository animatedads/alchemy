// Runs the accepted browser adapter and renderer against native ooRexx output.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const root = process.env.WIRE_JS_ROOT ||
  resolve(process.env.ALCHEMY_REPO_ROOT, 'packages/alchemy_wire_ui_js_v0.4-dev4');
const { adaptServerDefinition, adaptServerSnapshot, adaptServerPatch } =
  await import(pathToFileURL(resolve(root, 'src/server-semantic-adapter.js')));
const { BrowserRenderer } =
  await import(pathToFileURL(resolve(root, 'src/wire-ui/browser-renderer.js')));
const read = async name => JSON.parse(await readFile(resolve(process.env.WIRE_TEST_DIR, name), 'utf8'));

// Minimal DOM fixture. This exercises the actual Wire renderer and event
// wiring, without claiming a visual browser acceptance test.
class Element {
  constructor(tag, doc) {
    this.tag = tag; this.ownerDocument = doc; this.children = [];
    this.listeners = {}; this.attributes = {}; this.textContent = '';
  }
  setAttribute(k, v) { this.attributes[k] = v; }
  removeAttribute(k) { delete this.attributes[k]; }
  addEventListener(k, fn) { this.listeners[k] = fn; }
  appendChild(node) { node.remove(); this.children.push(node); node.parent = this; }
  replaceChildren(...nodes) {
    for (const child of [...this.children]) child.remove();
    for (const node of nodes) this.appendChild(node);
  }
  remove() {
    if (this.parent) {
      const i = this.parent.children.indexOf(this);
      if (i >= 0) this.parent.children.splice(i, 1);
      this.parent = null;
    }
  }
}
const document = { createElement(tag) { return new Element(tag, this); } };
const definitions = new Map();
for (const raw of await read('definitions.json')) {
  const d = adaptServerDefinition(raw);
  definitions.set(d.id + '@' + d.version, d);
}
const renderer = new BrowserRenderer({
  document, mount: document.createElement('main'),
  definitions: { get(id, version) { return definitions.get(id + '@' + version); } }
});
const snapshot = adaptServerSnapshot(await read('snapshot.json'));
for (const instance of snapshot.instances) renderer.createInstance(instance);
renderer.setRoot(snapshot.rootInstanceId);
const list = renderer.instances.get('list').root;
assert.equal(list.children.length, 2);
let action;
renderer.setActionSink(value => { action = value; });
list.listeners.click({ target: list.children[0] });
assert.equal(action.action, 'NOTNOTES.SELECT_DOCUMENT');
assert.equal(action.detail.key, 'PR-1');
const patch = adaptServerPatch(await read('selection.json'));
assert.equal(patch.previousRevision, snapshot.revision);
for (const op of patch.operations) {
  assert.equal(op.op, 'SET_SLOT');
  renderer.setSlot(op.instanceId, op.slot, op.value);
}
assert.match(renderer.instances.get('detail').root.textContent, /PR-1/);
console.log('NOTNOTES_WIRE_BROWSER_RENDERER_PASS');
