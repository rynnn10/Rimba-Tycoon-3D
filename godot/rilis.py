"""Update terakhir: Sabtu, 19/12/2026 08:30 WIB
Rilis sekali jalan:  python rilis.py patch|minor|major|sama "catatan untuk pengguna" [--tanpa-unggah]
Build cepat untuk uji di HP (tanpa rilis): python rilis.py sama x --tanpa-unggah  ->  build/uji.apk

tes -> naikkan versi -> build APK rilis -> rilis/ -> GitHub Releases (repo publik) -> push kode
Catatan "-" = pakai catatan versi sekarang di CHANGELOG.md (hanya untuk "sama").
Catatan: butir dipisah "; ", sebelum dan sesudah dipisah " => ", contoh "Combo cepat hilang => Combo bertahan 2 detik".
Catatan "baru" = dari baru.json (daftar fitur yang sama dengan Info Game dan video).
patch = perbaikan, minor = fitur baru, major = perubahan besar, sama = rilis versi yang sekarang
"""
import datetime
import json
import os
import re
import shutil
import subprocess
import sys

REPO = re.search(r'const REPO := "([^"]+)"', open("update.gd", encoding="utf-8").read()).group(1)
GODOT = os.path.expanduser(r"~\Godot472\bin\Godot_v4.7.2-stable_win64_console.exe")
GUIDE = "../PANDUAN-GAME.md"
FILES = ("project.godot", "export_presets.cfg", "CHANGELOG.md", "main.gd", GUIDE)


PICTURE = "riwayat/berikut.jpg"


def run(*cmd, **kw):
    return subprocess.run(cmd, check=True, **kw)


def read(p):
    return open(p, encoding="utf-8").read()


def write(p, text):
    open(p, "w", encoding="utf-8", newline="\n").write(text)


# Dokumentasi dalam game, panduan, dan video harus sudah membicarakan versi yang dirilis.
def check_docs(version):
    news = json.loads(read("baru.json"))
    wrong = []
    if news["versi"] != version:
        wrong.append(f'baru.json masih versi {news["versi"]} (Info Game dan Cara main)')
    if f"(v{version})" not in read("../PANDUAN-GAME.md").split("\n")[0]:
        wrong.append("judul PANDUAN-GAME.md belum versi ini")
    record = json.loads(read("build/video_segmen.json")) if os.path.exists("build/video_segmen.json") else {}
    ids = [s["id"] for s in record.get("segmen", []) if s["detik"] > 0]
    if record.get("versi") != version or ids != [f["id"] for f in news["fitur"]] or not ids or not os.path.exists("../VIDEO-FITUR.mp4"):
        wrong.append("video belum lengkap untuk versi ini (jalankan: python alat/video.py)")
    if wrong:
        sys.exit("RILIS DIHENTIKAN:\n- " + "\n- ".join(wrong))


def main():
    args = [a for a in sys.argv[1:] if a != "--tanpa-unggah"]
    upload = "--tanpa-unggah" not in sys.argv
    if len(args) != 2 or args[0] not in ("patch", "minor", "major", "sama"):
        sys.exit(__doc__)
    level, notes = args
    os.chdir(os.path.dirname(os.path.abspath(__file__)))
    if upload:  # gagal di awal bila belum login, versi belum berubah
        run("gh", "auth", "status", capture_output=True)
        if not os.path.exists(PICTURE):  # tiap update menunjukkan bedanya ke pemain
            sys.exit("Belum ada gambar sebelum/sesudah: " + PICTURE)
    if notes == "-":  # pakai catatan versi sekarang yang sudah ada di CHANGELOG.md
        current = re.search(r'config/version="([^"]+)"', read("project.godot")).group(1)
        entry_ = read("CHANGELOG.md").split(f"## {current} ")[1].split("\n## ")[0]
        notes = "; ".join(line[2:] for line in entry_.splitlines() if line.startswith("- "))
    if notes == "baru":
        notes = "; ".join(f'{f["sebelum"]} => {f["sesudah"]}' for f in json.loads(read("baru.json"))["fitur"])
    key = dict(line.split("=", 1) for line in read("kunci/keystore.properties").split())

    test = subprocess.run([GODOT, "--headless", "--path", ".", "--script", "tests.gd"],
                          capture_output=True, text=True, timeout=900)
    if "GAGAL: 0" not in test.stdout or test.returncode != 0:
        sys.exit(test.stdout + test.stderr + "\nTes gagal, rilis dibatalkan.")

    boot = subprocess.run([GODOT, "--headless", "--path", ".", "--quit-after", "120"], capture_output=True, text=True, timeout=300)
    if "SCRIPT ERROR" in boot.stdout + boot.stderr:  # tes aturan tidak menyentuh layar
        sys.exit(boot.stdout + boot.stderr + "\nGame gagal dibuka, rilis dibatalkan.")

    before = {p: read(p) for p in FILES}
    old = re.search(r'config/version="([^"]+)"', before["project.godot"]).group(1)
    a, b, c = map(int, old.split("."))
    a, b, c = {"major": (a + 1, 0, 0), "minor": (a, b + 1, 0), "patch": (a, b, c + 1), "sama": (a, b, c)}[level]
    version, code = f"{a}.{b}.{c}", a * 10000 + b * 100 + c  # versionCode selalu naik
    apk = f"rilis/RimbaTycoon-v{version}.apk" if upload else "build/uji.apk"  # build lokal tidak menimpa APK rilis
    if upload:
        check_docs(version)
    try:
        write("project.godot", re.sub(r'config/version="[^"]+"', f'config/version="{version}"', before["project.godot"]))
        preset = re.sub(r"version/code=\d+", f"version/code={code}", before["export_presets.cfg"])
        write("export_presets.cfg", re.sub(r'version/name="[^"]+"', f'version/name="{version}"', preset))
        os.makedirs("build", exist_ok=True)
        os.makedirs("rilis", exist_ok=True)
        open("rilis/.gdignore", "a").close()
        env = dict(os.environ,
                   GRADLE_OPTS="-Dorg.gradle.daemon=false",  # daemon yang tertinggal membuat ekspor menggantung
                   GODOT_ANDROID_KEYSTORE_RELEASE_PATH=os.path.abspath("kunci/rimba.keystore"),
                   GODOT_ANDROID_KEYSTORE_RELEASE_USER=key["alias"],
                   GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=key["password"])
        # ditulis sebelum build: riwayat ikut tampil di dalam game. Catatan dipisah "; " jadi butir.
        head, *old_entries = re.split(r"\n+(?=## )", before["CHANGELOG.md"].rstrip())
        kept = [e for e in old_entries if not e.startswith(f"## {version} ")]
        entry = f"## {version} ({datetime.date.today()})\n- " + "\n- ".join(notes.split("; "))
        if upload:  # build lokal tidak boleh menimpa catatan versi
            write("CHANGELOG.md", "\n\n".join([head, entry] + kept) + "\n")
        if os.path.exists(apk):
            os.remove(apk)
        days = "Senin Selasa Rabu Kamis Jumat Sabtu Minggu".split()
        now = datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=7)))
        stamp = f"{days[now.weekday()]}, {now:%d/%m/%Y %H:%M} WIB"  # footer versi di menu
        write("main.gd", re.sub(r'const UPDATED := "[^"]*"', f'const UPDATED := "{stamp}"', before["main.gd"]))
        if upload:  # tanggal panduan sama dengan footer menu
            write(GUIDE, re.sub(r"Terakhir diubah: [^\n]*?WIB", f"Terakhir diubah: {stamp}", before[GUIDE], count=1))
        run(sys.executable, "alat/siapkan_android.py")  # cetakan Gradle + kode notifikasi
        run(GODOT, "--headless", "--path", ".", "--export-release", "Android", apk,
            env=env, timeout=1200)
        if not os.path.exists(apk):
            raise RuntimeError("APK tidak terbentuk")
        aab = "../versi play store.aab"  # untuk diunggah ke Play Console: tanpa donasi dan update sendiri
        if os.path.exists(aab):
            os.remove(aab)
        run(GODOT, "--headless", "--path", ".", "--export-release", "Play", aab, env=env, timeout=1200)
        if not os.path.exists(aab):
            raise RuntimeError("AAB Play Store tidak terbentuk")
    except BaseException:
        for p, text in before.items():
            write(p, text)
        raise
    os.makedirs("build", exist_ok=True)
    if upload:
        shutil.copyfile(apk, "build/rimba.apk")

    print(f"versi {version} (kode {code}), {os.path.getsize(apk) / 1048576:.1f} MB: {apk}")

    if upload:
        shutil.copyfile(apk, "rilis/RimbaTycoon.apk")  # nama tetap: tautan QR di video promosi
        shutil.copyfile(PICTURE, "rilis/sebelum-sesudah.jpg")
        extra = []
        if os.path.exists("../VIDEO-FITUR.mp4"):  # video fitur baru (python alat/video.py)
            shutil.copyfile("../VIDEO-FITUR.mp4", "rilis/video-fitur.mp4")
            extra = ["rilis/video-fitur.mp4"]
        run("gh", "release", "create", f"v{version}", apk, "rilis/RimbaTycoon.apk", "rilis/sebelum-sesudah.jpg", *extra, "--repo", REPO,
            "--title", f"Rimba Tycoon {version}", "--notes", notes)
        os.replace(PICTURE, f"riwayat/v{version}.jpg")
        run("git", "add", "-A", ".", GUIDE)  # folder godot/ dan panduan
        if subprocess.run(["git", "diff", "--cached", "--quiet"]).returncode:
            run("git", "commit", "-q", "-m",
                f"release: v{version} - {notes}" + os.environ.get("COMMIT_TRAILER", ""))
        run("git", "push", "-q")
        print(f"terbit: https://github.com/{REPO}/releases/tag/v{version}")
        sys.path.insert(0, "alat")
        import web  # versi web ikut versi yang sama
        web.main(True, f"v{version}")


if __name__ == "__main__":
    main()
