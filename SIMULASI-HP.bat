@echo off
rem Dua "HP" di laptop untuk mencoba main dan mabar. Tetikus = jari. Bila lawannya HP asli, tutup jendela HP 2.
cd /d "%~dp0godot"
set GODOT=%USERPROFILE%\Godot472\bin\Godot_v4.7.2-stable_win64.exe
start "" "%GODOT%" --path . --resolution 760x342 --position 0,40 -- hp=1
start "" "%GODOT%" --path . --resolution 760x342 --position 770,420 -- hp=2
