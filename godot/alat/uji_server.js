// Update terakhir: Senin, 21/12/2026 00:52 WIB
// Cek saringan dan papan peringkat gas/Code.gs tanpa server: node alat/uji_server.js
const vm = require('vm'), fs = require('fs'), path = require('path'), assert = require('assert');
const cache = {};
const gs = {
  CacheService: { getScriptCache: () => ({ get: k => cache[k], put: (k, v) => { cache[k] = v; } }) },
  LockService: { getScriptLock: () => { throw new Error('lewat saringan'); } },
};
vm.createContext(gs);
vm.runInContext(fs.readFileSync(path.join(__dirname, '../gas/Code.gs'), 'utf8'), gs);

const row = o => gs.COLUMNS.map(c => (c in o ? o[c] : ''));
const data = [gs.COLUMNS,
  row({ 'Kode teman': 'AAAAAA', Nama: 'Jujur', 'Rantai Biasa': 96, 'Skor terbaik': 500, Ikon: 2, Bintang: 3 }),
  row({ 'Kode teman': 'BBBBBB', Nama: 'Curang', 'Rantai Biasa': 1, 'Skor terbaik': 999999999 }),
  row({ 'Kode teman': 'CCCCCC', Nama: 'Lama', 'Rantai Biasa': 120 })];
gs.sheet = () => ({ getDataRange: () => ({ getValues: () => data }) });

let top = gs.top({ by: 'chain0', me: 'CCCCCC' });
assert.deepStrictEqual(Array.from(top.rows, r => r.name), ['Jujur', 'Lama']);
assert.strictEqual(top.rank, 2);
assert.deepStrictEqual([top.rows[0].char, top.rows[0].stars, top.rows[1].char], [2, 3, -1]);
top = gs.top({ by: 'best' });
assert.deepStrictEqual(Array.from(top.rows, r => r.name), ['Jujur', 'Lama']);

const save = () => { try { return gs.save({ key: '0123456789abcdef', code: 'AAAAAA' }); } catch (e) { return e.message; } };
for (let i = 0; i < 20; i++) assert.strictEqual(save(), 'lewat saringan');
assert.strictEqual(save().error, 'Terlalu sering, coba sebentar lagi');
console.log('SERVER GAGAL: 0');
