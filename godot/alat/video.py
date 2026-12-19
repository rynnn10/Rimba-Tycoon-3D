# Update terakhir: Sabtu, 19/12/2026 15:05 WIB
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
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "build/video.avi", "-vf", "fade=t=in:d=0.5,fade=t=out:st=%.2f:d=0.8" % (length - 0.8),
                "-af", "volume=-3dB,afade=t=in:d=0.8,afade=t=out:st=%.2f:d=1.8" % (length - 1.8), "-c:v", "libx264", "-crf", "27",
                "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", OUT], check=True)
os.remove("build/video.avi")
print(OUT, round(length, 1), "detik,", len(news["fitur"]), "segmen,", round(os.path.getsize(OUT) / 1048576, 1), "MB")
