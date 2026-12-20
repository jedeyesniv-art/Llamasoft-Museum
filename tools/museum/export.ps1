# The museum's program for a play folder / release: build\museum\museum.exe (Godot's export of src\museum, the
# project's files packed inside it; export_presets.cfg "Windows Desktop"). The museum is the Collection's attachment:
# tools\package_collection.ps1 -Edition museum puts it in the play folder's museum\ with its own files (museum\files)
# and finds everything else through the Collection (src\museum\paths.gd).
# Needs Godot 4.8 and its Windows export templates in third_party\godot (bash tools/get_third_party.sh); the templates
# are put where Godot looks for them (%APPDATA%\Godot\export_templates\4.8.stable) when they aren't there.
# Usage: powershell -ExecutionPolicy Bypass -File tools\museum\export.ps1
$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$godot = Join-Path $repo "third_party\godot\Godot_v4.8-stable_win64_console.exe"
$templates = Join-Path $repo "third_party\godot\templates"
if (-not (Test-Path $godot)) { Write-Error "no Godot: bash tools/get_third_party.sh" }
if (-not (Test-Path (Join-Path $templates "windows_release_x86_64.exe"))) { Write-Error "no export templates: bash tools/get_third_party.sh" }
$version = (Get-Content (Join-Path $templates "version.txt") -Raw).Trim()
$installed = Join-Path $env:APPDATA "Godot\export_templates\$version"
New-Item -ItemType Directory -Force $installed | Out-Null
foreach ($f in Get-ChildItem $templates) {
    $there = Join-Path $installed $f.Name
    if (-not (Test-Path $there) -or (Get-Item $there).Length -ne $f.Length) { Copy-Item $f.FullName $there -Force }
}
$project = Join-Path $repo "src\museum"
$out = Join-Path $repo "build\museum"
New-Item -ItemType Directory -Force $out | Out-Null
$log = Join-Path $out "export.log"
& $godot --headless --path $project --import 2>&1 | Out-File $log -Encoding utf8
& $godot --headless --path $project --export-release "Windows Desktop" (Join-Path $out "museum.exe") 2>&1 | Out-File $log -Append -Encoding utf8
if ($LASTEXITCODE -ne 0 -or -not (Test-Path (Join-Path $out "museum.exe"))) { Write-Error "the export failed: see $log" }
Write-Host ("build\museum\museum.exe: {0:N0} MB" -f ((Get-Item (Join-Path $out "museum.exe")).Length / 1MB))
