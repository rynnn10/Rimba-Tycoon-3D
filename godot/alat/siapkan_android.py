# Update terakhir: Minggu, 20/12/2026 18:27 WIB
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

# Tautan undangan membuka game yang sudah terpasang (link.gd membacanya).
FILTER = """            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="rimbatycoon" android:host="join" />
            </intent-filter>
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="https" android:host="rynnn10.github.io" android:pathPrefix="/rimba-tycoon-rilis/join" />
            </intent-filter>
"""
# Alias SENDIRI: filter di alias peluncur dibuang saat manifest digabung (Godot menandainya "atribut saja").
ALIAS = """        <activity-alias
            android:name="com.rimba.tycoon.Tautan"
            android:targetActivity="com.godot.game.GodotApp"
            android:exported="true">
""" + FILTER + """        </activity-alias>

"""
text = io.open(path, encoding="utf-8").read()
if "com.rimba.tycoon.Tautan" not in text:
    assert text.count("    </application>") == 1
    io.open(path, "w", encoding="utf-8", newline="\n").write(text.replace("    </application>", ALIAS + "    </application>"))

props = BUILD + "/gradle.properties"  # cache dan paralel mempercepat build ulang; daemon tetap mati (ekspor bisa menggantung)
text = io.open(props, encoding="utf-8").read()
for line in ("org.gradle.caching=true", "org.gradle.parallel=true"):
    if "\n" + line not in text:
        text = text.rstrip("\n") + "\n" + line + "\n"
io.open(props, "w", encoding="utf-8", newline="\n").write(text)
