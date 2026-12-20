"""Tangkapan layar dan galat dari HP lewat debug nirkabel. Setiap perintah adb dibatasi waktunya;
begitu putus, langsung berhenti.

  python alat/uji_hp.py <folder> [nama ...]     # satu tangkapan per nama, tekan Enter di antaranya
  python alat/uji_hp.py <folder> --apk build/uji.apk
"""
import os, subprocess, sys

ADB = os.environ.get("ADB", "C:/Android/platform-tools/adb.exe")


def adb(*args, limit=10):
    try:
        r = subprocess.run([ADB, *args], capture_output=True, timeout=limit)
    except subprocess.TimeoutExpired:
        sys.exit("HP tidak menjawab dalam %d detik. Langkah HP dihentikan." % limit)
    if r.returncode:
        sys.exit("Sambungan HP bermasalah: " + r.stderr.decode(errors="replace").strip())
    return r.stdout


def main():
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    folder, names = args[0], args[1:] or ["layar"]
    os.makedirs(folder, exist_ok=True)
    if not adb("devices", limit=5).decode().strip().splitlines()[1:]:
        sys.exit("Tidak ada HP tersambung.")
    if names[0] == "--apk":
        adb("install", "-r", names[1], limit=120)
        print("terpasang:", names[1])
        return
    for i, name in enumerate(names):
        if i:
            input("Buka layar '%s' di HP, lalu tekan Enter..." % name)
        with open(os.path.join(folder, name + ".png"), "wb") as f:
            f.write(adb("exec-out", "screencap", "-p"))
        print("tersimpan:", name)
    log = adb("logcat", "-d").decode(errors="replace")
    bad = [l for l in log.splitlines() if "SCRIPT ERROR" in l or "FATAL EXCEPTION" in l]
    print("galat di log:", len(bad))
    for line in bad[:10]:
        print(line)


if __name__ == "__main__":
    main()
