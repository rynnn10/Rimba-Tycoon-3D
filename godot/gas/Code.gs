// Update terakhir: Rabu, 16/12/2026 21:35 WIB
// Server profil dan pertemanan Rimba Tycoon. Data tersimpan di Script Properties dan disalin ke Google Sheet.
// "p_<kunci>" = profil milik pemain, "c_<kode teman>" = data publik yang boleh dicari orang lain.

var COLUMNS = ['ID', 'Kode teman', 'Nama', 'Karakter', 'Kota', 'Semboyan', 'Koin', 'Babak', 'Peta teka-teki', 'Peta buru', 'Musuh', 'Bos', 'Versi', 'Diperbarui', 'Provinsi', 'Skor terbaik'];

function doGet(e) {
  var q = e.parameter;
  var out;
  try {
    if (q.action === 'save') out = save(q);
    else if (q.action === 'find') out = find(q);
    else if (q.action === 'top') out = top(q);
    else out = { error: 'Perintah tidak dikenal' };
  } catch (err) {
    out = { error: 'Server sibuk, coba lagi' };
  }
  return ContentService.createTextOutput(JSON.stringify(out)).setMimeType(ContentService.MimeType.JSON);
}

// Teks dari pemain: dibersihkan dan dipotong.
function text(v, max) {
  return String(v || '').replace(/[\u0000-\u001f]/g, '').trim().slice(0, max);
}

function num(v) {
  return Math.max(0, Math.min(1e9, Math.floor(Number(v) || 0)));
}

function save(q) {
  if (!/^[0-9a-f]{16}$/.test(q.key || '') || !/^[A-Z2-9]{6}$/.test(q.code || '')) return { error: 'Kode tidak valid' };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    var props = PropertiesService.getScriptProperties();
    var taken = props.getProperty('c_' + q.code);
    if (taken && JSON.parse(taken).owner !== fingerprint(q.key)) return { error: 'code_taken' };
    var d = {
      id: fingerprint(q.key), code: q.code, name: text(q.name, 14) || 'Pemain', char: text(q.char, 30), city: text(q.city, 30),
      motto: text(q.motto, 40), coins: num(q.coins), stage: num(q.stage), maps: num(q.maps), hunt: num(q.hunt),
      kills: num(q.kills), bosses: num(q.bosses), version: text(q.version, 12), updated: new Date().toISOString(),
      province: text(q.province, 30), best: num(q.best)
    };
    props.setProperty('p_' + q.key, JSON.stringify(d));
    props.setProperty('c_' + q.code, JSON.stringify({ owner: d.id, name: d.name, motto: d.motto }));
    sheetRow(d);
    return { ok: true };
  } finally {
    lock.releaseLock();
  }
}

// Data publik saja: kota dan kunci tidak pernah dikirim ke pemain lain.
function find(q) {
  if (!/^[A-Z2-9]{6}$/.test(q.code || '')) return { error: 'Kode tidak valid' };
  var saved = PropertiesService.getScriptProperties().getProperty('c_' + q.code);
  if (!saved) return { error: 'Kode teman tidak ditemukan' };
  var d = JSON.parse(saved);
  return { name: d.name, motto: d.motto };
}

// Papan peringkat. Yang dikirim hanya nama, provinsi, dan angkanya (kota tidak pernah).
// ponytail: membaca seluruh lembar tiap permintaan; beri cache bila pemain sudah ribuan.
function top(q) {
  var column = { best: 'Skor terbaik', hunt: 'Peta buru', kills: 'Musuh' }[q.by];
  if (!column) return { error: 'Pilihan tidak dikenal' };
  var codes = q.codes ? String(q.codes).split(',').slice(0, 200) : null;
  var rows = sheet().getDataRange().getValues().slice(1).map(function (r) {
    var at = function (name) { return r[COLUMNS.indexOf(name)]; };
    return { code: String(at('Kode teman')), name: String(at('Nama')), province: String(at('Provinsi') || ''), value: num(at(column)) };
  });
  if (codes) rows = rows.filter(function (r) { return codes.indexOf(r.code) >= 0; });
  rows.sort(function (a, b) { return b.value - a.value; });
  var rank = 0;
  rows.forEach(function (r, i) { if (r.code === q.me) rank = i + 1; });
  return {
    rank: rank,
    rows: rows.slice(0, 20).map(function (r) { return { name: r.name, province: r.province, value: r.value, me: r.code === q.me }; })
  };
}

function fingerprint(key) {
  return Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, key)
    .slice(0, 4).map(function (b) { return ('0' + (b & 255).toString(16)).slice(-2); }).join('');
}

function sheet() {
  var props = PropertiesService.getScriptProperties();
  var id = props.getProperty('sheet_id');
  if (id) {
    var old = SpreadsheetApp.openById(id).getSheetByName('Profil');
    old.getRange(1, 1, 1, COLUMNS.length).setValues([COLUMNS]);  // kolom baru ditambahkan di belakang
    return old;
  }
  var book = SpreadsheetApp.create('Profil Pemain Rimba Tycoon');
  props.setProperty('sheet_id', book.getId());
  var sh = book.getActiveSheet().setName('Profil');
  sh.appendRow(COLUMNS);
  sh.setFrozenRows(1);
  return sh;
}

// Satu baris per pemain: ubah bila sudah ada, tambah bila baru.
function sheetRow(d) {
  var sh = sheet();
  var row = [d.id, d.code, d.name, d.char, d.city, d.motto, d.coins, d.stage, d.maps, d.hunt, d.kills, d.bosses, d.version, d.updated, d.province, d.best]
    // tanda ' memaksa Sheet membaca sebagai teks: bukan rumus, bukan tanggal ("3.8.0" jangan jadi 3 Agustus)
    .map(function (v) { return typeof v === 'string' ? "'" + v : v; });
  var hit = sh.getRange(1, 1, sh.getLastRow(), 1).createTextFinder(d.id).matchEntireCell(true).findNext();
  if (hit) sh.getRange(hit.getRow(), 1, 1, row.length).setValues([row]);
  else sh.appendRow(row);
}

// Jalankan SEKALI dari editor Apps Script: memberi izin Sheet dan membuat lembarnya. Alamatnya muncul di log.
function siapkan() {
  Logger.log('Lembar: ' + sheet().getParent().getUrl());
}
