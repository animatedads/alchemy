// dev judge: print a JSON token list (type and value, no positions) of a JS file, or ERROR
const acorn = require('/opt/node-tools/node_modules/acorn');
const fs = require('fs');
const src = fs.readFileSync(process.argv[2], 'utf8');
try {
  const toks = [];
  for (const t of acorn.tokenizer(src, {ecmaVersion: 'latest', sourceType: 'module', allowHashBang: true})) {
    toks.push([t.type.label, t.value === undefined ? null : String(t.value)]);
  }
  process.stdout.write(JSON.stringify(toks));
} catch (e) {
  try {
    const toks = [];
    for (const t of acorn.tokenizer(src, {ecmaVersion: 'latest', sourceType: 'script', allowHashBang: true})) toks.push([t.type.label, t.value === undefined ? null : String(t.value)]);
    process.stdout.write(JSON.stringify(toks));
  } catch (e2) { process.stdout.write('ERROR ' + e2.message); }
}
