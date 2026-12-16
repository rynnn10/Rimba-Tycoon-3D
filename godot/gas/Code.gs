// Update terakhir: Kamis, 17/12/2026 00:04 WIB
// Server profil dan pertemanan Rimba Tycoon. Data tersimpan di Script Properties dan disalin ke Google Sheet.
// "p_<kunci>" = sidik data terakhir pemain, "c_<kode teman>" = data publik yang boleh dicari orang lain.
// Lembar: Profil (keadaan terbaru), Riwayat (tiap perubahan), Cadangan (progres untuk dipulihkan).

var COLUMNS = ['ID', 'Kode teman', 'Nama', 'Karakter', 'Kota', 'Semboyan', 'Koin', 'Babak', 'Peta teka-teki', 'Peta buru', 'Musuh', 'Bos', 'Versi', 'Diperbarui', 'Provinsi', 'Skor terbaik'];

function doGet(e) {
  var q = e.parameter;
  var out;
  try {
    if (q.action === 'save') out = save(q);
    else if (q.action === 'find') out = find(q);
    else if (q.action === 'top') out = top(q);
    else if (q.action === 'backup') out = backup(q);
    else if (q.action === 'restore') out = restore(q);
    else if (q.action === 'crash') out = crash(q);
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
    var mark = hash(JSON.stringify(d, function (k, v) { return k === 'updated' ? undefined : v; }));
    var changed = props.getProperty('p_' + q.key) !== mark;
    props.setProperty('p_' + q.key, mark);
    props.setProperty('c_' + q.code, JSON.stringify({ owner: d.id, name: d.name, motto: d.motto }));
    sheetRow(d, changed);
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

// Cadangan progres. Isinya teks padat buatan game; hanya pemegang kunci (kode pemulihan) yang bisa mengambilnya.
function backup(q) {
  var data = String(q.data || '');
  if (!/^[0-9a-f]{16}$/.test(q.key || '') || data.length > 45000 || !/^H4sI[A-Za-z0-9+\/=]+$/.test(data)) return { error: 'Cadangan tidak valid' };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    put(tab('Cadangan', ['ID', 'Diperbarui', 'Data']), [fingerprint(q.key), new Date().toISOString(), data]);
    return { ok: true };
  } finally {
    lock.releaseLock();
  }
}

function restore(q) {
  if (!/^[0-9a-f]{16}$/.test(q.key || '')) return { error: 'Kode pemulihan tidak valid' };
  var sh = tab('Cadangan', ['ID', 'Diperbarui', 'Data']);
  var row = find_row(sh, fingerprint(q.key));
  if (!row) return { error: 'Cadangan tidak ditemukan' };
  return { data: String(sh.getRange(row, 3).getValue()) };
}

// Laporan aplikasi tertutup sendiri: sebab dari Android, layar terakhir, dan baris galat.
function crash(q) {
  if (!/^[0-9a-f]{16}$/.test(q.key || '')) return { error: 'Kode tidak valid' };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    tab('Laporan', ['ID', 'Waktu', 'Versi', 'HP', 'Laporan']).appendRow(safe([fingerprint(q.key), new Date().toISOString(),
      text(q.version, 12), text(q.hp, 60), String(q.report || '').slice(0, 1500)]));
    return { ok: true };
  } finally {
    lock.releaseLock();
  }
}

function hash(value) {
  return Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, value)
    .map(function (b) { return ('0' + (b & 255).toString(16)).slice(-2); }).join('');
}

function fingerprint(key) {
  return hash(key).slice(0, 8);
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

// Lembar tambahan di buku yang sama; dibuat saat pertama dipakai.
function tab(name, header) {
  var book = sheet().getParent();
  var sh = book.getSheetByName(name);
  if (!sh) {
    sh = book.insertSheet(name);
    sh.appendRow(header);
    sh.setFrozenRows(1);
  }
  return sh;
}

function find_row(sh, id) {
  var hit = sh.getRange(1, 1, sh.getLastRow(), 1).createTextFinder(id).matchEntireCell(true).findNext();
  return hit ? hit.getRow() : 0;
}

// Satu baris per ID (kolom pertama): ubah bila sudah ada, tambah bila baru.
function put(sh, row) {
  var at = find_row(sh, row[0]);
  row = safe(row);
  if (at) sh.getRange(at, 1, 1, row.length).setValues([row]);
  else sh.appendRow(row);
}

// tanda ' memaksa Sheet membaca sebagai teks: bukan rumus, bukan tanggal ("3.8.0" jangan jadi 3 Agustus)
function safe(row) {
  return row.map(function (v) { return typeof v === 'string' ? "'" + v : v; });
}

// ponytail: Riwayat tumbuh terus (batas Sheet 10 juta sel = ratusan ribu baris); hapus baris lama bila perlu.
function sheetRow(d, changed) {
  var row = [d.id, d.code, d.name, d.char, d.city, d.motto, d.coins, d.stage, d.maps, d.hunt, d.kills, d.bosses, d.version, d.updated, d.province, d.best];
  put(sheet(), row);
  if (changed) tab('Riwayat', COLUMNS).appendRow(safe(row));
}

// Jalankan SEKALI dari editor Apps Script: memberi izin Sheet dan membuat lembarnya. Alamatnya muncul di log.
function siapkan() {
  Logger.log('Lembar: ' + sheet().getParent().getUrl());
}
