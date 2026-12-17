# The museum's Neon Rev film (room7.gd: the Gridrunner Revolution hall's curved wall): one Neon scene filmed from the
# player's own Gridrunner Revolution (Steam 27810 - it starts the game on the screen: ask the owner first).
#   & tools\museum\film_neonrev.ps1 [-Scene 25] [-Frames 240] [-Step 2] [-EncodeOnly]   (-EncodeOnly: the frames there, no game)
# Puts Neon Rev's DLL (build\lightsynth\Neon Rev\d3d9.dll, built by src\lightsynth\neonrev\build.bat) in the game's
# folder (what was there kept and put back), adds the film settings to neonrev.txt for the run (film_scene: the DLL
# picks the scene at 10 s and saves every Step-th frame from 16 s), waits for the frames, closes the game. The frames
# land in Museum\film\neonrev_<scene>\; then Godot writes them forwards and backwards as Museum\loops\neonrev_<scene>.ogv
# (src\museum\film.tscn, its movie writer: 30 a second - at Step 2 the scene's own speed). Never shipped.
param([int]$Scene = 25, [int]$Frames = 240, [int]$Step = 2, [switch]$EncodeOnly,
      [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\GridRunner Revolution")
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$d = $GameDir
$frames_dir = "$root\Museum\film\neonrev_$Scene"
if (-not $EncodeOnly) {
if (Get-Process GridRunnerRev_PC -ErrorAction SilentlyContinue) { "the game is running - close it first"; exit 1 }
$dll = "$root\build\lightsynth\Neon Rev\d3d9.dll"
if (-not (Test-Path $dll)) { "build Neon Rev first (src\lightsynth\neonrev\build.bat)"; exit 1 }
if (Test-Path $frames_dir) { Remove-Item "$frames_dir\*" -Force }
New-Item -ItemType Directory -Force $frames_dir | Out-Null
$live = "$d\d3d9.dll"; $kept = "$d\d3d9.dll.before-neonrev"; $none = "$d\d3d9.dll.before-neonrev-none"
if (-not (Test-Path $kept) -and -not (Test-Path $none)) {
  if (Test-Path $live) { Copy-Item $live $kept } else { New-Item -ItemType File $none | Out-Null }
}
Copy-Item $dll $live -Force -ErrorAction Stop
New-Item -ItemType File "$d\neonrev_bat.txt" -Force | Out-Null   # (a run of ours, not a leftover: CLAUDE.md "Leftovers")
$txt = "$d\neonrev.txt"
$before = if (Test-Path $txt) { @(Get-Content $txt) } else { $null }
Add-Content $txt @("auto_change = off", "show_scene = 0", "film_scene = $Scene", "film_frames = $Frames",
                   "film_step = $Step", "film_dir = $frames_dir") -Encoding ascii
$ok = $false
try {
  Start-Process "steam://rungameid/27810"
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt 240) {
    if (Test-Path "$frames_dir\done.txt") { $ok = $true; break }
    Start-Sleep -Milliseconds 500
  }
  "frames: $((Get-ChildItem "$frames_dir\film_*.bmp" -ErrorAction SilentlyContinue).Count) in $([int]((Get-Date) - $t0).TotalSeconds) s"
} finally {
  Get-Process GridRunnerRev_PC -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep 2
  if ($null -eq $before) { Remove-Item $txt -ErrorAction SilentlyContinue } else { Set-Content $txt $before -Encoding ascii }
  if (Test-Path $kept) { Copy-Item $kept $live -Force; Remove-Item $kept }
  elseif (Test-Path $none) { Remove-Item $live; Remove-Item $none }
  Remove-Item "$d\neonrev_bat.txt" -ErrorAction SilentlyContinue
  Copy-Item "$d\neonrev.log" "$frames_dir\neonrev.log" -ErrorAction SilentlyContinue
}
if (-not $ok) { "no film: see $frames_dir\neonrev.log"; exit 1 }
}
# (the DLL's BMPs are top-down, which Godot's loader refuses: as PNGs, the BMPs then removed)
python -I -c "import sys, glob, os; from PIL import Image; [(Image.open(f).convert('RGB').save(f[:-4] + '.png'), os.remove(f)) for f in sorted(glob.glob(os.path.join(sys.argv[1], 'film_*.bmp')))]" $frames_dir
$godot = "$root\third_party\godot\Godot_v4.8-stable_win64_console.exe"
New-Item -ItemType Directory -Force "$root\Museum\loops" | Out-Null
# (for this encode only, an override.cfg: the writer's window the frames' size - project.godot's .movie size is the
# hall loops' 960 x 720 - and a high bitrate: quality 1, the slowest Theora encoding, a keyframe each second)
$size = python -I -c "import sys, glob; from PIL import Image; print('%d %d' % Image.open(sorted(glob.glob(sys.argv[1] + '/film_*.png'))[0]).size)" $frames_dir
$w, $h = $size.Split(" ")
$override = "$root\src\museum\override.cfg"
Set-Content $override @("[display]", "window/size/viewport_width.movie=$w", "window/size/viewport_height.movie=$h",
  "window/size/viewport_width=$w", "window/size/viewport_height=$h", "", "[editor]", "movie_writer/video_quality=1.0",
  "movie_writer/ogv/encoding_speed=0", "movie_writer/ogv/keyframe_interval=30") -Encoding ascii
try {
& $godot --path "$root\src\museum" res://film.tscn --resolution "${w}x$h" --write-movie "$root\Museum\loops\neonrev_$Scene.ogv" --fixed-fps 30 -- "--frames=$frames_dir"
} finally { Remove-Item $override -ErrorAction SilentlyContinue }
python -I "$root\tools\museum\film_light.py" $frames_dir "$root\Museum\loops\neonrev_$Scene.light.json"   # (its light: room7.gd)
"film: Museum\loops\neonrev_$Scene.ogv"
