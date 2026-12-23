r"""The mosaic's icons (owner 2026-12-14): art/panels/icons/<id>.png, one per launcher game.

- 8-bit and Atari games: a sprite from the game itself, usually the player's. Each recipe runs the game headless
  (retro8.exe / llamatron.exe), presses what gets it into play, shoots the picture at a frame, and cuts out the sprite
  under a point (the shape of differently coloured pixels touching it, the surroundings' colour made transparent) at
  its own pixels; the launcher scales it up sharp.
- iOS games (the Minotaur Project): the game's own icon from its IPA (Minotaur\*.ipa; tools/minotaur's reader).
- The Tempest games: each game's claw (owner 2026-12-14), cut from in-play shots into art/claws by
  tools/tempest/claw_icons.py; Space Horse (Tempest 2500, our bonus mode) is Tempest 2000's claw made lurid neon.
- Windows games: the program's own icon - Deflex / Hover Bovver 2 from their zips, the Steam games from their
  installed programs (only those installed here; the rest keep the cover crop the launcher falls back to).

Run from the repo after build.bat:  python -I tools/mosaic_icons.py [id ...]   (--keep: keep the shots in logs\icons)
"""
import glob
import io, os, re, struct, subprocess, sys, zipfile
from PIL import Image, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'art', 'panels', 'icons')
WORK = os.path.join(ROOT, 'logs', 'icons')
RETRO8 = os.path.join(ROOT, 'build', 'retro8.exe')
LLAMATRON = os.path.join(ROOT, 'build', 'llamatron.exe')
D2K = os.path.join(ROOT, 'build', 'd2k.exe')

# ---- 8-bit recipes: version, the frame shot, inputs (retro8 flags), a point on the sprite (in the core's picture),
# options: same = only the seed pixel's colour (a sprite touching scenery of another colour), colour = that colour
# given, colours = a set of colours followed (outline = another, taken where it touches them), gap = pixels bridged
# (default 2), box = (x0, y0, x1, y1) the search limited to it ----
FIRE = ['--fn=%d:fire:8' % f for f in (150, 300, 450, 700, 900)]
SPRITES = {
    'andes_attack': ('andes_attack_vic20', 1100, FIRE, (24, 86)),
    'abductor': ('abductor_vic20', 1100, FIRE, (174, 178)),
    # (owner 2026-12-14: Laser Zone C64's gun - multicoloured, not one more triangle; cut off the floor under it)
    'laser_zone': ('laser_zone_c64', 1100, ['--fn=%d:fire:8' % f for f in (400, 600, 800)], (117, 178),
                   dict(box=(100, 165, 136, 186))),
    'amc': ('amc_c64', 2200, FIRE, (307, 68)),
    'traxx': ('traxx_vic20', 1100, FIRE, (233, 250), dict(same=True)),   # the green runner on the yellow track
    'hover_bovver': ('hover_bovver_c64', 1100, FIRE, (307, 132)),
    'rmc': ('rmc_c64', 2200, FIRE, (60, 175), dict(same=True)),   # the camel (in front of the city)
    'ancipital': ('ancipital_c64', 1100, FIRE, (244, 178)),
    'sheep_in_space': ('sheep_in_space_c64', 1700, ['--key=900:f1:10', '--fn=1300:fire:10', '--key=1500:f1:10'], (35, 89)),
    # (owner 2026-12-14: the lander - Gilby landed on the planet, on its legs)
    'iridis_alpha': ('iridis_alpha_c64', 2500, FIRE, (164, 62), dict(box=(146, 56, 182, 79))),
    # (owner 2026-12-14: the spider dropping from its web - the game's icon; F5 = 1 player)
    'metagalactic_llamas': ('metagalactic_llamas_c64', 2400, ['--key=1500:f5:20'], (247, 82),
                            dict(box=(238, 62, 258, 87))),
    'romc': ('romc_c64', 2200, FIRE, (160, 145), dict(colour=(208, 222, 107), gap=1, box=(138, 126, 184, 176))),   # the camel
    # Jeff's demos (owner 2026-12-14): the Syncro humanoid for both Syncros, a Torus creature for both Torus demos
    'syncro': ('syncro_c64', 600, [], (68, 55), dict(same=True, box=(55, 40, 82, 64))),
    # (owner 2026-12-14: an orb from the demo going over some of the squares - a crop of the screen, its background kept)
    'syncro_ii': ('syncro_ii_c64', 1100, [], None, dict(crop=(146, 34, 202, 90))),
    'torus': ('torus_c64', 600, [], (99, 53), dict(box=(86, 44, 113, 62))),
    # The coverdisc's early games (owner 2026-12-14): the player where there is one - Ratman with his hammer, Defenda's
    # ship, Rox 64's lunar module; Deflex V's ball beside a bat; 3D Labyrinth (no player seen) its corridor
    # (Ratman: black - with his cream floor behind him, his hammer in)
    'ratman': ('ratman_vic20', 700, ['--key=400:p:8'], None, dict(crop=(6, 136, 54, 182))),
    # (Defenda, Rox 64 and Torus Two share Andes Attack's, Rox III's and Torus's tiles - and icons: owner 2026-12-15)
    # (owner 2026-12-23: the flag on top of a building, a little of the building under it - was the Vulcan bomber)
    'blitzkrieg': ('blitzkrieg_vic20_native', 1300, ['--key=600:1:12', '--key=760:1:12', '--set=look=original'],
                   (84, 130), dict(box=(80, 126, 96, 157))),
    # (Sid: black - with his grey screen behind him, as Ratman's floor)
    'super_deflex': ('super_deflex_zx', 1500, ['--padbtn=600:a:4'], None, dict(crop=(188, 84, 204, 100))),
    'headbangers_heaven': ('headbangers_heaven_zx', 900, [], (212, 138), dict(box=(194, 124, 230, 151))),   # Chico
    '3d_labyrinth': ('3d_labyrinth_vic20', 1350, ['--padbtn=200:a:8', '--padbtn=330:a:8', '--padbtn=500:a:8',
                                                 '--dpad=1150:0,-1:8'], None, dict(crop=(88, 8, 264, 176))),
}

# ---- Atari ST / Falcon: llamatron.exe --program=<file>, presses (its --press), the frame, the seed, options ----
STFIRE = ['--press=%d:j1fire:8' % f for f in range(200, 3600, 250)] + \
         ['--press=%d:Space:6' % f for f in (400, 1200)] + ['--press=%d:Return:6' % f for f in (460, 1260)]
ST_SPRITES = {
    'llamatron': ('TRON1MEG.PRG', STFIRE, 3600, (160, 105)),                       # the llama
    # (andes_attack_st: owner 2026-12-14, the ship carrying a llama, facing right - its own tool, tools/andes_st_icon.py,
    # from the title's ship (ANDES.BOY frame 1800) and the owner's capture of play)
    # (owner 2026-12-14: the player's ship - clicks start a game; GET READY shows it alone)
    'photon_storm': ('PHOTON.YAK', ['--press=%d:mleft:6' % f for f in range(1500, 2400, 150)] +
                     ['--press=%d:j1fire:6' % f for f in range(2500, 3900, 200)], 3900, (160, 120),
                     dict(box=(145, 108, 172, 130))),
    # (owner 2026-12-14: the llama of its title panel - a picture, kept whole with its background)
    'trip_a_tron': ('TRIP.PRG', STFIRE, 1800, None, dict(crop=(82, 61, 130, 109))),
    # (owner 2026-12-14: the ship shooting - A = fire, tapped; the frame its beam leaves the nose; stars cleared)
    'defender_2': ('DEFENDR2.PRG', ['--press=1600:ga:3', '--press=1900:ga:3'] +
                   ['--press=%d:ga:4' % f for f in range(2000, 2060, 12)], 2044, None,
                   dict(crop=(227, 74, 258, 88), clear=True)),   # (owner: zoomed in on the ship - its muzzle flash kept)
    # (owner: one of the cans from its titles - "ZONE ONE" spelled in cans after A on the title; a red one)
    # (a crop: red is the box's commonest colour, which the cutter would take for the background)
    'hardcore': ('HARDCORE.PRG', ['--press=600:ga:5'], 900, None, dict(crop=(18, 16, 32, 32), clear=True)),
    # (owner: the llama - its title picture's, helmet and goggles; A through the menus would start play)
    'llamazap': ('LLAMAZAP.PRG', ['--press=300:ga:3'], 500, None, dict(crop=(104, 38, 330, 240))),   # (below its (C) line)
    'rmc_st': ('REVSTE1M.TOS', STFIRE, 3600, (110, 170),
               dict(colours=[(187, 102, 0), (153, 68, 0), (221, 187, 68), (255, 221, 0)], outline=(68, 68, 68),
                    gap=1, box=(70, 135, 135, 200))),                              # the camel
}
# ---- A character from the game's own set, drawn in its colour (owner 2026-12-14: Rox III's missile, diagonal, facing
# up right - character 78, green in flight: its BASIC lines 2040 / 3020) ----
# Deflex V (owner 2026-12-14: inverted - all black, the bats and the ball white; its ball starts somewhere random, so it
# is drawn, not shot): the VIC-20's own characters - a bat as the game draws it twice ("<": 78 over 77), the ball (81)
# beside it - placed (x, y) in pixels on black.
GLYPHS = {'deflex_v': (os.path.join('build', 'roms', 'vic20', 'chargen-901460-03.bin'), (40, 16), (0, 0, 0),
                       (255, 255, 255), [(78, 0, 0), (77, 0, 8), (81, 26, 4)])}
CHARS = {'rox_iii': ('rox_iii_vic20_native', 1100, ['--padbtn=700:a:10'], 0x1400, 78, (118, 176, 158))}

# ---- From the cover (owner 2026-12-14: Hellgate's play is only guns - Cerberus's middle head from its cover) ----
COVER_CROPS = {'hellgate': ('hellgate', (335, 685, 555, 905)),
               'batalyx': ('batalyx', (205, 470, 625, 890)),        # owner: the goat (six games in one: no one player)
               'mama_llama': ('mama_llama', (290, 225, 700, 635))}  # owner: Mama's face

# ---- Gridrunner games: the ship icons of their covers (art/ships, from the Gridrunner Collection) ----
SHIPS = {'super_gridrunner': 'sgr', 'grrev': 'grrev', 'gr2018': 'gr2018', 'gridrunner': 'gridrunner', 'matrix': 'matrix',
         'voidrunner': 'voidrunner', 'grpp': 'grpp'}

# ---- iOS: the panel id -> its IPA (tools/minotaur/make_icon_covers.py's table) ----
sys.path.insert(0, os.path.join(ROOT, 'tools', 'minotaur'))
sys.dont_write_bytecode = True   # (no __pycache__ in tools/minotaur)

# ---- Windows: zip + member, or Steam app id + program ----
PC_ZIPS = {
    'deflex': ('deflex-windows.zip', 'Deflex/deflex.exe'),
    'hover_bovver_2': ('hover-bovver-2-grand-theft-flymo-windows.zip', 'Hover Bovver 2/HoverBovver.exe'),
}
STEAM = {   # (the launcher's Game table: the program each runs as)
    'sg': ('27800', 'SpaceGiraffePC.exe'),
    'grrev': ('27810', 'GridRunnerRev_PC.exe'),
    'gr2018': ('906110', 'MinotaurArcade.exe'),
    't4k': ('688140', 'Tempest4000.exe'),
    'polybius': ('906120', 'Polybius.exe'),
    'moose_life': ('1342740', None),
    'akka_arrh': ('2005680', 'Project-A.exe'),
    'jeff_minter_story': ('2236680', 'llamasoft.exe'),
    'i_robot': ('2932910', 'Project-I.exe'),
}


# ---- Afterwards (owner 2026-12-14): every ship faces right (these were caught facing left); Voidrunner's cover ship
# "looks red like old blood": its colour pushed up so it pops ----
# The Lightsynth Collection's programs (folded in 2026-12-14; owner: "the windows icons we have for them"): each
# program's own Windows icon, its 256 x 256 picture in res/lightsynth/icons (Lightsynth's tools/make_icons.py).
# Colourspace ST is tripatron.exe: its icon. (Trip-A-Tron keeps the owner's earlier pick: the llama of its title.)
LIGHTSYNTH = {'psychedelia': 'psychedelia', 'colourspace': 'colourspace', 'colourspace_st': 'tripatron', 'vlm': 'vlm',
              'vlm2': 'vlm2', 'neon': 'neon', 'neon_rev': 'neonrev', 'lightshow': 'lightsynth'}
CLAWS = {'t2k': 't2k', 't3k': 't3k', 'txk': 'txk'}   # art/claws/<name>.png (tools/tempest/claw_icons.py)
FACE_RIGHT = {'amc', 'defender_2', 'photon_storm', 'defender_2000'}
VIVID = {'voidrunner': (1.9, 1.55),   # (saturation, brightness)
         'gridrunner': (1.9, 1.05), 'matrix': (1.9, 1.05, 140)}   # (owner 2026-12-14: their greens more saturated;
# Matrix's is the VIC's teal-green: its hue taken to green, 140 degrees, so it reads as green beside Gridrunner's)


def save(id_, img, how):
    os.makedirs(OUT, exist_ok=True)
    if id_ in FACE_RIGHT:
        img = img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        how += ', flipped to face right'
    if id_ in VIVID:
        sat, bright = VIVID[id_][:2]
        alpha = img.getchannel('A') if img.mode == 'RGBA' else None
        rgb = img.convert('RGB')
        if len(VIVID[id_]) > 2:   # a hue given, degrees
            h, sv, vv = rgb.convert('HSV').split()
            rgb = Image.merge('HSV', (h.point(lambda _: round(VIVID[id_][2] * 255 / 360)), sv, vv)).convert('RGB')
        rgb = ImageEnhance.Brightness(ImageEnhance.Color(rgb).enhance(sat)).enhance(bright)
        img = rgb.convert('RGBA')
        if alpha:
            img.putalpha(alpha)
        how += ', colour x%.2g brightness x%.2g' % (sat, bright)
    img.save(os.path.join(OUT, id_ + '.png'))
    print('%-22s %3dx%-3d %s' % (id_, img.width, img.height, how))


# ---- sprites ----
def shoot(version, frame, inputs, tag):
    os.makedirs(WORK, exist_ok=True)
    out = os.path.join(WORK, '%s_%d.bmp' % (tag, frame))
    args = [RETRO8, '--game=' + version, '--headless', '--frames=%d' % (frame + 5),
            '--userdata=' + os.path.join(WORK, 'ud_' + version), '--shot=%d:%s' % (frame, out)] + inputs
    subprocess.run(args, timeout=900, capture_output=True)
    return Image.open(out).convert('RGB')


def cut_sprite(img, seed, reach=40, same=False, gap=2, box=None, colour=None, colours=None, outline=None):
    """The sprite under / nearest the seed: pixels unlike the local background (or only the seed's colour: same),
    joined 8-way (gaps of up to gap - 1 pixels bridged), within reach of the seed (or the box); returned cropped,
    the background transparent."""
    w, h = img.size
    px = img.load()
    x0, y0, x1, y1 = max(0, seed[0] - reach), max(0, seed[1] - reach), min(w, seed[0] + reach), min(h, seed[1] + reach)
    if box:
        x0, y0, x1, y1 = box
    counts = {}
    for y in range(y0, y1):
        for x in range(x0, x1):
            counts[px[x, y]] = counts.get(px[x, y], 0) + 1
    bg = max(counts, key=counts.get)
    on = lambda x, y: x0 <= x < x1 and y0 <= y < y1 and px[x, y] != bg
    start = min(((x, y) for y in range(y0, y1) for x in range(x0, x1) if px[x, y] != bg),
                key=lambda p: (p[0] - seed[0]) ** 2 + (p[1] - seed[1]) ** 2, default=None)
    if start is None:
        return None
    if px[seed] != bg and x0 <= seed[0] < x1 and y0 <= seed[1] < y1:
        start = seed   # (on the sprite itself)
    if colour:   # the sprite's colour given (it is the commonest in the box: not the background)
        colour = tuple(colour)
        start = min(((x, y) for y in range(y0, y1) for x in range(x0, x1) if px[x, y] == colour),
                    key=lambda p: (p[0] - seed[0]) ** 2 + (p[1] - seed[1]) ** 2)
        same = True
    if same:
        colour = px[start]
        on = lambda x, y: x0 <= x < x1 and y0 <= y < y1 and px[x, y] == colour
    if colours:   # a sprite of several colours among scenery of others: follow those
        cset = {tuple(c) for c in colours}
        on = lambda x, y: x0 <= x < x1 and y0 <= y < y1 and px[x, y] in cset
        start = min(((x, y) for y in range(y0, y1) for x in range(x0, x1) if px[x, y] in cset),
                    key=lambda p: (p[0] - seed[0]) ** 2 + (p[1] - seed[1]) ** 2)
    seen, todo = {start}, [start]
    while todo:
        x, y = todo.pop()
        for dy in range(-gap, gap + 1):
            for dx in range(-gap, gap + 1):
                q = (x + dx, y + dy)
                if q not in seen and on(*q):
                    seen.add(q)
                    todo.append(q)
    if outline:   # its outline colour, where it touches the sprite
        ring = {(x + dx, y + dy) for (x, y) in seen for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
        seen |= {q for q in ring if 0 <= q[0] < w and 0 <= q[1] < h and px[q] == tuple(outline)}
    xs, ys = [p[0] for p in seen], [p[1] for p in seen]
    bx0, by0, bx1, by1 = min(xs), min(ys), max(xs) + 1, max(ys) + 1
    out = Image.new('RGBA', (bx1 - bx0, by1 - by0), (0, 0, 0, 0))
    for (x, y) in seen:
        out.putpixel((x - bx0, y - by0), px[x, y] + (255,))
    return out


def do_st(id_):
    prog, presses, frame, seed = ST_SPRITES[id_][:4]
    opts = ST_SPRITES[id_][4] if len(ST_SPRITES[id_]) > 4 else {}
    os.makedirs(WORK, exist_ok=True)
    out = os.path.join(WORK, 'st_%s_%d.bmp' % (id_, frame))
    subprocess.run([LLAMATRON, '--program=' + prog, '--headless', '--frames=%d' % (frame + 5),
                    '--userdata=' + os.path.join(WORK, 'st_' + id_), '--shot=%d:%s' % (frame, out)] + presses,
                   timeout=900, capture_output=True)
    if 'crop' in opts:
        img = Image.open(out).convert('RGBA').crop(opts['crop'])
        if opts.get('clear'):   # black clear, and lone pixels (stars) with it
            px = img.load()
            lit = {(x, y) for y in range(img.height) for x in range(img.width) if px[x, y][:3] != (0, 0, 0)}
            for y in range(img.height):
                for x in range(img.width):
                    if (x, y) not in lit or not any((x + dx, y + dy) in lit for dx in (-1, 0, 1)
                                                    for dy in (-1, 0, 1) if dx or dy):
                        px[x, y] = (0, 0, 0, 0)
        save(id_, img, 'from %s frame %d: %s' % (prog, frame, opts['crop']))
        return
    spr = cut_sprite(Image.open(out).convert('RGB'), seed, **opts)
    if spr is None:
        print('%-22s NOTHING at %s in %s frame %d' % (id_, seed, prog, frame))
        return
    save(id_, spr, 'sprite: %s frame %d at %s' % (prog, frame, seed))


# ---- Defender 2000 (d2k.exe): owner 2026-12-14: its ship, facing right and firing (was a humanoid). 2000 mode (Start
# through the menus, B fires); at frame 2300 the ship flies left over the sky, its laser out. Cut off the sky's
# gradient: each row's sky colour taken right of the ship, the pixels unlike it kept; then flipped to face right. ----
D2K_SHIP = (['--press=%d:start:6' % f for f in (600, 900, 1200, 1500, 1800)] +
            ['--press=%d:b:6' % f for f in range(2000, 2760, 40)], 2300, (201, 124, 267, 150), (272, 298))


def do_d2k(id_):
    presses, frame, box, sky = D2K_SHIP
    os.makedirs(WORK, exist_ok=True)
    out = os.path.join(WORK, 'd2k_%d.bmp' % frame)
    subprocess.run([D2K, os.path.join(ROOT, 'Atari', 'Defender 2000 (1996).jag'), '--headless',
                    '--frames=%d' % (frame + 5), '--userdata=' + os.path.join(WORK, 'd2k'),
                    '--shot=%d:%s' % (frame, out)] + presses, timeout=900, capture_output=True)
    img = Image.open(out).convert('RGB')
    px = img.load()
    on = set()
    for y in range(box[1], box[3]):
        row = [px[x, y] for x in range(*sky)]
        ref = tuple(sorted(c[i] for c in row)[len(row) // 2] for i in range(3))
        on |= {(x, y) for x in range(box[0], box[2]) if sum(abs(px[x, y][i] - ref[i]) for i in range(3)) > 36}
    on = {p for p in on if sum((p[0] + dx, p[1] + dy) in on for dx in (-1, 0, 1) for dy in (-1, 0, 1)) >= 2}
    spr = Image.new('RGBA', (box[2] - box[0], box[3] - box[1]), (0, 0, 0, 0))
    for (x, y) in on:
        spr.putpixel((x - box[0], y - box[1]), px[x, y] + (255,))
    save(id_, spr.crop(spr.getbbox()), 'its ship firing: d2k.exe frame %d %s' % (frame, box))


def do_char(id_):
    version, frame, inputs, base, code, colour = CHARS[id_]
    os.makedirs(WORK, exist_ok=True)
    dump = os.path.join(WORK, '%s_%d.bin' % (version, frame))
    subprocess.run([RETRO8, '--game=' + version, '--headless', '--frames=%d' % (frame + 5),
                    '--userdata=' + os.path.join(WORK, 'ud_' + version), '--ramdump=%d:%s' % (frame, dump)] + inputs,
                   timeout=900, capture_output=True)
    rows = open(dump, 'rb').read()[base + code * 8:base + code * 8 + 8]
    img = Image.new('RGBA', (8, 8), (0, 0, 0, 0))
    for y, b in enumerate(rows):
        for x in range(8):
            if b & (0x80 >> x):
                img.putpixel((x, y), tuple(colour) + (255,))
    save(id_, img, 'character %d of %s at $%04X' % (code, version, base))


def do_glyphs(id_):
    rom, size, bg, fg, places = GLYPHS[id_]
    data = open(os.path.join(ROOT, rom), 'rb').read()
    img = Image.new('RGBA', size, tuple(bg) + (255,))
    for code, x0, y0 in places:
        for y in range(8):
            for x in range(8):
                if data[code * 8 + y] & (0x80 >> x):
                    img.putpixel((x0 + x, y0 + y), tuple(fg) + (255,))
    save(id_, img, 'drawn from %s: %s' % (rom, places))


def do_cover(id_):
    art, box = COVER_CROPS[id_]
    save(id_, Image.open(os.path.join(ROOT, 'art', 'panels', art + '.png')).convert('RGBA').crop(box),
         'from its cover: art/panels/%s.png %s' % (art, box))


def do_ship(id_):
    save(id_, Image.open(os.path.join(ROOT, 'art', 'ships', SHIPS[id_] + '.png')).convert('RGBA'),
         'its cover ship: art/ships/%s.png' % SHIPS[id_])


def do_sprite(id_):
    version, frame, inputs, seed = SPRITES[id_][:4]
    opts = SPRITES[id_][4] if len(SPRITES[id_]) > 4 else {}
    img = shoot(version, frame, inputs, version)
    if 'crop' in opts:   # a piece of the screen as it is
        piece = img.crop(opts['crop'])
        save(id_, piece.convert('RGBA'), 'from %s frame %d: %s' % (version, frame, opts['crop']))
        return
    spr = cut_sprite(img, seed, **opts)
    if spr is None:
        print('%-22s NOTHING at %s in %s frame %d' % (id_, seed, version, frame))
        return
    save(id_, spr, 'sprite: %s frame %d at %s' % (version, frame, seed))


# ---- iOS ----
def do_ios(id_):
    import make_icon_covers as mic
    ipa = os.path.join(ROOT, 'Minotaur', mic.GAMES[id_][0])
    icon, _ = mic.game_icon(ipa)
    if icon is None:
        print('%-22s no icon in %s' % (id_, ipa))
        return
    mask = mic.rounded_mask(icon.size, int(icon.width * 0.16))   # iOS's rounded corners
    icon = icon.convert('RGBA')
    icon.putalpha(mask)
    save(id_, icon, 'iOS icon from ' + os.path.basename(ipa))


# ---- Windows: the program's biggest icon (RT_GROUP_ICON -> RT_ICON, rebuilt as an .ico for PIL) ----
def pe_icon(data):
    if data[:2] != b'MZ':
        return None
    pe = struct.unpack_from('<I', data, 0x3C)[0]
    nsec = struct.unpack_from('<H', data, pe + 6)[0]
    opt = struct.unpack_from('<H', data, pe + 20)[0]
    magic = struct.unpack_from('<H', data, pe + 24)[0]
    dd = pe + 24 + (96 if magic == 0x10B else 112)
    rva, size = struct.unpack_from('<II', data, dd + 2 * 8)   # data directory 2: resources
    if not rva:
        return None
    secs = pe + 24 + opt
    def off(r):
        for i in range(nsec):
            s = secs + 40 * i
            vsize, va, rsize, raw = struct.unpack_from('<IIII', data, s + 8)
            if va <= r < va + max(vsize, rsize):
                return r - va + raw
        return None
    base = off(rva)
    def entries(d):
        named, ids = struct.unpack_from('<HH', data, base + d + 12)
        for i in range(named + ids):
            name, target = struct.unpack_from('<II', data, base + d + 16 + 8 * i)
            yield name, target
    def leaf(target):   # the first language's data
        while target & 0x80000000:
            target = next(entries(target & 0x7FFFFFFF))[1]
        drva, dsize = struct.unpack_from('<II', data, base + target)
        o = off(drva)
        return data[o:o + dsize]
    types = dict(entries(0))
    if 14 not in types or 3 not in types:
        return None
    icons = {n & 0xFFFF: leaf(t) for n, t in entries(types[3] & 0x7FFFFFFF)}
    group = leaf(next(entries(types[14] & 0x7FFFFFFF))[1])
    count = struct.unpack_from('<H', data and group, 4)[0]
    items = []
    for i in range(count):
        bw, bh, cc, res, planes, bits, size, nid = struct.unpack_from('<BBBBHHIH', group, 6 + 14 * i)
        if nid in icons:
            items.append((bw, bh, cc, res, planes, bits, icons[nid]))
    ico = struct.pack('<HHH', 0, 1, len(items))
    blob, pos = b'', 6 + 16 * len(items)
    for bw, bh, cc, res, planes, bits, img in items:
        ico += struct.pack('<BBBBHHII', bw, bh, cc, res, planes, bits, len(img), pos + len(blob))
        blob += img
    im = Image.open(io.BytesIO(ico + blob))
    best = max(im.ico.sizes(), key=lambda s: s[0] * s[1])
    im.size = best
    return im.convert('RGBA')


def steam_dirs():
    roots = []
    for base in (r'C:\Program Files (x86)\Steam', r'C:\Program Files\Steam'):
        vdf = os.path.join(base, 'steamapps', 'libraryfolders.vdf')
        if os.path.exists(vdf):
            roots += [p.replace('\\\\', '\\') for p in re.findall(r'"path"\s+"([^"]+)"', open(vdf, encoding='utf8', errors='replace').read())]
            roots.append(base)
    return list(dict.fromkeys(roots))


def do_pc(id_):
    if id_ in PC_ZIPS:
        zname, member = PC_ZIPS[id_]
        with zipfile.ZipFile(os.path.join(ROOT, zname)) as z:
            data = z.read(member)
        how = 'program icon: %s in %s' % (member, zname)
    else:
        app, exe = STEAM[id_]
        data = None
        for lib in steam_dirs():
            acf = os.path.join(lib, 'steamapps', 'appmanifest_%s.acf' % app)
            if not os.path.exists(acf):
                continue
            inst = re.search(r'"installdir"\s+"([^"]+)"', open(acf, encoding='utf8', errors='replace').read())
            d = os.path.join(lib, 'steamapps', 'common', inst.group(1)) if inst else None
            if not d or not os.path.isdir(d):
                continue
            for dp, _, files in os.walk(d):
                for f in files:
                    if (exe and f.lower() == exe.lower()) or (not exe and f.lower().endswith('.exe') and 'crash' not in f.lower()
                                                               and 'unity' not in f.lower()):
                        data = open(os.path.join(dp, f), 'rb').read()
                        how = 'program icon: ' + os.path.join(dp, f)
                        break
                if data:
                    break
        if data is None:
            print('%-22s not installed here (Steam %s): cover crop' % (id_, app))
            return
    img = pe_icon(data)
    if img is None:
        print('%-22s no icon in the program' % id_)
        return
    if id_ == 'polybius':
        img = off_white(img, STEAM[id_][0])
        how += ", its white edge taken off (as Steam's)"
    save(id_, img, how)


# Polybius (owner 2026-12-23: "a very untidy crop"): its program's icon was cut from white and keeps a ragged white
# edge; Steam's own small copy (32 x 32) sits on black without one. The program's picture, nowhere brighter than Steam's
# has it, four times the size (over 128 pixels the launcher draws it smooth).
def off_white(img, app):
    import numpy as np
    small = [f for f in glob.glob(r'C:\Program Files (x86)\Steam\appcache\librarycache\%s\*.jpg' % app)
             if Image.open(f).size == (32, 32)]
    if not small:
        print("  Steam's own icon of %s isn't here: the white edge stays" % app)
        return img
    light = np.array([0.3, 0.59, 0.11])
    a = np.asarray(img).astype(float)
    on_black = np.asarray(Image.open(small[0]).convert('RGB').resize(img.size, Image.LANCZOS)).astype(float)
    k = np.clip((on_black @ light + 14) / (a[..., :3] @ light + 1), 0, 1)
    a[..., :3] *= k[..., None]
    a[..., :3] *= a[..., 3:] / 255
    out = Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGBA')
    return out.resize((img.width * 4, img.height * 4), Image.LANCZOS)


def do_claw(id_):
    save(id_, Image.open(os.path.join(ROOT, 'art', 'claws', CLAWS[id_] + '.png')).convert('RGBA'),
         'its claw: art/claws/%s.png' % CLAWS[id_])


def do_space_horse(id_):
    """Space Horse (owner: "a lurid neon icon"): Tempest 2000's claw in the cover's neon (magenta to acid green, a
    hot pink bloom) over the light synth - deep violet with cyan / magenta rings."""
    from PIL import ImageChops, ImageDraw, ImageFilter
    S = 256
    claw = Image.open(os.path.join(ROOT, 'art', 'claws', 't2k.png')).convert('RGBA')
    w = int(S * 0.86)
    claw = claw.resize((w, round(claw.height * w / claw.width)), Image.LANCZOS)
    a = claw.getchannel('A').point(lambda v: 255 if v > 200 else 0).filter(ImageFilter.GaussianBlur(2.2))
    a = a.point(lambda v: 0 if v < 90 else min(255, (v - 90) * 4))   # the body solid (not its glow), edge smoothed
    grad = Image.new('RGB', claw.size)
    gd = ImageDraw.Draw(grad)
    for y in range(claw.height):   # magenta at the prongs to acid green at the point
        t = y / max(1, claw.height - 1)
        gd.line([(0, y), (claw.width, y)], fill=(int(255 * (1 - t) + 170 * t), int(30 * (1 - t) + 255 * t),
                                                  int(230 * (1 - t) + 40 * t)))
    bg = Image.new('RGB', (S, S), (22, 0, 44))
    d = ImageDraw.Draw(bg)
    for i, r in enumerate(range(S, 10, -18)):   # the light synth: rings in turn cyan / magenta / violet
        col = [(0, 230, 255), (255, 0, 200), (120, 40, 255)][i % 3]
        d.ellipse([S / 2 - r / 2, S / 2 - r / 2, S / 2 + r / 2, S / 2 + r / 2], outline=col, width=3)
    bg = Image.blend(Image.new('RGB', (S, S), (22, 0, 44)), bg.filter(ImageFilter.GaussianBlur(1.2)), 0.85)
    ox, oy = (S - claw.width) // 2, (S - claw.height) // 2 + 6
    m = Image.new('L', (S, S), 0)
    m.paste(a, (ox, oy))
    glow = m.filter(ImageFilter.GaussianBlur(16))
    bg = ImageChops.add(bg, ImageChops.multiply(Image.new('RGB', (S, S), (255, 40, 210)), glow.convert('RGB')))
    bg.paste(grad, (ox, oy), a)
    save(id_, bg.convert('RGBA'), "Tempest 2000's claw (art/claws/t2k.png) in neon over light synth rings")


def do_lightsynth(id_):
    save(id_, Image.open(os.path.join(ROOT, 'res', 'lightsynth', 'icons', LIGHTSYNTH[id_] + '.png')).convert('RGBA'),
         'Lightsynth icon ' + LIGHTSYNTH[id_])


def main():
    want = [a for a in sys.argv[1:] if not a.startswith('--')]
    import make_icon_covers as mic
    every = list(SPRITES) + list(ST_SPRITES) + ['defender_2000'] + list(CHARS) + list(GLYPHS) + list(COVER_CROPS) + list(SHIPS) + list(mic.GAMES) + list(PC_ZIPS) + \
        [k for k in STEAM if k not in SHIPS] + list(LIGHTSYNTH) + list(CLAWS) + ['t2500']
    for id_ in want or every:
        if id_ in SPRITES: do_sprite(id_)
        elif id_ in ST_SPRITES: do_st(id_)
        elif id_ in SHIPS: do_ship(id_)
        elif id_ in COVER_CROPS: do_cover(id_)
        elif id_ == 'defender_2000': do_d2k(id_)
        elif id_ in CHARS: do_char(id_)
        elif id_ in GLYPHS: do_glyphs(id_)
        elif id_ in mic.GAMES: do_ios(id_)
        elif id_ in PC_ZIPS or id_ in STEAM: do_pc(id_)
        elif id_ in LIGHTSYNTH: do_lightsynth(id_)
        elif id_ in CLAWS: do_claw(id_)
        elif id_ == 't2500': do_space_horse(id_)
        else: print('%-22s no recipe' % id_)


if __name__ == '__main__':
    main()
