// Smoke-test the SPA binary loader with a minimal DOM mock.
// Extracts VM_RANGES / hex / loadVM / exportBin from the generated SPA and
// drives them with the real unicode_vm.bin, then asserts the decoded metadata.
const fs = require('fs');
const path = require('path');

const here = __dirname;
const root = path.join(here, '..');
const html = fs.readFileSync(path.join(root, 'spa', 'sliderule.html'), 'utf8');
const js = html.match(/<script>([\s\S]*?)<\/script>/)[1];
const start = js.indexOf('const VM_RANGES =');
const end = js.indexOf('// --- Asset + input wiring');
if (start < 0 || end < 0) throw new Error('VM loader block not found in SPA');
const loaderSrc = js.slice(start, end);

const elements = {};
for (const id of ['status', 'vm-meta', 'vm-grid', 'vm-tables', 'vm-panel']) {
  elements[id] = { textContent: '', innerHTML: '', style: {}, cells: 0,
                   appendChild() { this.cells++; } };
}
let statusText = '';
const ctx = {
  el: (id) => elements[id],
  status: (msg) => { statusText = msg; },
  document: { createElement: () => ({ className: '', style: {}, title: '' }) },
  Uint8Array, DataView, Array, Number, Math,
};
const fn = new Function(...Object.keys(ctx), loaderSrc + '\nreturn { loadVM, exportBin, VM_RANGES };');
const { loadVM, VM_RANGES } = fn(...Object.values(ctx));

const bin = fs.readFileSync(path.join(root, 'out', 'unicode_vm.bin'));
loadVM(bin.buffer.slice(bin.byteOffset, bin.byteOffset + bin.byteLength));

const meta = elements['vm-meta'].textContent;
const tables = elements['vm-tables'].innerHTML;
const checks = [
  [meta.includes('ELF class 2'), 'ELF class 2'],
  [meta.includes('entry 0x0300'), 'entry 0x0300'],
  [meta.includes('machine 0x0 (EM_NONE, data-only)'), 'EM_NONE data-only'],
  [meta.includes('PT_LOAD type=1 flags=7 size=8192'), 'PT_LOAD RWX 8192'],
  [meta.includes('triangulation [Head|TailA,TailB] = 8|8,4'), 'triangulation descriptor'],
  [meta.includes('gcd(60,63)=3 -> 21 slots') && meta.includes('gcd(60,127)=1 -> 127 slots'), 'mask/gcd docs'],
  [(tables.match(/vm-ok/g) || []).length === 4, 'four OK codepoint tables'],
  [!tables.includes('MISMATCH'), 'no table mismatch'],
  [elements['vm-grid'].cells === 256, '256 parity cells rendered'],
  [statusText.includes('parity frame OK'), 'parity frame OK'],
  [elements['vm-panel'].style.display === 'block', 'panel visible'],
  [VM_RANGES.length === 4, 'four VM ranges'],
];
let failed = 0;
for (const [ok, label] of checks) {
  console.log(`${ok ? 'PASS' : 'FAIL'}: ${label}`);
  if (!ok) failed++;
}
if (failed) process.exit(1);
console.log('PASS: SPA binary loader decodes unicode_vm.bin');
