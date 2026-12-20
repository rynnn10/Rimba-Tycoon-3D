# Update terakhir: Minggu, 20/12/2026 10:15 WIB
"""Siapkan folder android/build (cetakan Gradle Godot) dan sisipkan kode Java milik game. Aman dijalankan berulang."""
import io, os, shutil, zipfile

os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VERSION = "4.7.2.stable"
TEMPLATES = os.path.expanduser("~/Godot472/dl/templates.tpz")
BUILD = "android/build"
RECEIVER = '        <receiver android:name="com.rimba.tycoon.Pengingat" android:exported="false" />\n\n'

if not os.path.exists(BUILD + "/build.gradle"):
    with zipfile.ZipFile(TEMPLATES) as outer, outer.open("templates/android_source.zip") as inner:
        zipfile.ZipFile(io.BytesIO(inner.read())).extractall(BUILD)
    io.open("android/.build_version", "w").write(VERSION)
    io.open(BUILD + "/.gdignore", "w").close()

target = BUILD + "/src/main/java/com/rimba/tycoon"
os.makedirs(target, exist_ok=True)
shutil.copy("alat/android/Pengingat.java", target)
path = BUILD + "/src/main/AndroidManifest.xml"
text = io.open(path, encoding="utf-8").read()
if "Pengingat" not in text:
    assert text.count("    </application>") == 1
    io.open(path, "w", encoding="utf-8", newline="\n").write(text.replace("    </application>", RECEIVER + "    </application>"))

props = BUILD + "/gradle.properties"  # cache dan paralel mempercepat build ulang; daemon tetap mati (ekspor bisa menggantung)
text = io.open(props, encoding="utf-8").read()
for line in ("org.gradle.caching=true", "org.gradle.parallel=true"):
    if "\n" + line not in text:
        text = text.rstrip("\n") + "\n" + line + "\n"
io.open(props, "w", encoding="utf-8", newline="\n").write(text)
