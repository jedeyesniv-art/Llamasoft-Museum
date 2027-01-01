# Builds and refreshes the TEST folder of Llamasoft Museum (src/collection.h; owner 2026-12-17). ONE folder,
# C:\JohnGames\LlamasoftMuseumTest (since 2026-12-28: the play copy, ...\LlamasoftMuseumCollection, is the real
# release and only its own updater changes it - this script refuses a folder with an installed.tsv), in either edition (owner 2026-12-20: the museum "should be a subfolder of
# LlamasoftMuseumCollection - it's part of it, I want the install to be clean and self contained"):
#   -Edition collection   the Collection alone: the launcher and every game (a museum there before is taken out)
#   -Edition museum       the Collection + the museum in its museum\ folder (Back > Walk the museum)
# A play folder is the owner's own copy, for their own devices (the Steam Deck): it holds every game file - never
# publish it. -Release makes the PUBLIC package instead (dist\release\<name>\ + a dated zip): only the "ship" game
# files (res/gamefiles.tsv), no userdata; it refuses to finish if anything else got in.
#
# -Private makes a copy to hand to someone in person (owner 2026-12-23: Jeff and Giles at Llamasoft - "all games / BIOS
# included ... I don't want to send them on a scavenger hunt"): dist\private\<name>\ + a zip, every game file and
# firmware, no userdata, nothing personal (checked). Never published.
#
# THE LAYOUT (owner 2026-12-22: the exe, Game Files, README and one folder for everything else):
#   LlamasoftMuseum.exe        the launcher (build\llamasoft.exe)
#   README.txt                 how to start, Steam Deck steps
#   Game Files\                for files added later (the launcher sorts them into library\ at each start): never emptied
#   Collection\                everything else (src/collection.h kInside; gamefiles.cpp Inside), laid out as build\ is -
#                              every program finds the others by its place among them. In it:
#   retro8.exe                 the 8-bit games (emulated + native); cores\ system\ roms\ its cores, their files, ROMs
#   llamatron.exe d2k.exe      Llamasoft on the Atari (ST / STE / TT / Falcon; Defender 2000) + d2k_art\
#   sgr.exe                    Super Gridrunner (ST + Amiga)
#   grpp\ grrev\ ma\           Gridrunner++, the Revolution / Gridrunner 2018 helpers (copied beside the Steam games)
#   introskip\                 Akka Arrh's and I, Robot's helper (their intros run through fast; beside the Steam games)
#   touchhle\ mrvr\            the Minotaur Project (touchHLE), Minotaur Rescue VR's helper
#   lightsynth\                the Lightsynth Collection's programs (Neon's core is taken from the dashboard at start)
#   tempest\                   the Tempest Collection's programs (the Vita's firmware is linked in at start)
#   pcvm\                      Deflex / Hover Bovver 2's OpenPTC
#   museum\ vrexhibit\         (museum edition) the museum exported from Godot (tools\museum\export.ps1), the VR
#                              games' exhibit helpers. The museum is the Collection's attachment: museum\museum.exe
#                              finds every program, game file, cover and save through this folder (src\museum\
#                              paths.gd); museum\files\ = its own (Museum\ hard-linked: textures, models, films, less
#                              the old VR copies) + the few res\ files it reads (its font, the iPad's face, disk labels)
#   musicbox.exe               (museum edition) the games' own music for the museum's music picker
#   filmbox.exe                (museum edition) plays Heart of Neon in the holodeck's theatre (src/filmbox)
#   starter.exe                (museum edition) starts the museum's programs for it (src/starter)
#   vcruntime140.dll ...       Microsoft's Visual C++ runtime beside the programs built with it (touchHLE, Vita3K,
#                              Tempest's sound library, Neon): a PC without the runtime installed runs them too
#   art\ sounds\ steam_art\    covers + mosaic icons, the launcher's sounds, the Steam library art (tools\steam_art.py)
#   credits.txt gamefiles.tsv  the credits page; the game files table
#   games\                     the games' text for the launcher's info panel (docs\games less To check / Sources:
#                              tools\games_text.py ship)
#   library\                   the game files, each ONCE, where the programs look (owner 2026-12-17: one folder of
#                              their own): library\Vic\, C64\, Atari\, Tempest\, Lightsynth\, Minotaur\ ... (the table's
#                              paths). Hard links to the repo's (no second copy on this disk; a copy to the Deck copies
#                              each once).
#   licences\                  the notices and licence texts (licences\ here; tools\licences.py)
#   userdata\ ...              the play folder's own saves and settings: kept from the last run, never overwritten
#                              (each program writes its defaults on first start; the launcher starts fullscreen)
# A play folder of the old layout (all of it beside the launcher) is carried over: its saves move inside, what the
# script made at its top goes.
#
# Usage: powershell -ExecutionPolicy Bypass -File tools\package_collection.ps1 [-Edition collection|museum]
#          [-SkipBuild] [-Dest <folder>] [-Release | -Private]
param([ValidateSet("collection", "museum")][string]$Edition = "collection", [switch]$SkipBuild, [string]$Dest = "",
      [switch]$Release, [switch]$Private)

$ErrorActionPreference = "Stop"
if ($Release -and $Private) { Write-Error "-Release or -Private, not both" }
$repo = Split-Path -Parent $PSScriptRoot
$build = Join-Path $repo "build"
$folderName = "LlamasoftMuseumCollection"
# The version (CMakeLists.txt's project): a release's, for the launcher's updater (src\update; a play folder has none).
$version = [regex]::Match((Get-Content (Join-Path $repo "CMakeLists.txt") -Raw), 'project\(LlamasoftMuseum VERSION ([0-9.]+)').Groups[1].Value
$dist = if ($Release) { Join-Path $repo "dist\release\$folderName" } elseif ($Private) { Join-Path $repo "dist\private\$folderName" } elseif ($Dest) { $Dest } else { "C:\JohnGames\LlamasoftMuseumTest" }
if (-not $Release -and (Test-Path -LiteralPath (Join-Path $dist "Collection\installed.tsv"))) {
    Write-Error "$dist is a real release: only its own updater changes it (a test build: the default folder, or -Dest)"
}
$inside = Join-Path $dist "Collection"   # (src/collection.h kInside)

if (-not $SkipBuild) {
    $log = Join-Path $build "package_build.log"
    cmd /c "`"$repo\build.bat`" > `"$log`" 2>&1"
    if ($LASTEXITCODE -ne 0 -or (Select-String -Path $log -Pattern "FAILED|error:" -CaseSensitive -Quiet)) {
        Write-Error "build failed: see $log"
    }
}

# What comes from build\ (files at the top; folders whole, less what the filter below drops).
$topFiles = @("retro8.exe", "llamatron.exe", "d2k.exe", "sgr.exe", "credits.txt", "gamefiles.tsv")
$folders = @("cores", "system", "roms", "d2k_art", "grpp", "grrev", "ma", "introskip", "touchhle", "mrvr", "lightsynth",
             "tempest", "pcvm")
if ($Edition -eq "museum") { $folders += @("vrexhibit", "museum"); $topFiles += @("musicbox.exe", "filmbox.exe", "starter.exe") }
$needed = @("llamasoft.exe") + $topFiles + @("grpp\grpp_enhanced.exe", "touchhle\touchHLE.exe", "lightsynth\lightsynth.exe",
            "tempest\t2k_native.exe", "pcvm\ptc.dll", "roms\c64", "roms\vic20", "d2k_art\pack.txt")
if ($Edition -eq "museum") { $needed += "museum\museum.exe" }
foreach ($f in $needed) {
    if (-not (Test-Path (Join-Path $build $f))) {
        if ($f -eq "museum\museum.exe") { Write-Error "build\museum\museum.exe missing: export it (tools\museum\export.ps1)" }
        Write-Error "build\$f missing (build.bat; tools/get_third_party.sh; bash tools/build_cores.sh)"
    }
}
# Left out of every folder: build leftovers, tests, logs and the owner's state (userdata: the programs make their
# own), what a program makes at start from the game files (Neon's core, the Vita's firmware links), and the cores
# nothing here runs (PUAE: the Amiga is sgr.exe's own).
$dropDirs = @("userdata", "logs", "Game", "game", "CMakeFiles")
$dropDirPaths = @("tempest\system", "tempest\build_txkpc", "lightsynth\Neon\game")
$dropFiles = @("*.pdb", "*.obj", "*.lib", "*.exp", "*.res", "*.ilk", "*.log", "*_test.exe", "*.bak", "puae_libretro.dll", "touchHLE_log.txt",
               "d3d9.exe")

function Copy-Filtered([string]$from, [string]$to, [string]$rel) {
    New-Item -ItemType Directory -Force $to | Out-Null
    foreach ($e in Get-ChildItem -LiteralPath $from -Force) {
        $r = if ($rel) { "$rel\$($e.Name)" } else { $e.Name }
        if ($e.PSIsContainer) {
            if ($dropDirs -contains $e.Name -or $dropDirPaths -contains $r) { continue }
            Copy-Filtered $e.FullName (Join-Path $to $e.Name) $r
        } else {
            $skip = $false
            foreach ($p in $dropFiles) { if ($e.Name -like $p) { $skip = $true; break } }
            if (-not $skip) { Copy-Item -LiteralPath $e.FullName (Join-Path $to $e.Name) }
        }
    }
}

# The play folder's own state is set aside and put back while the programs' folders are made afresh: every userdata\
# folder anywhere in it (the launcher's, the Atari's, Lightsynth's, Neon's, Tempest's). If a run stopped between the
# two, the set-aside folder is still there and is used.
$kept = "$dist.kept"
$keepNames = @("userdata")
$library = @()   # (Game Files\ is no longer removed: left where it is)
if (-not $Release -and (Test-Path $dist) -and -not (Test-Path $kept)) {
    New-Item -ItemType Directory -Force $kept | Out-Null
    $distFull = (Resolve-Path $dist).Path
    $toKeep = @(Get-ChildItem $dist -Recurse -Directory -Filter "userdata" | Where-Object {
                    $_.FullName.Substring($distFull.Length + 1) -notmatch '\\userdata\\' })
    $toKeep += @($library | ForEach-Object { Get-Item -LiteralPath (Join-Path $dist $_) -ErrorAction SilentlyContinue })
    foreach ($d in $toKeep) {
        $rel = $d.FullName.Substring($distFull.Length + 1)
        if (-not $rel.StartsWith("Collection\")) { $rel = "Collection\$rel" }   # (the old layout's: inside now)
        $dst = Join-Path $kept $rel
        if (Test-Path -LiteralPath $dst) { Write-Error "saves in both the old and the new place: $($d.FullName) - sort out by hand ($kept)" }
        New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
        Move-Item -LiteralPath $d.FullName $dst
    }
}
# Only what this script makes is replaced: the folder itself and anything else in it stay - Game Files\, and the
# owner's own (owner 2026-12-17: Syncthing's .stfolder was deleted with the folder; .stignore, .stversions ...).
$made = @("LlamasoftMuseum.exe", "README.txt", "art", "sounds", "steam_art", "library", "licences", "games", "documents") + $topFiles +
         $folders + @("museum", "vrexhibit", "musicbox.exe", "filmbox.exe", "starter.exe")   # (the museum's parts too: a Collection-only refresh takes them out)
$made = $made | Select-Object -Unique
foreach ($m in $made) {
    foreach ($p in @((Join-Path $dist $m), (Join-Path $inside $m))) {   # (at the top: the old layout's)
        if (Test-Path -LiteralPath $p) { Remove-Item -Recurse -Force -LiteralPath $p }
    }
}
New-Item -ItemType Directory -Force $inside | Out-Null

# Programs and their folders.
Copy-Item (Join-Path $build "llamasoft.exe") (Join-Path $dist "LlamasoftMuseum.exe")
foreach ($f in $topFiles) { Copy-Item (Join-Path $build $f) $inside }
foreach ($d in $folders) { Copy-Filtered (Join-Path $build $d) (Join-Path $inside $d) $d }

# The launcher's art: covers and mosaic icons (art\panels: tools\make_covers.py, mosaic_icons.py, more_art.py).
Copy-Filtered (Join-Path $repo "art\panels") (Join-Path $inside "art") ""
# The games' text for the info panel: docs\games less each file's "To check" and "Sources" (tools\games_text.py).
& python -I (Join-Path $repo "tools\games_text.py") ship (Join-Path $inside "games") | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Error "tools\games_text.py ship failed" }
# The games' documents for the List view (src\launcher_docs.cpp): the museum edition has them in museum\files (below), one
# copy for the launcher and the museum; the Collection alone gets its own.
if ($Edition -eq "collection") {
    $docs = Join-Path $repo "Museum\documents"
    if (Test-Path $docs) { Copy-Filtered $docs (Join-Path $inside "documents") "" }
    else { Write-Warning "no Museum\documents (tools\museum\documents.py): the launcher shows no manuals" }
}
# Steam library art for the launcher's "Add to Steam" (tools\steam_art.py, made for this edition).
$steamArt = Join-Path $inside "steam_art"
& python -I (Join-Path $repo "tools\steam_art.py") $steamArt "--edition=$Edition" | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Error "tools\steam_art.py failed" }
Remove-Item (Join-Path $steamArt "flag_1600x1000.png")
# The launcher's sounds (tools\launcher_sounds.py -> art\sounds\, not in git: from Gridrunner iOS's IPA).
$sounds = Join-Path $repo "art\sounds"
if (-not (Test-Path (Join-Path $sounds "move.wav"))) { & python -I (Join-Path $repo "tools\launcher_sounds.py") | Out-Null }
if (Test-Path (Join-Path $sounds "move.wav")) {
    Copy-Filtered $sounds (Join-Path $inside "sounds") ""
} else {
    Write-Warning "no art\sounds (run tools\launcher_sounds.py with the Gridrunner IPA): the launcher is silent"
}

# The game files: every file of the table (the release: only "ship" ones), each once, in library\.
$gf = Join-Path $inside "library"
$rows = Get-Content (Join-Path $repo "res\gamefiles.tsv") | Where-Object { $_ -and -not $_.StartsWith("#") } |
    ForEach-Object { $k, $s, $c, $p = $_ -split "`t"; [pscustomobject]@{ Kind = $k; Path = $p } }
$missing = @(); $linked = 0
foreach ($row in $rows) {
    if ($Release -and $row.Kind -ne "ship") { continue }
    $src = Join-Path $repo ($row.Path -replace '/', '\')
    if (-not (Test-Path -LiteralPath $src)) { $missing += $row.Path; continue }
    $dst = Join-Path $gf ($row.Path -replace '/', '\')
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    New-Item -ItemType HardLink -Path $dst -Target $src | Out-Null
    $linked++
}
if ($missing) {
    if ($Release) { $missing | ForEach-Object { Write-Host "  missing: $_" }; Write-Error "game files missing for the release" }
    Write-Warning ("{0} game files of the table aren't here (first: {1})" -f $missing.Count, $missing[0])
}

# The museum's own files (museum edition): Museum\ hard-linked into museum\files (copied when the folder is on another
# drive), less the old VR copies and test shots, and less what was made from a game file (the Tempest 2000 / 3000
# music: not ours to give away - the museum makes its copies on the player's PC, src\museum\tempest_music.gd); and
# the res\ files it reads.
if ($Edition -eq "museum") {
    $mfiles = Join-Path $inside "museum\files"
    # (and what only makes the museum's files: the films' raw frames, the models as downloaded - the museum loads
    # their museum\ copies -, pictures taken out of models)
    $mskip = @("vr", "shots", "audio\t2k", "audio\t3k", "film", "models\src")
    $mraw = '^models\\(arcade|sg|pocketpc)\\[^\\]+$|^models\\(atari_1040_ste_|ps_vita_Image)[^\\]*\.(png|txt)$'
    $msrc = Join-Path $repo "Museum"
    $mcount = 0
    foreach ($f in Get-ChildItem -LiteralPath $msrc -Recurse -File) {
        $rel = $f.FullName.Substring($msrc.Length + 1)
        if ($mskip | Where-Object { $rel -eq $_ -or $rel.StartsWith("$_\") }) { continue }
        if ($rel -match $mraw) { continue }
        # (a game with a film of its own pixels: its old video, its sound and the Deck's copy stay at home)
        if ($rel -match '^(packed_phone|loops\\phone)\\') { continue }   # (Android's alone: its zip, phone_files.py)
        if ($rel -match '^loops\\(small\\)?([^\\]+)\.(ogv|ogg)$' -and (Test-Path -LiteralPath (Join-Path $msrc "loops\$($Matches[2]).film"))) { continue }
        # (a sound the museum plays as .ogg: tools\museum\sounds_ogg.py)
        if ($rel -match '^(loops\\arcade_|audio\\room2\\).*\.wav$' -and (Test-Path -LiteralPath ($f.FullName -replace '\.wav$', '.ogg'))) { continue }
        if ($f.Name -like "*.kept" -or $f.Extension -eq ".log") { continue }   # (a recording's log: not the museum's)
        $dst = Join-Path $mfiles $rel
        New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
        try { New-Item -ItemType HardLink -Path $dst -Target $f.FullName -ErrorAction Stop | Out-Null }
        catch { Copy-Item -LiteralPath $f.FullName $dst }
        $mcount++
    }
    foreach ($r in @("res\museum\fonts", "res\minotaur\ipad_face.png", "res\minotaur\ipad_sticker.png", "res\atari\labels")) {
        $from = Join-Path $repo $r
        if (-not (Test-Path $from)) { Write-Warning "$r missing"; continue }
        $to = Join-Path $mfiles $r
        New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
        Copy-Item -Recurse -Force $from $to
    }
    Write-Host ("museum: {0} files of its own in museum\files" -f $mcount)
    # (each picture once, as the museum shows it: Museum\packed; Museum\ here keeps the plain ones)
    & python -I (Join-Path $repo "tools\museum\ship_pictures.py") $mfiles
    if ($LASTEXITCODE -ne 0) { Write-Error "tools\museum\ship_pictures.py failed" }
}

# Microsoft's Visual C++ runtime (Visual Studio's redistributable files: Microsoft allows them beside a program) next
# to the programs built with it, where the folder hasn't its own copy - so a PC without the runtime installed runs
# touchHLE (the Minotaur games), Vita3K (TxK), Tempest's sound library and Neon.
$vswhere = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe"
$crt = $null
if (Test-Path $vswhere) {
    $vs = & $vswhere -latest -prerelease -property installationPath
    if ($vs) { $crt = Get-ChildItem (Join-Path $vs "VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT") -Directory -ErrorAction SilentlyContinue |
                      Sort-Object FullName | Select-Object -Last 1 }
}
if ($crt) {
    foreach ($d in @("touchhle", "tempest", "lightsynth\Neon")) {
        $to = Join-Path $inside $d
        if (-not (Test-Path $to)) { continue }
        foreach ($n in @("vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll", "msvcp140_1.dll", "msvcp140_2.dll",
                         "msvcp140_atomic_wait.dll", "concrt140.dll")) {
            if (-not (Test-Path (Join-Path $to $n))) { Copy-Item (Join-Path $crt.FullName $n) $to }
        }
    }
} else { Write-Warning "no Visual C++ redistributable found (Visual Studio): touchHLE, Vita3K and Neon need the runtime installed" }

# Put the play folder's own state back.
if (Test-Path $kept) {
    $keptFull = (Resolve-Path $kept).Path
    Get-ChildItem $kept -Recurse -Directory | Where-Object {
        $keepNames -contains $_.Name -or ($library -contains $_.Name -and $_.Parent.FullName -eq $keptFull) } |
        Sort-Object { $_.FullName.Length } | ForEach-Object {
            if (-not (Test-Path -LiteralPath $_.FullName)) { return }   # (inside one already moved)
            $dst = Join-Path $dist $_.FullName.Substring($keptFull.Length + 1)
            if (Test-Path -LiteralPath $dst) { Remove-Item -Recurse -Force -LiteralPath $dst }
            New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
            Move-Item -LiteralPath $_.FullName $dst
        }
    Remove-Item -Recurse -Force $kept
    Write-Host "kept: the play folder's own userdata (and everything the script doesn't make)"
}

# Licences and where the source is (tools\licences.py: licences\ here + each part's own licence file).
& python -I (Join-Path $repo "tools\licences.py") (Join-Path $inside "licences") "--edition=$Edition" $(if ($Release) { "--release" })
if ($LASTEXITCODE -ne 0) { Write-Error "tools\licences.py failed" }

# Game Files\: made with its note (the launcher would, at its first start); what is in it stays.
$gameFiles = Join-Path $dist "Game Files"
New-Item -ItemType Directory -Force $gameFiles | Out-Null
if (-not (Test-Path (Join-Path $gameFiles "README.txt"))) {
@"
Put your game files in here - any names, any folders inside - and start the collection again
(or choose "Look through the game files folder now" in its settings: Back > Game files).
Each file is known by its contents and put where its game looks for it.
Your own music for the music players: MP3, FLAC, Ogg or WAV, a folder an album, in Music.
Heart of Neon, the film about Jeff Minter: your copy (unpacked from its zip) in Films; the museum's holodeck shows it.
"@ | Set-Content -Encoding ascii (Join-Path $gameFiles "README.txt")
}

$museumLine = if ($Edition -eq "museum") { "`r`nTHE MUSEUM: Back > Walk the museum - the games in a 3D hall (its games share the Collection's saves).`r`nWith a PC VR headset: Back > Walk the museum in VR. It is experimental and has not been tried on a real headset yet -`r`nplease tell us what goes wrong. Start the headset's own software first. Some places have fast flashing lights.`r`n" } else { "" }
$updateLine = if ($Release) { "NEW VERSIONS: the launcher looks for one when it starts and asks before it gets it (only what changed; your saves stay).`r`nTo turn that off: Back > Launcher > Look for updates at the start.`r`n" } else { "" }
# (the repository's address, for the feedback line: tools\licences.py's)
$sourceUrl = [regex]::Match((Get-Content (Join-Path $repo "tools\licences.py") -Raw), 'SOURCE_URL = "([^"]*)"').Groups[1].Value
$privateLine = if ($Release) { "FIRST START: unpack the whole zip first (don't run it from inside the zip), somewhere like C:\Games. The program is not`r`nsigned, so Windows may say it `"protected your PC`": choose More info, then Run anyway.`r`n$(if ($Edition -eq 'museum') { 'The museum''s first visit and TxK''s first start are slow.' } else { 'TxK''s first start is slow.' }) Some games have fast flashing lights.`r`nSOMETHING WRONG, OR AN IDEA? $sourceUrl/issues - for a problem, attach the folder Collection\userdata\logs.`r`nCredits: Back > Credits in the launcher. Licences and where the source is: Collection\licences\.`r`nThe games are (c) Jeff Minter / Llamasoft." } elseif ($Private) {
    "A PRIVATE PREVIEW FOR LLAMASOFT: every game and firmware file is in it, so please don't pass it on.`r`nFIRST START: unpack the whole zip first (don't run it from inside the zip), somewhere like C:\Games. Windows may warn that it`r`ndoesn't know the program (it isn't signed): More info > Run anyway. The museum's first visit and TxK's first start are slow:`r`nTxK's screen stays black for about 15 seconds. Some games have fast flashing lights.`r`nThe games on Steam aren't: those you have there show up by themselves.`r`nIf something goes wrong, the log folders to send are Collection\userdata\logs and Collection\userdata\museum." } else {
    "This folder is a private copy (it holds every game file and your saves): do not share it." }
# The intro: README.md's own (the lines between its title and its first rule), so there is one text to edit.
$readmeMd = @(Get-Content (Join-Path $repo "README.md"))
$rule = [array]::IndexOf($readmeMd, "---")
$title = 0; while ($title -lt $readmeMd.Count -and $readmeMd[$title] -notmatch '^# ') { $title++ }   # (the picture is above it)
if ($rule -lt $title + 3) { Write-Error "README.md: no intro found (the lines between the title and the first ---)" }
$intro = ($readmeMd[($title + 1)..($rule - 1)] -join "`r`n").Trim()
$intro = $intro -replace "\s+Claude's detailed notes\s+follow:", ""      # what follows here is the how-to
if ($Edition -eq "collection") {
    $cut = '(?s)The other half of this project.*?(?=This project has been made)'
    if ($intro -notmatch $cut) { Write-Error "README.md: the museum's part of the intro was not found" }
    $intro = $intro -replace $cut, ("The other half of this project is the Museum itself, a full 3D environment that can play every game from our`r`n" +
                                    "launcher. This edition is the Collection alone: the museum comes with the other edition.`r`n`r`n")
}
if ($intro -match '[^\x00-\x7F]') { Write-Error "README.md: the intro has a character README.txt (ASCII) cannot hold" }
@"
LLAMASOFT MUSEUM$(if ($Edition -eq "collection") { " - THE COLLECTION" })
====================
$intro

HOW TO START
============
An unofficial archive of Llamasoft's games, made with love. Run LlamasoftMuseum.exe.
LEFT / RIGHT picks a game, X its version, A starts it; LT / RT the view, Start filter and sort, Back the menu.
Every game comes back to the launcher when you quit; Back in a game opens its menu (settings, save states, quit).
$museumLine
HIGH SCORES: hold Y on a game (H on the keyboard). X there sets your name and, only if you want it, shares your best
scores online: your name, a random ID, and your best score on each board with its date and version are sent.
"Delete my online scores" on the same page takes them off again.
YOUR OWN GAME FILES: drop them in the "Game Files" folder - any names, any folders inside. The launcher knows each
file by its contents and puts it where its game looks for it, at every start.
YOUR OWN MUSIC: MP3, FLAC, Ogg or WAV files in "Game Files\Music", a folder an album: the light synths' and the museum's
music players list them beside the games' own music.
HEART OF NEON, Paul Docherty's film about Jeff Minter: seven tracks of its soundtrack, by Tony Longworth and d0kk (Paul himself), are in
the music players with their permission. The whole album: tonylongworth.bandcamp.com (put the rest of it in
"Game Files\Music\Heart of Neon"). The film: www.heartofneon.com$(if ($Edition -eq "museum") { " - the holodeck has its trailer, and shows your own copy`r`nof the film if it is in `"Game Files\Films`" (unpacked from its zip)" }).
Everything else - the programs, the games, your settings and saves - is in the Collection folder.
SAVES FROM AN OLDER COLLECTION: if you played the Tempest Collection, the Gridrunner Collection or Llamasoft on the
Atari, Back > "Saves from an older collection" brings your high scores, cartridge memories, progress and save states
over. A collection in a folder beside this one is offered by name; any other is picked by its folder. The old folder
is only read, and a newer save made here is never replaced. A save state from an older version may be refused.
$updateLine$privateLine

STEAM DECK (desktop mode, then play in game mode):
 1. Copy this whole folder to the Deck, e.g. /home/deck/Games/$folderName
    (when updating: copy over the old one - the Deck's userdata folders keep its saves and settings).
 2. Steam (desktop mode) > Games > Add a Non-Steam Game > Browse > pick LlamasoftMuseum.exe
    (set the file type filter to All Files to see .exe files).
 3. In the new entry: Properties > Compatibility > Force the use of a specific Steam Play compatibility tool
    > Proton Experimental (or the newest Proton).
 4. The Steam games need nothing set: the launcher does it. A game's first start on the Deck makes its Proton folder;
    our fixes for it are in from the second start. (Launch options you set for an earlier version can stay or go.)
    If a game's panel ever says "setup needed", it shows one line to paste in Steam.
 5. Back in game mode, launch it from your library. The launcher's Back > Add to Steam gives it its library art.
"@ | Set-Content -Encoding ascii (Join-Path $dist "README.txt")

$files = Get-ChildItem $dist -Recurse -File
$size = ($files | Measure-Object Length -Sum).Sum / 1MB
Write-Host ("{0} ({1}): {2} - {3:N0} MB, {4} game files linked" -f $(if ($Release) { "release folder" } else { "play folder" }),
            $Edition, $dist, $size, $linked)

if ($Private) {
    # Safety: no saves, settings or logs, and this PC's user name in no text file
    $me = [regex]::Escape($env:USERNAME)
    $bad = @($files | Where-Object { $_.FullName -match '\\userdata\\' })
    $bad += @($files | Where-Object { $_.Length -lt 4MB -and $_.Extension -in @(".txt", ".cfg", ".json", ".ini", ".tsv", ".md", ".log", ".toml", ".yml", ".xml", ".bat", ".gd") } |
              Where-Object { Select-String -LiteralPath $_.FullName -Pattern $me -Quiet })
    if ($bad) { $bad | ForEach-Object { Write-Host "  NOT ALLOWED: $($_.FullName)" }; Write-Error "personal files in the private copy" }
    $zip = Join-Path $repo ("dist\private\LlamasoftMuseum-preview-{0:yyyy-MM-dd}.zip" -f (Get-Date))
    . (Join-Path $PSScriptRoot "zip_folder.ps1")
    Write-ZipFolder $dist $zip
    Write-Host ("private zip: {0} ({1:N0} MB)" -f $zip, ((Get-Item $zip).Length / 1MB))
}

if ($Release) {
    # Safety: nothing of the owner's (saves, states, settings, logs) and no game file but the table's ship list. (A
    # listed file passes whatever it is: Minotaur Rescue VR ships as it came, its DXVK log and shader cache included.)
    $shipList = @{}
    $rows | Where-Object { $_.Kind -eq "ship" } | ForEach-Object { $shipList[(Join-Path $gf ($_.Path -replace '/', '\'))] = $true }
    # (The museum's lawn seed is ours: the two states tools\museum\lawn_seed.py makes on an empty save - a new save's lawn.)
    $seed = '\\museum\\files\\lawn\\exhibit_(start|state1)\.state$'
    $bad = $files | Where-Object { $_.FullName -notmatch $seed } | Where-Object {
        $_.FullName -match '\\userdata\\' -or
        (-not $shipList.ContainsKey($_.FullName) -and $_.Extension -in @(".state", ".bak", ".eeprom", ".log")) -or
        (-not $shipList.ContainsKey($_.FullName) -and $_.Extension -in @(".ipa", ".prg", ".t64", ".d64", ".tap", ".atr",
            ".xex", ".msa", ".st", ".adf", ".z80", ".pup", ".jag", ".j64", ".cdi", ".vpk")) }
    if ($bad) { $bad | ForEach-Object { Write-Host "  NOT ALLOWED: $($_.FullName)" }; Write-Error "game or owner files in the release" }
    if (-not (Select-String -Path (Join-Path $repo "src\collection.h") -Pattern 'kReleases = "https://' -Quiet)) {
        Write-Warning "src\collection.h kReleases is empty: this release's launcher will never look for a newer one"
    }
    $lists = Join-Path $repo "tools\release_manifest.py"
    & python -I $lists installed $dist $version $Edition
    if ($LASTEXITCODE -ne 0) { Write-Error "tools\release_manifest.py failed" }
    $zip = Join-Path $repo ("dist\{0}{1}-{2}.zip" -f $folderName, $(if ($Edition -eq "museum") { "-WithMuseum" } else { "" }), $version)
    . (Join-Path $PSScriptRoot "zip_folder.ps1")
    Write-ZipFolder $dist $zip
    Write-Host ("release zip: {0} ({1:N1} MB)" -f $zip, ((Get-Item $zip).Length / 1MB))
    # The updater's two lists: put on the GitHub release (tag v<version>) beside the zip, for both editions
    & python -I $lists zip $zip (Join-Path $repo "dist\v$version")
    if ($LASTEXITCODE -ne 0) { Write-Error "tools\release_manifest.py failed" }
}
