// Halaman uji (hanya mode development, hanya dari komputer ini). Setiap tombol memasukkan peristiwa lewat jalur yang sama dengan TikTok asli.
export const SIMULATOR_HTML = `<!doctype html>
<html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Simulator LIVE Rimba Tycoon</title>
<style>
body{font-family:system-ui,sans-serif;background:#10143a;color:#f8fafc;margin:0;padding:16px;max-width:780px}
h1{font-size:20px} h2{font-size:15px;color:#ffd166;margin:18px 0 6px}
button{background:#3b4a72;color:#fff;border:0;border-radius:8px;padding:10px 14px;margin:3px;font-size:15px;cursor:pointer}
button:hover{background:#4f63a0} input{padding:8px;border-radius:6px;border:0;width:140px;margin:3px}
#log{background:#0b0e28;border-radius:8px;padding:10px;height:150px;overflow:auto;font:13px monospace;margin-top:14px}
</style></head><body>
<h1>Simulator LIVE (hanya uji)</h1>
<p>Pasang game ke server ini lalu tekan tombol. Semua lewat jalur yang sama dengan TikTok asli.</p>
Nama penonton: <input id="u" value="Penonton">
<h2>Gift menurut total koin</h2>
<div id="gifts"></div>
<h2>Kasus khusus</h2>
<button data-a='{"action":"streak","count":50}'>Streak x50 (harus 1 proses)</button>
<button data-a='{"action":"dup"}'>ID ganda</button>
<button data-a='{"action":"flood"}'>Banjir 200 gift</button>
<button data-a='{"action":"gift_unknown"}'>Gift tanpa nilai koin</button>
<h2>Like, follow, komentar</h2>
<button data-a='{"action":"like","count":100}'>Like +100</button>
<button data-a='{"action":"like","count":30}'>Like +30</button>
<button data-a='{"action":"follow"}'>Follow</button>
<button data-a='{"action":"comment","text":"kera"}'>Komentar "kera"</button>
<button data-a='{"action":"comment","text":"beku"}'>Komentar "beku"</button>
<h2>Sambungan</h2>
<button data-a='{"action":"drop"}'>Putuskan koneksi game</button>
<div id="log"></div>
<script>
const log=(t)=>{const d=document.getElementById('log');d.textContent=new Date().toLocaleTimeString()+' '+t+'\\n'+d.textContent};
async function send(cmd){cmd.user=document.getElementById('u').value;
  const r=await fetch('/sim',{method:'POST',body:JSON.stringify(cmd)});log(JSON.stringify(cmd)+' -> '+(await r.text()))}
document.getElementById('gifts').innerHTML=[1,5,10,49,50,99,100,499,500,999,1000,5000].map(c=>'<button data-a=\\'{"action":"gift","coins":'+c+'}\\'>'+c+' koin</button>').join('');
document.addEventListener('click',e=>{const a=e.target.dataset&&e.target.dataset.a;if(a)send(JSON.parse(a))});
</script></body></html>`;
