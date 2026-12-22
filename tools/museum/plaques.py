"""The museum's placards: its info panels drawn as pictures (owner 2026-12-20: "the text formatting of the Vic and C64
info panels is poorly formatted. Let's make it look more like a real museum in terms of quality and design. We should
then use that look for our info panels going forwards. It should be classic and clean with a hint of retro. We could
use the design ethos from the Collection key art to tie concepts together").

THE LOOK (every placard): a warm paper card; across its top a band of the key art's own field - its dark orange, its
scanlines - with the subject's name in the key art's pixel letters (tools/steam_art.py FONT) and our llama at its right;
under it a kicker (what it is, who made it, when) in tracked capitals in the field's orange; then the text in Inter
(the museum's typeface, res/museum/fonts) - a paragraph on the left, a list (a year in orange, a title) under it; on the
right AT A GLANCE, facts with fine rules between; at the foot the museum's name and a thin scanline strip.

A placard here is a dict in PLAQUES; the museum hangs Museum\\art\\plaques\\<name>.png (main.gd _placard; reader.gd
reads it close). A new one: add it here, run this, hang it.

OUT OF ORDER SIGNS (owner 2026-12-20: a game the visitor hasn't got - "like in a museum a red rope attached to small
decorative pillars and a sign in front saying Out of Order. The sign should say to either add a copy of their game to
the Games folder ... or link to the Steam page ... "Give Jeff money, buy this game on Steam now!" ... formatted in our
museum art style"): SIGNS, each drawn as ooo_<name>.png - the band says OUT OF ORDER, then the games, then what to do.
The museum stands them on their posts (out_of_order.gd); A at one opens the Steam page / the Game Files folder.

THE ROOM BOARDS (owner 2026-12-22: "Each room we should have an information board ... roughly A3 size with our Museum
colourway ... an md file where I can edit the text"): the same look on a landscape A3, their words read from
docs/museum/BOARDS.md (its head says how one is written); drawn as board_<name>.png, hung by boards.gd. The text is
set as large as fits; too long for the smallest size, it is said and not drawn. boards.bat runs it.

python -I tools/museum/plaques.py --boards [name ...] [--out DIR]
python -I tools/museum/plaques.py [name ...] [--out DIR]       (default: all, into Museum\\art\\plaques)
"""
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.dont_write_bytecode = True   # (no __pycache__ left in tools\)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import steam_art  # noqa: E402  (the key art: its field, its ink, its letters, its llama)

FONT_FILE = os.path.join(ROOT, "res", "museum", "fonts", "InterVariable.ttf")

W, H = 2880, 1920              # 3.6 x 2.4 m at 800 px a metre
PX = 6                         # the band's cells (its scanlines)
BAND = 64 * PX                 # the band's height
M = 150                        # the margin
SPLIT = 1720                   # the right column's left edge
PAPER = (244, 237, 223)
INK = (36, 29, 25)
SOFT = (112, 94, 82)           # the secondary text
RULE = (214, 200, 180)
ORANGE = steam_art.FIELD

PLAQUES = {
    "vic20": {
        "title": "COMMODORE VIC-20",
        "kicker": "HOME COMPUTER  ·  COMMODORE  ·  1981",
        "body": "Commodore's first colour home computer, and the first computer of any kind to sell a million. "
                "Its VIC chip drew 22 columns of big, bright characters; its price brought it into homes all over "
                "Britain. Llamasoft began here: Jeff Minter's first games were written for it, fast shoot-'em-ups "
                "squeezed into a few kilobytes, already full of camels, llamas and colour. Gridrunner, in 1982, was "
                "the hit that put Llamasoft on the map.",
        "list_head": "LLAMASOFT ON THE VIC-20",
        "list": [("1981", "Deflex V"), ("1982", "3D Labyrinth"), ("1982", "Ratman"), ("1982", "Blitzkrieg"),
                 ("1982", "Rox III"), ("1982", "Abductor"), ("1982", "Gridrunner"), ("1982", "Andes Attack"),
                 ("1983", "Laser Zone"), ("1983", "Traxx"), ("1983", "Matrix"), ("1983", "Metagalactic Llamas"),
                 ("1984", "Hellgate")],
        "facts": [("LAUNCHED", "1981 (in Japan in 1980, as the VIC-1001)"), ("PROCESSOR", "MOS 6502, about 1 MHz"),
                  ("MEMORY", "5 KB, 3.5 KB of it free for programs"), ("SCREEN", "22 × 23 characters, 16 colours"),
                  ("SOUND", "Three tone voices and a noise voice"), ("SOLD", "The first computer to pass a million")],
    },
    "c64": {
        "title": "COMMODORE 64",
        "kicker": "HOME COMPUTER  ·  COMMODORE  ·  1982",
        "body": "Sixty-four kilobytes, eight hardware sprites, smooth scrolling and the SID chip's three-voice "
                "synthesiser made the Commodore 64 the best-selling home computer model there has been. Llamasoft's "
                "games grew up on it - bigger, stranger and more musical: the Mutant Camels, Hover Bovver, Ancipital, "
                "Mama Llama, Batalyx and Iridis Alpha - and Psychedelia, the first of Jeff Minter's light synthesizers.",
        "list_head": "LLAMASOFT ON THE COMMODORE 64",
        "list": [("1983", "Attack of the Mutant Camels"), ("1983", "Gridrunner"), ("1983", "Laser Zone"),
                 ("1983", "Matrix"), ("1983", "Rox 64"), ("1983", "Hover Bovver"),
                 ("1984", "Revenge of the Mutant Camels"), ("1984", "Metagalactic Llamas"), ("1984", "Hellgate"),
                 ("1984", "Sheep in Space"), ("1984", "Ancipital"), ("1984", "Psychedelia"), ("1985", "Mama Llama"),
                 ("1985", "Batalyx"), ("1986", "Iridis Alpha"), ("1987", "Return of the Mutant Camels"),
                 ("1987", "Voidrunner")],
        "facts": [("LAUNCHED", "1982"), ("PROCESSOR", "MOS 6510, about 1 MHz"), ("MEMORY", "64 KB"),
                  ("SCREEN", "320 × 200, 16 colours, 8 hardware sprites"),
                  ("SOUND", "SID: three voices, four waveforms, a filter"),
                  ("SOLD", "More than any other single computer model")],
    },
}


# The out of order signs: name -> (the games on it, Steam or brought, what to bring)
SIGNS = {
    "t4k": (["Tempest 4000"], "steam", ""),
    "tv": (["Space Giraffe", "Gridrunner Revolution"], "steam", ""),
    "goatup": (["Goat Up VR"], "steam", "Goat Up VR comes with Minotaur Arcade Volume 1"),   # (what: who sells it)
    "akka_arrh": (["Akka Arrh"], "steam", ""),
    "i_robot": (["I, Robot"], "steam", ""),
    "polybius": (["Polybius"], "steam", ""),
    "t3k": (["Tempest 3000 (Nuon)"], "byo", "its disc image"),
    "txk_vita": (["TxK (PlayStation Vita)"], "byo", "its game folder (PCSB00494) and the Vita's firmware"),
    "tunnel": (["VLM-2 (Nuon)", "The VLM (Jaguar CD)"], "byo", "the Nuon's firmware or the VLM's disc"),
}
SW, SH = 1200, 1060            # a sign: 0.6 x 0.53 m


def sign(name):
    deck = name.endswith("_deck")   # (a Steam game's sign on the Steam Deck: the museum can't start it there yet)
    games, kind, what = SIGNS[name[:-5] if deck else name]
    img = Image.new("RGB", (SW, SH), PAPER)
    cw, ch = SW // PX, 44
    g = steam_art.Grid(cw, ch)
    k = 2
    g.put(steam_art.text_cells("OUT OF ORDER"), 70 // PX, (ch - 7 * k) // 2, k)
    g.put(steam_art.LLAMA, cw - 70 // PX - len(steam_art.LLAMA[0]), (ch - len(steam_art.LLAMA)) // 2, 1)
    img.paste(g.render(PX).convert("RGB"), (0, 0))
    d = ImageDraw.Draw(img)
    m = 80
    y = ch * PX + 70
    for game in games:   # the games, as a kicker
        tracked(d, (m, y), game.upper(), font(40, 700), ORANGE, 5)
        y += 62
    y += 30
    d.line([(m, y), (SW - m, y)], fill=RULE, width=3)
    y += 50
    if kind == "steam":
        head = "Give Jeff money, buy this game on Steam now!" if len(games) == 1 else "Give Jeff money, buy these games on Steam now!"
        names = " and ".join(games)
        body = ("%s %s installed on this PC. Buy %s on Steam, install %s, and this exhibit opens the next time "
                "the museum does." % (names, "isn't" if len(games) == 1 else "aren't", "it" if len(games) == 1 else "them",
                                      "it" if len(games) == 1 else "them"))
        if what: body = what + ", which isn't installed on this PC. Buy it on Steam, install it, and this exhibit opens the next time the museum does."
        if deck:
            head = "Not on the Steam Deck yet."
            body = ("The museum can't start Steam games on the Steam Deck yet. Play %s from your Steam library, or walk "
                    "the museum on a Windows PC to see %s here." % (" and ".join(games), "it" if len(games) == 1 else "them"))
    else:
        head = "Add your copy of this game to the Game Files folder." if len(games) == 1 else "Add your copy to the Game Files folder."
        body = ("Bring %s: put it in the Game Files folder beside the museum, whatever it is called, and it is found "
                "the next time the museum opens." % what)
    hf = font(66, 700)
    for line in wrap(head, hf, SW - 2 * m):
        d.text((m, y), line, font=hf, fill=INK)
        y += 84
    y += 36
    bf = font(40, 400)
    lines = wrap(body, bf, SW - 2 * m)
    assert y + 58 * len(lines) < SH - 110, "%s: the body runs into the footer" % name
    for line in lines:
        d.text((m, y), line, font=bf, fill=SOFT)
        y += 58
    tracked(d, (m, SH - 100), "THE LLAMASOFT MUSEUM", font(26, 650), SOFT, 6)
    img.paste(steam_art.Grid.field(SW, 4 * PX, PX).convert("RGB"), (0, SH - 4 * PX))
    return img


def font(size, weight):
    f = ImageFont.truetype(FONT_FILE, size)
    f.set_variation_by_axes([min(32, max(14, size * 0.5)), weight])   # (optical size, weight)
    return f


def tracked(d, xy, text, f, fill, track):
    """Text letter by letter, `track` pixels apart beyond the font's own spacing (capitals, labels)."""
    x, y = xy
    for ch in text:
        d.text((x, y), ch, font=f, fill=fill)
        x += f.getlength(ch) + track
    return x


def typeset(text):
    """Printers' marks: apostrophes curled, a spaced hyphen an en dash."""
    return text.replace(" - ", " \u2013 ").replace("'", "\u2019")


def wrap(text, f, width):
    text = typeset(text)
    lines, line = [], ""
    for word in text.split(" "):
        test = word if line == "" else line + " " + word
        if f.getlength(test) <= width:
            line = test
        else:
            lines.append(line)
            line = word
    lines.append(line)
    return lines


def band(p):
    """The key art's field across the top: the title in its letters, the llama at the right."""
    cw, ch = W // PX, BAND // PX
    g = steam_art.Grid(cw, ch)
    k = 3
    title = steam_art.text_cells(p["title"])
    g.put(title, M // PX, (ch - 7 * k) // 2, k)
    g.put(steam_art.LLAMA, cw - M // PX - len(steam_art.LLAMA[0]) * 2, (ch - len(steam_art.LLAMA) * 2) // 2, 2)
    return g.render(PX).convert("RGB")


def plaque(p):
    img = Image.new("RGB", (W, H), PAPER)
    img.paste(band(p), (0, 0))
    d = ImageDraw.Draw(img)
    # the kicker
    y = BAND + 70
    tracked(d, (M, y), p["kicker"], font(36, 600), ORANGE, 5)
    y += 100
    # the paragraph
    body = font(46, 400)
    top = y
    for line in wrap(p["body"], body, SPLIT - M - 130):
        d.text((M, y), line, font=body, fill=INK)
        y += 70
    # the list: two columns, a year and a title
    y += 56
    tracked(d, (M, y), p["list_head"], font(30, 700), ORANGE, 5)
    y += 56
    d.line([(M, y), (SPLIT - 130, y)], fill=RULE, width=3)
    y += 26
    rows = (len(p["list"]) + 1) // 2
    col = (SPLIT - 130 - M) // 2
    yf, tf = font(34, 650), font(38, 400)
    for i, (year, name) in enumerate(p["list"]):
        x = M + (i // rows) * col
        yy = y + (i % rows) * 58
        d.text((x, yy + 3), year, font=yf, fill=ORANGE)
        d.text((x + 120, yy), name, font=tf, fill=INK)
    # AT A GLANCE
    x0, x1 = SPLIT, W - M
    d.line([(SPLIT - 65, top), (SPLIT - 65, H - 200)], fill=RULE, width=3)
    y = top
    tracked(d, (x0, y), "AT A GLANCE", font(30, 700), ORANGE, 5)
    y += 64
    lf, vf = font(26, 650), font(38, 400)
    for i, (label, value) in enumerate(p["facts"]):
        tracked(d, (x0, y), label, lf, SOFT, 4)
        y += 42
        for line in wrap(value, vf, x1 - x0):
            d.text((x0, y), line, font=vf, fill=INK)
            y += 52
        y += 22
        if i < len(p["facts"]) - 1:
            d.line([(x0, y), (x1, y)], fill=RULE, width=2)
            y += 28
    # the foot: the museum's name, a scanline strip
    tracked(d, (M, H - 112), "THE LLAMASOFT MUSEUM", font(26, 650), SOFT, 6)
    img.paste(steam_art.Grid.field(W, 4 * PX, PX).convert("RGB"), (0, H - 4 * PX))
    return img


BOARDS_MD = os.path.join(ROOT, "docs", "museum", "BOARDS.md")
BW, BH = 2480, 1754            # a board: A3 across, 150 dots an inch
BM = 130                       # its margin
BSPLIT = 1440                  # the right column's left edge
SIZES = range(58, 33, -1)      # the text's sizes tried, the largest first


def read_boards():
    """BOARDS.md: name -> {title, line, era: [paragraphs], room: [paragraphs], list: [(year, words)]}."""
    with open(BOARDS_MD, encoding="utf-8-sig") as f:
        text = re.sub(r"<!--.*?-->", "", f.read(), flags=re.S)
    boards = {}
    for part in re.split(r"^## +", text, flags=re.M)[1:]:
        name, _, rest = part.partition("\n")
        b = {"title": "", "line": "", "foot": "", "era": [], "room": [], "list": []}
        into, para = None, []
        for raw in rest.split("\n") + [""]:
            s = raw.strip()
            head = re.match(r"###\s+(.*)", s)
            field = re.match(r"(Title|Line|Foot):\s*(.*)", s) if into is None else None
            if (not s or head or s.startswith("- ")) and para:
                b[into].append(" ".join(para))
                para = []
            if head:
                into = {"the era": "era", "in this room": "room", "about": "era", "games": "room"}.get(head.group(1).strip().lower())
                if into is None: sys.exit('BOARDS.md, %s: "### %s" is not one of the headings' % (name.strip(), head.group(1)))
            elif field: b[field.group(1).lower()] = field.group(2)
            elif s.startswith("- "):
                year, bar, words = s[2:].partition("|")
                b["list"].append((year.strip(), words.strip()) if bar else ("", s[2:].strip()))
            elif s:
                if into is None: sys.exit("BOARDS.md, %s: words before the first ### heading: %s" % (name.strip(), s))
                para.append(s)
        boards[name.strip()] = b
    return boards


CARDS = ("pocketpc", "ipad", "vita")   # the handhelds' (owner 2026-12-22: "give the handhelds our Museum colourway")
CW, CH, CPX = 1240, 1960, 8           # 0.72 x 1.14 m


def card(name, b):
    """A handheld's card: the boards' look, upright: the words, the games under them, its foot line."""
    img = Image.new("RGB", (CW, CH), PAPER)
    cw, ch, m = CW // CPX, 32, 80
    g = steam_art.Grid(cw, ch)
    title = b["title"].upper()
    odd = sorted(set(c for c in title if c not in steam_art.FONT))
    if odd: sys.exit("BOARDS.md, %s: the title's letters have no %s" % (name, " ".join(odd)))
    cells = steam_art.text_cells(title)
    if len(cells[0]) > cw - 2 * (m // CPX) - len(steam_art.LLAMA[0]) - 4: sys.exit("BOARDS.md, %s: the title is too long for the band" % name)
    g.put(cells, m // CPX, (ch - 7) // 2, 1)
    g.put(steam_art.LLAMA, cw - m // CPX - len(steam_art.LLAMA[0]), (ch - len(steam_art.LLAMA)) // 2, 1)
    img.paste(g.render(CPX).convert("RGB"), (0, 0))
    d = ImageDraw.Draw(img)
    top, width = ch * CPX + 60, CW - 2 * m
    tracked(d, (m, top), typeset(b["line"]), font(36, 650), ORANGE, 3)
    ff = font(36, 500)
    last = wrap(b["foot"], ff, width) if b["foot"] else []
    foot = CH - 70 - 52 * len(last)

    def words(size, draw):
        y, f = top + 100, font(size, 500)
        for p in b["era"] + b["room"]:
            for line in wrap(p, f, width):
                if draw: d.text((m, y), line, font=f, fill=INK)
                y += round(size * 1.48)
            y += round(size * 0.74)
        if b["list"]:
            y += 14
            if draw:
                d.line([(m, y), (CW - m, y)], fill=RULE, width=3)
                tracked(d, (m, y + 34), "GAMES" if len(b["list"]) > 1 else "GAME", font(30, 700), ORANGE, 5)
            y += 100
            at = round(size * 2.8)
            for year, what in b["list"]:
                if draw: d.text((m, y), year, font=font(size, 700), fill=ORANGE)
                for line in wrap(what, f, width - at):
                    if draw: d.text((m + at, y), line, font=f, fill=INK)
                    y += round(size * 1.42)
        return y

    size = next((s for s in range(50, 33, -1) if words(s, False) <= foot - 40), 0)
    if not size:
        print("BOARDS.md, %s: too long, not drawn" % name)
        return None
    words(size, True)
    for i, line in enumerate(last): d.text((m, foot + 52 * i), line, font=ff, fill=SOFT)
    img.paste(steam_art.Grid.field(CW, 3 * CPX, CPX).convert("RGB"), (0, CH - 3 * CPX))
    print("%s: text size %d (of 34 .. 50)" % (name, size))
    return img


def board(name, b):
    img = Image.new("RGB", (BW, BH), PAPER)
    cw, ch = -(-BW // PX), 44
    g = steam_art.Grid(cw, ch)
    title = b["title"].upper().replace("\u2019", "'")
    odd = sorted(set(c for c in title if c not in steam_art.FONT))
    if odd: sys.exit("BOARDS.md, %s: the title's letters have no %s" % (name, " ".join(odd)))
    cells = steam_art.text_cells(title)
    room = cw - 2 * (BM // PX) - len(steam_art.LLAMA[0]) - 8
    k = 2 if len(cells[0]) * 2 <= room else 1
    if len(cells[0]) * k > room: sys.exit("BOARDS.md, %s: the title is too long for the band" % name)
    g.put(cells, BM // PX, (ch - 7 * k) // 2, k)
    g.put(steam_art.LLAMA, cw - BM // PX - len(steam_art.LLAMA[0]), (ch - len(steam_art.LLAMA)) // 2, 1)
    img.paste(g.render(PX).convert("RGB"), (0, 0))
    d = ImageDraw.Draw(img)
    y = ch * PX + 56
    tracked(d, (BM, y), typeset(b["line"]), font(34, 650), ORANGE, 3)
    top, foot = y + 96, BH - 150
    lw, rw = BSPLIT - 65 - 65 - BM, BW - BM - BSPLIT

    def column(x, width, head, paras, rows, size, draw):
        """One column at this text size: drawn or only measured; its foot."""
        y, f, lead = top, font(size, 500), round(size * 1.48)   # (a little heavy: read on a Deck's 800 lines)
        if draw: tracked(d, (x, y), head, font(30, 700), ORANGE, 5)
        y += 66
        for p in paras:
            for line in wrap(p, f, width):
                if draw: d.text((x, y), line, font=f, fill=INK)
                y += lead
            y += lead // 2
        if rows:
            yf, tf, step = font(size - 4, 700), font(size - 2, 500), round(size * 1.42)
            y += 10
            if draw: d.line([(x, y), (x + width, y)], fill=RULE, width=3)
            y += 26
            for year, words in rows:
                if draw and year: d.text((x, y + 2), typeset(year), font=yf, fill=ORANGE)
                at = round(size * 2.8) if year else 0
                for line in wrap(words, tf, width - at):
                    if draw: d.text((x + at, y), line, font=tf, fill=INK)
                    y += step
        return y

    cols = [(BM, lw, "THE ERA", b["era"], []), (BSPLIT, rw, "IN THIS ROOM", b["room"], b["list"])]
    size = next((s for s in SIZES if all(column(*c, s, False) <= foot for c in cols)), 0)
    if not size:
        over = [c[2] for c in cols if column(*c, SIZES[-1], False) > foot]
        print("BOARDS.md, %s: too long, not drawn - shorten %s" % (name, " and ".join(over)))
        return None
    for c in cols: column(*c, size, True)
    d.line([(BSPLIT - 65, top), (BSPLIT - 65, foot)], fill=RULE, width=3)
    tracked(d, (BM, BH - 96), "THE LLAMASOFT MUSEUM", font(26, 650), SOFT, 6)
    img.paste(steam_art.Grid.field(BW, 4 * PX, PX).convert("RGB"), (0, BH - 4 * PX))
    print("%s: text size %d (of %d .. %d)" % (name, size, SIZES[-1], SIZES[0]))
    return img


def main():
    args = sys.argv[1:]
    out = os.path.join(ROOT, "Museum", "art", "plaques")
    if "--out" in args:
        i = args.index("--out")
        out = args[i + 1]
        del args[i:i + 2]
    os.makedirs(out, exist_ok=True)
    if "--boards" in args:
        args.remove("--boards")
        boards = read_boards()
        bad = [n for n in args if n not in boards]
        if bad: sys.exit("BOARDS.md has no %s" % ", ".join(bad))
        done = [(n, (card if n in CARDS else board)(n, boards[n])) for n in args or boards]
        for n, img in done:
            if img is not None: img.save(os.path.join(out, "board_%s.png" % n))
        sys.exit(1 if any(img is None for _, img in done) else 0)
    for name in args or list(PLAQUES) + ["ooo_" + n for n in SIGNS] + ["ooo_%s_deck" % n for n in SIGNS if SIGNS[n][1] == "steam"]:
        path = os.path.join(out, name + ".png")
        (sign(name[4:]) if name.startswith("ooo_") else plaque(PLAQUES[name])).save(path)
        print(path)


if __name__ == "__main__":
    main()
