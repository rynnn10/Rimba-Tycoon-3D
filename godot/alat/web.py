# Update terakhir: Jumat, 25/12/2026 17:53 WIB
"""Ekspor versi web ke build/web. Dengan --unggah: salin ke folder play/ di repo rilis (GitHub Pages)."""
import os, shutil, subprocess, sys

GODOT = os.path.expanduser("~/Godot472/bin/Godot_v4.7.2-stable_win64_console.exe")
REPO = "rynnn10/rimba-tycoon-rilis"


def main(upload=False, version=""):
    os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    shutil.rmtree("build/web", ignore_errors=True)
    os.makedirs("build/web")
    subprocess.run([GODOT, "--headless", "--path", ".", "--export-release", "Web", "build/web/index.html"], check=True, timeout=900)
    missing = [f for f in ("index.html", "index.wasm", "index.pck", "index.js") if not os.path.exists("build/web/" + f)]
    if missing:
        sys.exit("Ekspor web gagal: " + ", ".join(missing))
    if not upload:
        return
    site = "build/situs"
    if not os.path.exists(site + "/.git"):
        subprocess.run(["gh", "repo", "clone", REPO, site, "--", "--depth", "1"], check=True)
    subprocess.run(["git", "-C", site, "pull", "-q", "--ff-only"], check=True)
    shutil.rmtree(site + "/play", ignore_errors=True)
    shutil.copytree("build/web", site + "/play")
    os.makedirs(site + "/login", exist_ok=True)  # halaman "Masuk dengan Google"
    page = open("alat/login/index.html", encoding="utf-8").read()
    server = open("server_gas.txt", encoding="utf-8").read().strip()  # alamat ini sudah ada di dalam index.pck web
    open(site + "/login/index.html", "w", encoding="utf-8", newline="\n").write(page.replace("__SERVER__", server))
    subprocess.run(["git", "-C", site, "add", "-A", "play", "login"], check=True)
    if subprocess.run(["git", "-C", site, "diff", "--cached", "--quiet"]).returncode:
        subprocess.run(["git", "-C", site, "commit", "-q", "-m", "web: " + (version or "build") + os.environ.get("COMMIT_TRAILER", "")], check=True)
        subprocess.run(["git", "-C", site, "push", "-q"], check=True)
    print("web: https://rynnn10.github.io/rimba-tycoon-rilis/play/")


if __name__ == "__main__":
    main("--unggah" in sys.argv)
