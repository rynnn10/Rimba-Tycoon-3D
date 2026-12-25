# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

"Rimba Tycoon" v3 — Android arcade tree-chopping game in Godot 4.7.2 (GDScript, GL Compatibility), in `godot/`. `DATA GAME/` (Three.js) and `android-app/` (WebView) are the frozen v2.3.0 archive: do not edit them unless asked.

## Commands (run inside `godot/`)

```
godot --path .                                   # play on PC
godot --headless --path . --script tests.gd      # rule tests, must print GAGAL: 0
godot --path . alat/foto.tscn -- <out-folder>    # screenshots of main screens
python alat/video.py                              # feature video -> ../VIDEO-FITUR.mp4
python rilis.py sama "x" --tanpa-unggah          # local signed APK: build/rimba.apk
python rilis.py patch|minor|major "before => after; ..."   # publishes; do it after every change
```
Godot is at `~/Godot472/bin/Godot_v4.7.2-stable_win64_console.exe`.

## Layout

- `game.gd` — pure rules: one Dictionary `s`, all changes through `apply()`. Add a check in `tests.gd` for rule changes.
- `data.gd` — all tables (foes, themes, items, characters, shop, missions). `meta.gd` — pure profile logic (coins, shop, missions, board), saved in `Sfx.opt.profile`. `screens.gd` — shop/mission/character/record popups.
- `puzzle.gd` — adventure puzzles (pure, used by `game.gd` mode "tualang"; maps in `data.gd` `MAPS`). Other modes: `latih` (try a character), `ajar` (tutorial), `desa` (safe village), `raya` (weekly world boss), and co-op boss = `buru` with `s.coop` players (boss HP is max minus every seat's reported `dmg`).
- Bump `Game.SAVE_FMT` whenever the shape of `game.s` changes (old "Lanjutkan" saves are then dropped).
- Keep 3D MSAA off on mobile (`msaa_3d.mobile=0`): Godot 4.7.2 leaks native memory on Android with it (godot#126228).
- `mabar.gd` (race on a shared seed, host keeps the seat list), `net.gd` + `fire.gd` (LAN ENet / Firebase, copied from Nusapoli), `social.gd` (profile, friends, lobby). `server.txt` holds the database host: gitignored, never commit.
- `gas/Code.gs` — profile/friend server (Apps Script, deploy with clasp); its URL is in `server_gas.txt` (gitignored, never commit). `../SIMULASI-HP.bat` opens two phone-sized windows.
- `../PANDUAN-GAME.md` — full game design/system doc (see the working agreement below). `barang.gd` builds the 3D item shapes.
- `hias.gd` (button decoration, loading animation, minimap), `fx.gd` (3D effects and jurus animations), `panduan.gd` (in-game illustrated guide), `lapor.gd` (why the app closed by itself). `alat/foto.gd` keeps `Social.URL` empty so screenshots never send data.
- Popups: always build with `main.popup()` (fixed header, scrolling body, `_footer()` for action buttons); add new ones to `alat/uji_popup.gd` (5 screen sizes, run by `tests.gd`).
- `link.gd` — Mabar invite links (build, parse, read the incoming intent). `../web/` — landing page (live in the releases repo's Pages) + our assetlinks entry (merged into `rynnn10.github.io`, which also serves another app: never overwrite it).
- `lokasi.gd` — province/city from Android GPS via JavaClassWrapper.
- Server test (no network): `node godot/alat/uji_server.js`, must print SERVER GAGAL: 0.
- Server changes: `cd gas; clasp push -f; clasp deploy -i <existing deployment id>` (keeps the URL).
- Mode LIVE (TikTok, build uji): `live.gd` (WebSocket client, queue, `Live.check`, `live.json` store) lives only while the BIASA|LIVE switch is on LIVE; `game.gd` `_live()` is the only entry (`apply({"t":"live",...})`, effect names in `Game.LIVE_FX`); `main.gd` swaps `profile` for a copy in LIVE rounds (`live_run`, `real_profile`, restored in `show_menu`) and `save_profile`/`keep`/`forget`/`Social.sync_profile` are guarded. `../live-server/` (Node/TypeScript, not in the APK): `npm test`, `npm run check`; effect rules in `live-server/config/efek.json`. Tests: `tests.gd` `_uji_527`, `alat/uji_ui.gd -- --live` (6th parallel process), server `npm test`.
- Account sync: `social.gd` `pull`/`backup`/`adopt` with `Sfx.opt.sync`; `gas/Code.gs` `backup` refuses a stale `base`. Play Store build = export preset "Play" (feature `playstore`, `Update.play_store()`): no donation, no self-update; `rilis.py` writes `../versi play store.aab`.
- Google login: `alat/login/index.html` (published to `login/` by `web.py`) -> `Code.gs` `glogin` gives a one-time code -> game `claim`; `game` parameter keeps other games separate. `GOOGLE_CLIENT_ID` in `Code.gs`.
- `alat/web.py` — exports the "Web" preset to `build/web`; `--unggah` puts it in `play/` of the releases repo (`rilis.py` calls it). Guard Android-only features with `OS.has_feature("web")`.
- `world.gd` — 3D view only. `main.gd` — menu, HUD, touch controls, popups (settings, complaint, history).
- `update.gd` — auto update from GitHub Releases (`rynnn10/rimba-tycoon-rilis`), share APK, WhatsApp complaint.
- `sfx.gd` — sound, music, saved options and records. `alat/tutorial.gd` — records `media/cara-update.ogv`.
- `CHANGELOG.md` — read by the in-game history popup; `before => after` bullets show as two columns.
- `riwayat/berikut.jpg` — before/after picture, required for each published release.
- `baru.json` — this release's feature list (read by Info Game, Cara main, video and `rilis.py`); update it and add one `_seg_<id>()` per feature in `alat/video.gd`, run `python alat/video.py`, then `rilis.py minor baru` (it refuses if docs or video lag behind). The one file `VIDEO-FITUR.mp4` sits in the project root next to `PANDUAN-GAME.md`, is overwritten each update and is gitignored.
- `alat/ukur.tscn` — measures FPS, draw calls, memory per screen on PC (`godot --disable-vsync --path . alat/ukur.tscn`, `-- hemat` for the low preset). `../CHECKLIST-UJI-HP.md` — manual phone test sheet.
- `alat/simulasi.gd` — old vs smart bot play `game.gd` headless and print a markdown table (`-- ekonomi` for coin numbers); not a substitute for human playtests.
- Online rooms share one Firebase database with other apps: keep `Net.ROOM_VER`.
- `kunci/` — signing keystore, never commit.

- Phone work over wireless debugging: give every `adb` command a timeout. If the connection drops, stop the phone steps at once and carry on with the release (it does not need the phone).

## Feature video rules (every release)
- `baru.json` is the only feature list: one real segment per item (1:1), nothing merged or dropped; subtitles and chips never promise what is not on screen.
- Intro card: 2–2.5 s (N≤2) or 3–4.5 s (N≥3), fully opaque at frame 0. Outro 2–3 s, same chip grid, `© 2026 Riyan`. No empty subtitle bar; chips centred with no empty slot.
- Segment length: toggle/label 4–6 s, popup 6–8 s, gameplay 8–14 s. Every segment shows a real action (tap, flip, scroll, play), never a frozen popup; show simulated OS/network parts and say so.
- Subtitle: `[i/N] title` + one line (≤80 chars) for what is visible now; change or hide it when the scene changes. It must not cover footer, FPS or the "Ambil semua" strip.
- Use a believable profile that matches the feature (beginner vs endgame). Music fades in 0.5 s and out 1–1.5 s; real game SFX.
- Output `../VIDEO-FITUR.mp4`: H.264 yuv420p + AAC, +faststart, 1280×720. `alat/video.py` checks this; `rilis.py` refuses if it did not pass.
- After recording, report version, length, size, the segment table and the check results.

The same release workflow as Nusapoli (`E:\NGODING\BALAJAR GAME\APK GAME MONOPOLI`).

The version lives in `project.godot` `config/version`; `rilis.py` bumps it and stamps `UPDATED` in `main.gd` (menu footer).

## Working agreement (always follow, every session)

- **Always release**: after every change (tests passing), commit, push, and publish with `godot/rilis.py` without asking. Major/big changes still need asking first.
- **Always install to the phone**: right after each release, `adb install -r godot/build/rimba.apk` over wireless debugging (find the device with `adb mdns services`; every `adb` command with a timeout). Do not open the app. If the phone is not reachable, say so and carry on.
- **Update the game guide**: every update to the game adds the full explanation of what changed (how to play it, how it works, new numbers and prices) to `PANDUAN-GAME.md`, bumps the version in its title and its "Terakhir diubah" date, and fixes any older sentence the change made wrong. Do this before releasing.
- **Report changes**: after any code edit, tell the user exactly which file(s)/function(s) changed. Never a silent diff.
- **Beep on finish**: after finishing executing a code task, beep 3x on the user's laptop. In PowerShell: `1..3 | ForEach-Object { [console]::beep(1000,300); Start-Sleep -Milliseconds 150 }`.
- **Timestamp every update**: stamp each changed file with a comment header showing day, date, time (WIB), e.g. `// Update terakhir: Kamis, 02/07/2026 10:06 WIB` (same style as `android-app/MainActivity.kt` in the DASHBOARD-TANGKAPAN-NGENGAT reference project). This is NOT just a source comment — the game itself must show a visible footer (menu footer in `godot/main.gd`, driven by `config/version` and the `UPDATED` constant) with the current version number and last-updated date/time, so the user can see it in the running app (web and APK) without opening the code.
- **Version bump every change** — keep a version string (e.g. a `VERSION` constant) and bump it:
  - patch (`1.0.0` → `1.0.1`): small fix/tweak
  - minor (`1.0.x` → `1.1.0`): medium feature/change
  - major (`1.x.x` → `2.0.0`): big/breaking change
- **Ask before big changes**: for anything major-version-sized (architecture change, removing/replacing a system, new platform target), stop and ask the user first or present options — don't just do it.
- **Report in plain/simple language**: after executing code, summarize results in very simple, easy-to-understand language, and always list which code/files were changed.
