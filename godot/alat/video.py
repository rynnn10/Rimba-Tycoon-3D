# Update terakhir: Jumat, 18/12/2026 22:34 WIB
"""Rekam alat/video.tscn menjadi ../VIDEO-FITUR.mp4 (jalankan dari folder godot/)."""
import os, subprocess

GODOT = os.path.expanduser("~/Godot472/bin/Godot_v4.7.2-stable_win64_console.exe")
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.makedirs("build", exist_ok=True)
OUT = "../VIDEO-FITUR.mp4"  # satu video di folder utama, ditimpa tiap update
subprocess.run([GODOT, "--path", ".", "--write-movie", "build/video.avi", "--fixed-fps", "30",
                "--resolution", "1280x720", "alat/video.tscn"], check=True, timeout=600)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "build/video.avi", "-c:v", "libx264", "-crf", "27",
                "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "96k", "-movflags", "+faststart", OUT], check=True)
os.remove("build/video.avi")
print(OUT, round(os.path.getsize(OUT) / 1048576, 1), "MB")
