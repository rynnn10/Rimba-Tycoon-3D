// Update terakhir: Senin, 28/12/2026 16:53 WIB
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
// masuk dengan Google: kode sekali pakai, hubungkan, ambil di perangkat lain, hapus akun
const store = {};
gs.GOOGLE_CLIENT_ID = 'klien';
const books = { Profil: [['ID'], ['01234567'], ['lain0000']], Cadangan: [['ID'], ['01234567']] };
gs.PropertiesService = { getScriptProperties: () => ({ getProperty: k => store[k] || null, setProperty: (k, v) => { store[k] = v; },
  deleteProperty: k => { delete store[k]; }, getProperties: () => ({ ...store }) }) };
gs.CacheService = { getScriptCache: () => ({ get: k => cache[k], put: (k, v) => { cache[k] = v; }, remove: k => { delete cache[k]; } }) };
gs.hash = v => require('crypto').createHash('sha256').update(v).digest('hex');
gs.Utilities = { getUuid: () => require('crypto').randomUUID() };
let token = { aud: 'klien', iss: 'https://accounts.google.com', exp: 4e9, sub: '1', name: 'Budi | Santoso', picture: 'https://lh3.googleusercontent.com/a/x=s96-c' };
gs.UrlFetchApp = { fetch: () => ({ getResponseCode: () => 200, getContentText: () => JSON.stringify(token) }) };
gs.sheet = () => ({ getParent: () => ({ getSheetByName: n => books[n] && {
  getLastRow: () => books[n].length, getRange: () => ({ getValues: () => books[n] }), deleteRow: i => books[n].splice(i - 1, 1) } }) });
const login = () => gs.glogin({ game: 'rimba', token: 't' }).code;
assert.ok(gs.claim({ game: 'rimba', code: login() }).error, 'tamu belum bisa menghubungkan');
let code = login();
assert.strictEqual(gs.claim({ game: 'rimba', code, key }).linked, true);
assert.ok(gs.claim({ game: 'rimba', code }).error, 'kode sekali pakai');
assert.strictEqual(gs.claim({ game: 'rimba', code: login() }).key, key);
assert.strictEqual(gs.claim({ game: 'rimba', code: login() }).gname, 'Budi | Santoso', 'nama Google ikut saat masuk');
assert.strictEqual(gs.claim({ game: 'rimba', code: login() }).gpic, 'https://lh3.googleusercontent.com/a/x=s96-c');
assert.strictEqual(gs.glinked({ game: 'rimba', key }).linked, true);
assert.strictEqual(gs.glinked({ game: 'lain', key }).linked, false);
assert.strictEqual(gs.gunlink({ game: 'rimba', key }).ok, true);
assert.strictEqual(gs.glinked({ game: 'rimba', key }).linked, false, 'sudah diputus');
assert.strictEqual(gs.claim({ game: 'rimba', code: login(), key }).linked, true, 'bisa ditautkan lagi');
assert.ok(gs.claim({ game: 'lain', code: login(), key }).error, 'kode satu game tidak berlaku di game lain');
token = { ...token, aud: 'orang-lain' };
assert.ok(gs.glogin({ game: 'rimba', token: 't' }).error, 'token untuk aplikasi lain ditolak');
token = { ...token, aud: 'klien' };
store['c_AAAAAA'] = JSON.stringify({ owner: '01234567' });
store['i_AAAAAA'] = '[]';
store['c_BBBBBB'] = JSON.stringify({ owner: 'lain0000' });
assert.ok(gs.gdelete({ game: 'rimba', token: 't' }).ok);
assert.deepStrictEqual(Object.keys(store).sort(), ['c_BBBBBB']);
assert.deepStrictEqual([books.Profil.length, books.Cadangan.length], [2, 1]);
console.log('SERVER GAGAL: 0');
