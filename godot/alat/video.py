# Update terakhir: Sabtu, 19/12/2026 20:08 WIB
"""Rekam alat/video.tscn menjadi ../VIDEO-FITUR.mp4 (jalankan dari folder godot/)."""
import io, json, os, subprocess, sys

GODOT = os.path.expanduser("~/Godot472/bin/Godot_v4.7.2-stable_win64_console.exe")
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.makedirs("build", exist_ok=True)
OUT = "../VIDEO-FITUR.mp4"  # satu video di folder utama, ditimpa tiap update
news = json.load(io.open("baru.json", encoding="utf-8"))
script = io.open("alat/video.gd", encoding="utf-8").read()
missing = [f["id"] for f in news["fitur"] if "func _seg_%s(" % f["id"] not in script]
if missing or not news["fitur"]:
    sys.exit("VIDEO TIDAK LENGKAP, belum ada adegan untuk: %s" % ", ".join(missing))
if os.path.exists("build/video_segmen.json"):
    os.remove("build/video_segmen.json")
run = subprocess.run([GODOT, "--path", ".", "--write-movie", "build/video.avi", "--fixed-fps", "30",
                      "--resolution", "1280x720", "alat/video.tscn"], capture_output=True, text=True, timeout=900)
print(run.stdout)
if "SCRIPT ERROR" in run.stdout + run.stderr or "tombol tidak ada" in run.stdout + run.stderr or not os.path.exists("build/video_segmen.json"):
    sys.exit(run.stderr + "\nPerekaman gagal, video lama tidak ditimpa.")
length = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", "build/video.avi"],
                              capture_output=True, text=True, check=True).stdout)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "build/video.avi", "-vf", "scale=in_range=pc:out_range=tv,format=yuv420p,fade=t=out:st=%.2f:d=0.8" % (length - 0.8),
                "-af", "volume=-3dB,afade=t=in:d=0.5,afade=t=out:st=%.2f:d=1.4" % (length - 1.4), "-c:v", "libx264", "-crf", "27",
                "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", OUT], check=True)
os.remove("build/video.avi")
print(OUT, round(length, 1), "detik,", len(news["fitur"]), "segmen,", round(os.path.getsize(OUT) / 1048576, 1), "MB")


# Pemeriksaan sebelum rilis. Gagal = catatan segmen dibuang, sehingga rilis.py menolak terbit.
def out(*cmd):
    r = subprocess.run(cmd, capture_output=True, check=True)
    return r.stdout, r.stderr.decode(errors="replace")


record = json.load(io.open("build/video_segmen.json", encoding="utf-8"))
segments = record["segmen"]
info = json.loads(out("ffprobe", "-v", "error", "-show_entries", "stream=codec_name,pix_fmt:format=duration", "-of", "json", OUT)[0])
streams = {s["codec_name"]: s for s in info["streams"]}
first = out("ffmpeg", "-v", "error", "-i", OUT, "-frames:v", "1", "-vf", "crop=200:100:0:0,scale=1:1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-")[0]
peak = float(out("ffmpeg", "-i", OUT, "-af", "volumedetect", "-vn", "-f", "null", "-")[1].split("max_volume:")[1].split()[0])
frozen = out("ffmpeg", "-i", OUT, "-vf", "freezedetect=n=-60dB:d=3", "-an", "-f", "null", "-")[1]
starts = [float(x.split()[0]) for x in frozen.split("freeze_start:")[1:]]
checks = [
    ("semua fitur baru.json terekam", [s["id"] for s in segments] == [f["id"] for f in news["fitur"]]),
    ("h264 yuv420p + aac", streams.get("h264", {}).get("pix_fmt") == "yuv420p" and "aac" in streams),
    ("durasi = intro + segmen + outro (+-1 dtk)", abs(float(info["format"]["duration"]) - (segments[0]["mulai"] + sum(s["detik"] for s in segments) + 2.5)) <= 1.0),
    ("bingkai 0 = kartu judul", max(abs(a - b) for a, b in zip(first, (0x14, 0x1a, 0x46))) <= 8),
    ("audio tidak pecah", peak < 0.0),
    ("tidak ada segmen beku 3 dtk", not any(segments[0]["mulai"] <= t < record["outro"] - 3 for t in starts)),
]
print("No | ID | Segmen | Mulai | Durasi | Subtitle")
for i, s in enumerate(segments, 1):
    print(i, s["id"], s["judul"], "%.1f" % s["mulai"], "%.1f" % s["detik"], " / ".join(s["teks"][1:] or s["teks"]), sep=" | ")
for name, ok in checks:
    print("LULUS" if ok else "GAGAL", "-", name)
if not all(ok for _, ok in checks):
    os.remove("build/video_segmen.json")
    sys.exit("VIDEO GAGAL DIPERIKSA")
