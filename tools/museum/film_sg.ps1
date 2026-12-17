# The museum's Space Giraffe film (room6.gd: the TV while a handheld is played in its room - Space Giraffe waits then).
# It STARTS SPACE GIRAFFE THROUGH STEAM on the screen (Steam 27800): ask the owner first.
#   & tools\museum\film_sg.ps1 [-EncodeOnly]   (-EncodeOnly: the frames there, no game)
# The museum walks into Space Giraffe's room (--x=warp16,sg,sgfilm,nointro): from 10 s after Space Giraffe's first
# pictures every 2nd one of its attract mode is saved (room6.gd SG_FILM_FRAMES: 900 - 30 s at 30 a second) into
# Museum\film\space_giraffe\; then Godot writes them forwards as Museum\loops\space_giraffe.ogv (src\museum\film.tscn,
# --forward). Never shipped (the player's own game).
param([switch]$EncodeOnly)
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$frames_dir = "$root\Museum\film\space_giraffe"
$godot = "$root\third_party\godot\Godot_v4.8-stable_win64_console.exe"
if (-not $EncodeOnly) {
  if (Test-Path $frames_dir) { Remove-Item "$frames_dir\*" -Force }
  $p = Start-Process $godot -PassThru -ArgumentList @("--path", "`"$root\src\museum`"", "--", "--x=warp16,sg,sgfilm,nointro",
        "--quit-after=30000", "--userdata=`"$root\logs\film_sg`"")
  $t0 = Get-Date
  $ok = $false
  while (((Get-Date) - $t0).TotalSeconds -lt 300) {
    if (Test-Path "$frames_dir\done.txt") { $ok = $true; break }
    if ($p.HasExited) { break }
    Start-Sleep -Milliseconds 500
  }
  "frames: $((Get-ChildItem "$frames_dir\film_*.png" -ErrorAction SilentlyContinue).Count) in $([int]((Get-Date) - $t0).TotalSeconds) s"
  if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }   # (Space Giraffe goes when the museum's link does)
  if (-not $ok) { "no film: the museum's log in logs\film_sg"; exit 1 }
}
New-Item -ItemType Directory -Force "$root\Museum\loops" | Out-Null
# (for this encode only, an override.cfg: the writer's window the frames' size, a high bitrate - as film_neonrev.ps1)
$size = python -I -c "import sys, glob; from PIL import Image; print('%d %d' % Image.open(sorted(glob.glob(sys.argv[1] + '/film_*.png'))[0]).size)" $frames_dir
$w, $h = $size.Split(" ")
$override = "$root\src\museum\override.cfg"
Set-Content $override @("[display]", "window/size/viewport_width.movie=$w", "window/size/viewport_height.movie=$h",
  "window/size/viewport_width=$w", "window/size/viewport_height=$h", "", "[editor]", "movie_writer/video_quality=1.0",
  "movie_writer/ogv/encoding_speed=0", "movie_writer/ogv/keyframe_interval=30") -Encoding ascii
try {
& $godot --path "$root\src\museum" res://film.tscn --resolution "${w}x$h" --write-movie "$root\Museum\loops\space_giraffe.ogv" --fixed-fps 30 -- "--frames=$frames_dir" "--forward"
} finally { Remove-Item $override -ErrorAction SilentlyContinue }
"film: Museum\loops\space_giraffe.ogv"
