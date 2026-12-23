@echo off
rem The museum in a PC headset (src\museum\vr.gd), with its controllers or a pad. Start the headset's own software
rem first (SteamVR, Meta Quest Link, ...). Experimental: never tried in a real headset.
start "" "%~dp0third_party\godot\Godot_v4.8-stable_win64.exe" --xr-mode on --path "%~dp0src\museum" -- --x=vr
