// Update terakhir: Jumat, 25/12/2026 18:39 WIB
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
// sinkron antar perangkat: cadangan lama tidak boleh menimpa yang lebih baru
const rows = {};
gs.LockService = { getScriptLock: () => ({ waitLock() {}, releaseLock() {} }) };
gs.fingerprint = k => k.slice(0, 8);
gs.tab = () => ({ getRange: (r, c) => ({ getValue: () => rows[r][c - 1] }) });
gs.find_row = (sh, id) => Object.keys(rows).map(Number).find(n => rows[n][0] === id) || 0;
gs.put = (sh, row) => { rows[1] = row; };
const key = '0123456789abcdef';
const first = gs.backup({ key, data: 'H4sIaaaa', base: '' });
assert.ok(first.ok && first.updated);
assert.strictEqual(gs.restore({ key, since: first.updated }).same, true);
rows[1][1] = 'baru';
assert.strictEqual(gs.backup({ key, data: 'H4sIbbbb', base: first.updated }).error, 'conflict');
assert.strictEqual(rows[1][2], 'H4sIaaaa');
assert.ok(gs.backup({ key, data: 'H4sIbbbb', base: 'baru' }).ok);
assert.ok(gs.backup({ key, data: 'H4sIcccc' }).ok, 'game lama tetap bisa menyimpan');
assert.strictEqual(gs.restore({ key, since: 'x' }).data, 'H4sIcccc');
console.log('SERVER GAGAL: 0');
