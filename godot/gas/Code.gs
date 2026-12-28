// Update terakhir: Senin, 28/12/2026 16:53 WIB
// Server profil dan pertemanan Rimba Tycoon. Data tersimpan di Script Properties dan disalin ke Google Sheet.
// "p_<kunci>" = sidik data terakhir pemain, "c_<kode teman>" = data publik yang boleh dicari orang lain.
// Lembar: Profil (keadaan terbaru), Riwayat (tiap perubahan), Cadangan (progres untuk dipulihkan).

var COLUMNS = ['ID', 'Kode teman', 'Nama', 'Karakter', 'Kota', 'Semboyan', 'Koin', 'Babak', 'Peta teka-teki', 'Peta buru', 'Musuh', 'Bos', 'Versi', 'Diperbarui', 'Provinsi', 'Skor terbaik', 'Rantai Biasa', 'Rantai Raja', 'Jaga Api', 'Ikon', 'Bintang'];

// Saringan anti-curang: [paling kecil, paling besar] yang masih masuk akal. Skor dihitung di HP,
// jadi ini hanya menyaring angka ngawur. Disaring saat papan dibaca; data tersimpan tidak diubah.
var LIMITS = { best: [0, 1000000], hunt: [0, 30], kills: [0, 1000000], chain0: [15, 7200], chain1: [30, 7200], fire: [1, 200] };
var SAVES_PER_MINUTE = 20;
// Client ID "Web application" dari Google Cloud (bukan rahasia). Kosong = Masuk dengan Google mati.
var GOOGLE_CLIENT_ID = '869262897046-5l90nova1rguu876hkqie10mu9q01nnn.apps.googleusercontent.com';

function sane(by, value) {
  return value >= LIMITS[by][0] && value <= LIMITS[by][1];
}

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
    else if (q.action === 'lookup') out = lookup(q);
    else if (q.action === 'request') out = request(q);
    else if (q.action === 'inbox') out = inbox(q);
    else if (q.action === 'answer') out = answer(q);
    else if (q.action === 'gconfig') out = gconfig();
    else if (q.action === 'claim') out = claim(q);
    else if (q.action === 'glinked') out = glinked(q);
    else if (q.action === 'gunlink') out = gunlink(q);
    else if (q.action === 'delete') out = remove(q.key);
    else out = { error: 'Perintah tidak dikenal' };
  } catch (err) {
    out = { error: 'Server sibuk, coba lagi' };
  }
  return reply(out);
}

function reply(out) {
  return ContentService.createTextOutput(JSON.stringify(out)).setMimeType(ContentService.MimeType.JSON);
}

// Dipakai halaman login: token Google lewat badan permintaan, bukan alamat.
function doPost(e) {
  var out;
  try {
    var q = JSON.parse(e.postData.contents);
    if (q.action === 'gconfig') out = gconfig();
    else if (q.action === 'glogin') out = glogin(q);
    else if (q.action === 'gdelete') out = gdelete(q);
    else if (q.action === 'delete') out = remove(q.key);
    else out = { error: 'Perintah tidak dikenal' };
  } catch (err) {
    out = { error: 'Server sibuk, coba lagi' };
  }
  return reply(out);
}

// ---------- Masuk dengan Google (bisa dipakai lebih dari satu game: parameter `game`) ----------
// "g_<game>_<sidik akun Google>" = kunci akun game. Kode sekali pakai disimpan 5 menit di cache.

function gconfig() {
  return { client: GOOGLE_CLIENT_ID };
}

function game_name(v) {
  return /^[a-z0-9-]{2,20}$/.test(v || '') ? v : '';
}

// Sidik akun Google dari token yang sah untuk client kita; kosong bila tidak sah.
function google_user(token) {
  var client = gconfig().client;
  if (!client || !token || String(token).length > 4096) return '';
  var res = UrlFetchApp.fetch('https://oauth2.googleapis.com/tokeninfo?id_token=' + encodeURIComponent(token), { muteHttpExceptions: true });
  if (res.getResponseCode() !== 200) return '';
  var t = JSON.parse(res.getContentText());
  var ok = t.aud === client && /^(https:\/\/)?accounts\.google\.com$/.test(t.iss) && Number(t.exp) * 1000 > Date.now() && t.sub;
  // nama dan foto hanya diteruskan ke pemilik akun saat login, tidak disimpan
  return ok ? { id: hash('google:' + t.sub), name: String(t.name || '').slice(0, 40), pic: String(t.picture || '').slice(0, 300) } : null;
}

function glogin(q) {
  var game = game_name(q.game);
  var uid = game && google_user(q.token);
  if (!uid) return { error: 'Login Google tidak sah' };
  var chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  var code = hash(Utilities.getUuid()).match(/../g).slice(0, 8).map(function (h) { return chars[parseInt(h, 16) % 32]; }).join('');
  CacheService.getScriptCache().put('lg_' + code, [game, uid.id, encodeURIComponent(uid.name), encodeURIComponent(uid.pic)].join('|'), 300);
  return { code: code };
}

// Game menukar kode: akun Google sudah terhubung = dapat kunci akunnya; belum = hubungkan ke kunci yang dikirim.
function claim(q) {
  var cache = CacheService.getScriptCache();
  var tries = Number(cache.get('claim_fail')) || 0;
  if (tries >= 30) return { error: 'Terlalu sering, coba sebentar lagi' };
  var code = String(q.code || '').toUpperCase();
  var saved = /^[A-Z2-9]{8}$/.test(code) && cache.get('lg_' + code);
  if (!saved || saved.split('|')[0] !== q.game) {
    cache.put('claim_fail', String(tries + 1), 60);
    return { error: 'Kode salah atau sudah kedaluwarsa' };
  }
  var props = PropertiesService.getScriptProperties();
  var part = saved.split('|');
  var gname = decodeURIComponent(part[2] || ''), gpic = decodeURIComponent(part[3] || '');
  var link = 'g_' + q.game + '_' + part[1];
  var key = props.getProperty(link);
  if (key) {
    cache.remove('lg_' + code);
    return { key: key, gname: gname, gpic: gpic };
  }
  if (!/^[0-9a-f]{16}$/.test(q.key || '')) return { error: 'Akun Google ini belum terhubung. Isi nama di Profil, lalu hubungkan.', gname: gname, gpic: gpic };
  cache.remove('lg_' + code);
  props.setProperty(link, q.key);
  return { linked: true, gname: gname, gpic: gpic };
}

// Nama properti hubungan Google milik kunci ini (kunci = bukti pemilik akun).
function glinks(q) {
  var game = game_name(q.game);
  if (!game || !/^[0-9a-f]{16}$/.test(q.key || '')) return null;
  var all = PropertiesService.getScriptProperties().getProperties();
  return Object.keys(all).filter(function (name) { return name.indexOf('g_' + game + '_') === 0 && all[name] === q.key; });
}

function glinked(q) {
  var found = glinks(q);
  return found ? { linked: found.length > 0 } : { error: 'Kode pemulihan tidak valid' };
}

// Putuskan Google saja: akun game dan cadangannya tetap ada.
function gunlink(q) {
  var found = glinks(q);
  if (!found) return { error: 'Kode pemulihan tidak valid' };
  var props = PropertiesService.getScriptProperties();
  found.forEach(function (name) { props.deleteProperty(name); });
  return { ok: true };
}

function gdelete(q) {
  var game = game_name(q.game);
  var uid = game && google_user(q.token);
  if (!uid) return { error: 'Login Google tidak sah' };
  var key = PropertiesService.getScriptProperties().getProperty('g_' + game + '_' + uid.id);
  return key ? remove(key) : { error: 'Akun Google ini belum terhubung ke akun game' };
}

// Hapus akun: semua data pemilik kunci, termasuk hubungan Google-nya.
function remove(key) {
  if (!/^[0-9a-f]{16}$/.test(key || '')) return { error: 'Kode pemulihan tidak valid' };
  var lock = LockService.getScriptLock();
  lock.waitLock(20000);
  try {
    var id = fingerprint(key);
    var props = PropertiesService.getScriptProperties();
    var all = props.getProperties();
    Object.keys(all).forEach(function (name) {
      var mine = (name.indexOf('g_') === 0 && all[name] === key) || name === 'p_' + key;
      if (name.indexOf('c_') === 0 && JSON.parse(all[name]).owner === id) {
        mine = true;
        props.deleteProperty('i_' + name.slice(2));
      }
      if (mine) props.deleteProperty(name);
    });
    var book = sheet().getParent();
    ['Profil', 'Riwayat', 'Cadangan', 'Laporan'].forEach(function (name) {
      var sh = book.getSheetByName(name);
      if (!sh) return;
      var ids = sh.getRange(1, 1, sh.getLastRow(), 1).getValues();
      for (var i = ids.length - 1; i > 0; i--) if (String(ids[i][0]) === id) sh.deleteRow(i + 1);
    });
    return { ok: true };
  } finally {
    lock.releaseLock();
  }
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
  var cache = CacheService.getScriptCache();
  var sent = Number(cache.get('r_' + q.key)) || 0;
  if (sent >= SAVES_PER_MINUTE) return { error: 'Terlalu sering, coba sebentar lagi' };
  cache.put('r_' + q.key, String(sent + 1), 60);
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
      province: text(q.province, 30), best: num(q.best), chain0: num(q.chain0), chain1: num(q.chain1), fire: num(q.fire), level: num(q.level), title: text(q.title, 30),
      ci: num(q.ci), stars: Math.min(5, num(q.stars))
    };
    var mark = hash(JSON.stringify(d, function (k, v) { return k === 'updated' ? undefined : v; }));
    var changed = props.getProperty('p_' + q.key) !== mark;
    props.setProperty('p_' + q.key, mark);
    // selain nama dan karakter: angka kemajuan untuk halaman profil teman (kota dan koin tidak ikut)
    props.setProperty('c_' + q.code, JSON.stringify({ owner: d.id, name: d.name, motto: d.motto, ci: num(q.ci), province: d.province,
      level: d.level, title: d.title, stage: d.stage, maps: d.maps, hunt: d.hunt, kills: d.kills, bosses: d.bosses, best: d.best, updated: d.updated }));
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
  return { name: d.name, motto: d.motto, char: d.ci || 0, province: d.province || '', level: d.level || 0, title: d.title || '',
    stage: d.stage || 0, maps: d.maps || 0, hunt: d.hunt || 0, kills: d.kills || 0, bosses: d.bosses || 0, best: d.best || 0,
    updated: String(d.updated || '').slice(0, 10) };
}

// Data publik beberapa teman sekaligus (nama, semboyan, karakter) supaya daftar teman selalu sama dengan profil mereka.
function lookup(q) {
  var props = PropertiesService.getScriptProperties();
  var out = {};
  String(q.codes || '').split(',').slice(0, 40).forEach(function (c) {
    var saved = /^[A-Z2-9]{6}$/.test(c) && props.getProperty('c_' + c);
    if (saved) { var d = JSON.parse(saved); out[c] = { name: d.name, motto: d.motto, char: d.ci || 0 }; }
  });
  return { friends: out };
}

// Pemilik kode dibuktikan dengan kuncinya: orang lain tidak bisa memakai kode temannya.
function owns(q) {
  var saved = /^[0-9a-f]{16}$/.test(q.key || '') && /^[A-Z2-9]{6}$/.test(q.code || '') && PropertiesService.getScriptProperties().getProperty('c_' + q.code);
  return !!saved && JSON.parse(saved).owner === fingerprint(q.key);
}

function list(name) {
  var raw = PropertiesService.getScriptProperties().getProperty(name);
  return raw ? JSON.parse(raw) : [];
}

function card(code) {
  var saved = PropertiesService.getScriptProperties().getProperty('c_' + code);
  if (!saved) return null;
  var d = JSON.parse(saved);
  return { code: code, name: d.name, motto: d.motto, char: d.ci || 0 };
}

// Kirim permintaan berteman: masuk ke kotak masuk penerima sampai dijawab.
function request(q) {
  if (!owns(q)) return { error: 'Kamu belum terdaftar. Isi nama di Profil dulu' };
  if (!/^[A-Z2-9]{6}$/.test(q.to || '') || q.to === q.code) return { error: 'Kode tidak valid' };
  if (!card(q.to)) return { error: 'Kode teman tidak ditemukan' };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    var props = PropertiesService.getScriptProperties();
    var box = list('i_' + q.to);
    if (box.indexOf(q.code) < 0) box.push(q.code);
    props.setProperty('i_' + q.to, JSON.stringify(box.slice(-30)));
    return { ok: true, name: card(q.to).name };
  } finally {
    lock.releaseLock();
  }
}

// Kotak masuk: permintaan yang menunggu jawabanku, dan teman yang sudah menerima permintaanku (sekali baca).
function inbox(q) {
  if (!owns(q)) return { requests: [], accepted: [] };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    var props = PropertiesService.getScriptProperties();
    var accepted = list('a_' + q.code);
    if (accepted.length) props.deleteProperty('a_' + q.code);
    return {
      requests: list('i_' + q.code).map(card).filter(Boolean),
      accepted: accepted.map(card).filter(Boolean)
    };
  } finally {
    lock.releaseLock();
  }
}

function answer(q) {
  if (!owns(q) || !/^[A-Z2-9]{6}$/.test(q.from || '')) return { error: 'Kode tidak valid' };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    var props = PropertiesService.getScriptProperties();
    var box = list('i_' + q.code).filter(function (c) { return c !== q.from; });
    props.setProperty('i_' + q.code, JSON.stringify(box));
    if (q.yes === '1') {
      var back = list('a_' + q.from);
      if (back.indexOf(q.code) < 0) back.push(q.code);
      props.setProperty('a_' + q.from, JSON.stringify(back.slice(-30)));
    }
    return { ok: true };
  } finally {
    lock.releaseLock();
  }
}

// Papan peringkat. Yang dikirim hanya nama, provinsi, dan angkanya (kota tidak pernah).
// ponytail: membaca seluruh lembar tiap permintaan; beri cache bila pemain sudah ribuan.
function top(q) {
  var column = { best: 'Skor terbaik', hunt: 'Peta buru', kills: 'Musuh', chain0: 'Rantai Biasa', chain1: 'Rantai Raja', fire: 'Jaga Api' }[q.by];
  if (!column) return { error: 'Pilihan tidak dikenal' };
  var codes = q.codes ? String(q.codes).split(',').slice(0, 200) : null;
  var rows = sheet().getDataRange().getValues().slice(1).map(function (r) {
    var at = function (name) { return r[COLUMNS.indexOf(name)]; };
    var ci = at('Ikon');  // kosong = belum pernah mengirim sejak kolom ini ada
    return { code: String(at('Kode teman')), name: String(at('Nama')), province: String(at('Provinsi') || ''), value: num(at(column)),
      char: ci === '' || ci === undefined ? -1 : num(ci), stars: Math.min(5, num(at('Bintang'))) };
  });
  if (codes) rows = rows.filter(function (r) { return codes.indexOf(r.code) >= 0; });
  // Rantai Bos: waktu tercepat (detik), 0 = belum pernah tamat.
  var faster = q.by === 'chain0' || q.by === 'chain1';
  // 0 = belum punya angka; papan lama (skor, peta, MUSUH) tetap menampilkan 0
  rows = rows.filter(function (r) { return sane(q.by, r.value); });
  rows.sort(function (a, b) { return faster ? a.value - b.value : b.value - a.value; });
  var rank = 0;
  rows.forEach(function (r, i) { if (r.code === q.me) rank = i + 1; });
  return {
    rank: rank,
    rows: rows.slice(0, 20).map(function (r) { return { name: r.name, province: r.province, value: r.value, me: r.code === q.me, char: r.char, stars: r.stars }; })
  };
}

// Cadangan progres. Isinya teks padat buatan game; hanya pemegang kunci (kode pemulihan) yang bisa mengambilnya.
function backup(q) {
  var data = String(q.data || '');
  if (!/^[0-9a-f]{16}$/.test(q.key || '') || data.length > 45000 || !/^H4sI[A-Za-z0-9+\/=]+$/.test(data)) return { error: 'Cadangan tidak valid' };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    var sh = tab('Cadangan', ['ID', 'Diperbarui', 'Data']);
    var row = find_row(sh, fingerprint(q.key));
    // base = cap waktu yang terakhir dilihat perangkat pengirim. Beda = perangkat lain sudah menyimpan lebih baru.
    // Game lama tidak mengirim base: tetap menimpa seperti dulu.
    var stored = row ? String(sh.getRange(row, 2).getValue()) : '';
    if (q.base !== undefined && row && q.base !== stored) return { error: 'conflict', updated: stored };
    var now = new Date().toISOString();
    put(sh, [fingerprint(q.key), now, data]);
    return { ok: true, updated: now };
  } finally {
    lock.releaseLock();
  }
}

function restore(q) {
  if (!/^[0-9a-f]{16}$/.test(q.key || '')) return { error: 'Kode pemulihan tidak valid' };
  var sh = tab('Cadangan', ['ID', 'Diperbarui', 'Data']);
  var row = find_row(sh, fingerprint(q.key));
  if (!row) return { error: 'Cadangan tidak ditemukan' };
  var updated = String(sh.getRange(row, 2).getValue());
  if (q.since && q.since === updated) return { same: true, updated: updated };
  return { data: String(sh.getRange(row, 3).getValue()), updated: updated };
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
  var row = [d.id, d.code, d.name, d.char, d.city, d.motto, d.coins, d.stage, d.maps, d.hunt, d.kills, d.bosses, d.version, d.updated, d.province, d.best, d.chain0, d.chain1, d.fire, d.ci, d.stars];
  put(sheet(), row);
  if (changed) tab('Riwayat', COLUMNS).appendRow(safe(row));
}

// Jalankan SEKALI dari editor Apps Script: memberi izin Sheet dan membuat lembarnya. Alamatnya muncul di log.
function siapkan() {
  UrlFetchApp.fetch('https://oauth2.googleapis.com/tokeninfo?id_token=x', { muteHttpExceptions: true });  // minta izin memeriksa login Google
  Logger.log('Lembar: ' + sheet().getParent().getUrl());
}
