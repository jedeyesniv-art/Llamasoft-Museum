"""The games' own documents (manuals, instruction sheets, newsletters, Jeff Minter's writing) as the museum shows them.

  python -I tools/museum/documents.py [tile/id ...]     (none: every row of documents.tsv)
  python -I tools/museum/documents.py --text SOURCE     (a source's words, as they would come out)
  (needs Pillow and pypdfium2: pip install pypdfium2; for a .cbr UnRAR or 7-Zip)

documents.tsv (beside this) + quarantine\\documents, reference\\ and the game folders -> Museum\\documents:
  <tile>.json         a game's list, in the table's order: path, kind, about, ship, pages [[w, h], ...] or text
  <tile>\\<id>\\       a scan's pages 01.webp ..., thumb.webp
  <tile>\\<id>.txt     an article's words: a paragraph a line; "# " a heading, "## " a small one, "- " a bullet
A document of several games is kept once, under the first. src/museum/about.gd lists them, doc_view.gd shows the pages.
"""
import glob
import html
import html.parser
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ROOTS = [os.path.join(ROOT, 'quarantine', 'documents'), os.path.join(ROOT, 'quarantine', 'covers', 'ia'), ROOT]
OUT = os.path.join(ROOT, 'Museum', 'documents')
WIDE, WIDE_SPREAD = 2000, 2800      # a page is no wider; two pages side by side
DOTS = 6_600_000                    # ... nor larger in all (its memory on the card: 35 MB)
TYPED = 1600                        # a typed PDF page is drawn this wide
THUMB = 240                         # a thumbnail's height
Image.MAX_IMAGE_PIXELS = 200_000_000


def find(rel):
    for r in ROOTS:
        p = os.path.join(r, rel)
        if os.path.exists(p):
            return p
    sys.exit(f'not here: {rel}')


# ---------------------------------------------------------------------------------------------------- the scans
def pages_of(src):
    """A source's pages: a picture, a folder of an archive's (x.zip!name, x.cbr), a PDF; '#2-7,9' some of them,
    '@90' turned (clockwise)."""
    src, _, turn = src.partition('@')
    src, _, some = src.partition('#')
    src, _, member = src.partition('!')
    f = find(src)
    low = f.lower()
    want = None
    if some:
        want = []
        for part in some.split(','):
            a, _, b = part.partition('-')
            want += range(int(a), int(b or a) + 1)
    if low.endswith('.zip'):
        with zipfile.ZipFile(f) as z:
            ims = [Image.open(io.BytesIO(z.read(member)))]
    elif low.endswith('.cbr'):
        with tempfile.TemporaryDirectory() as t:
            unrar, seven = r'C:\Program Files\WinRAR\UnRAR.exe', shutil.which('7z')
            cmd = [unrar, 'x', '-idq', f, t + os.sep] if os.path.exists(unrar) else [seven or '7z', 'x', '-o' + t, f]
            subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
            names = sorted(glob.glob(os.path.join(t, '**', '*.jpg'), recursive=True))
            ims = []
            for n, name in enumerate(names):
                if want is None or n + 1 in want:
                    with Image.open(name) as im:
                        ims.append(im.convert('RGB'))
        want = None
    elif low.endswith('.pdf'):
        import pypdfium2 as pdfium
        import pypdfium2.raw as raw
        d = pdfium.PdfDocument(f)
        ims = []
        for n in range(len(d)):
            if want is not None and n + 1 not in want:
                continue
            p = d[n]
            dots = [max(o.get_px_size()) for o in p.get_objects(filter=[raw.FPDF_PAGEOBJ_IMAGE])]
            long = max(p.get_size())
            whole = [x for x in dots if x > 500]      # (a scan: at its own size; typed: TYPED)
            text = p.get_textpage().count_chars() if not whole else 0
            to = max(whole) if whole and not text else TYPED * long / p.get_width()
            im = p.render(scale=min(to, 6000) / long).to_pil().convert('RGB')
            if not text and min(c[0] for c in im.getextrema()) > 200:
                print(f'  {os.path.basename(f)}: page {n + 1} is empty, left out')
                continue
            ims.append(im)
        want = None
    else:
        ims = [Image.open(f)]
    if want is not None:
        ims = [im for n, im in enumerate(ims) if n + 1 in want]
    return [im.convert('RGB').rotate(-int(turn), expand=True) if turn else im.convert('RGB') for im in ims]


def fitted(im):
    wide = WIDE_SPREAD if im.width > im.height * 1.15 else WIDE
    k = min(1.0, wide / im.width, (DOTS / (im.width * im.height)) ** 0.5)
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS) if k < 1.0 else im


# ---------------------------------------------------------------------------------------------------- the words
class Words(html.parser.HTMLParser):
    """A web page's own words, from the part of it that is the article (the sites' menus and comments left out)."""
    SKIP = {'script', 'style', 'head', 'object', 'noscript', 'title', 'form', 'button', 'select', 'textarea'}
    BLOCK = {'p', 'div', 'table', 'tr', 'td', 'ul', 'ol', 'li', 'hr', 'blockquote', 'center', 'pre', 'h1', 'h2', 'h3',
             'h4', 'h5', 'h6', 'dl', 'dt', 'dd', 'body', 'img'}
    VOID = {'br', 'img', 'hr', 'input', 'meta', 'link', 'param', 'embed', 'area', 'base', 'col'}

    def __init__(self, root):
        super().__init__(convert_charrefs=True)
        self.root, self.depth, self.skip = root, (1 if root is None else 0), 0
        self.out, self.cur, self.kind, self.pre = [], '', '', False

    def flush(self):
        if self.pre:      # (typed text: its lines count)
            self.out += reflow(self.cur)
            self.cur = ''
            return
        t = ' '.join(self.cur.split())
        if t:
            self.out.append(self.kind + t)
        self.cur = ''

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag in self.SKIP:
            self.skip += 1
            return
        if self.root and not self.depth:
            if tag == 'div' and self.root in ((a.get('id') or '') + ' ' + (a.get('class') or '')).split():
                self.depth = 1
            return
        if self.root and self.depth and tag == 'div':
            self.depth += 1
            if any(x in (a.get('class') or '') for x in ('sharedaddy', 'wp-caption-dd')):
                self.skip += 1
        if tag == 'br':
            self.cur += '\n'
            if not self.pre and re.search(r'\n[ \t]*\n[ \t]*$', self.cur):      # (two: a paragraph)
                self.flush()
        elif tag in self.BLOCK:
            self.flush()
            self.pre = self.pre or tag == 'pre'
            self.kind = {'h1': '# ', 'h2': '# ', 'h3': '## ', 'li': '- '}.get(tag, '')

    def handle_endtag(self, tag):
        if tag in self.SKIP:
            self.skip = max(0, self.skip - 1)
            return
        if self.root and self.depth and tag == 'div':
            self.flush()
            self.depth -= 1
            if not self.depth:
                self.root = '\0 done'
        if tag in self.BLOCK:
            self.flush()
            self.kind = ''
            self.pre = self.pre and tag != 'pre'

    def handle_data(self, d):
        if self.depth and not self.skip:
            self.cur += d


def web(s):
    root = None
    if 'entry-content' in s:
        root = 'entry-content'
    elif 'id="leftcol"' in s:
        root = 'leftcol'
    w = Words(root)
    w.feed(s)
    w.flush()
    out = w.out
    if root == 'leftcol' and out:
        out = out[1:]      # (the green bar: the page's name)
    return out


def reflow(s):
    """A text file's lines back into paragraphs: one whose lines are as wide as a screen is running text, joined;
    anything else (a list, a table) stays a line each."""
    out = []
    for block in re.split(r'\n[ \t]*\n', s.expandtabs(8).replace('\r', '').replace('\f', '\n\n').replace('\x1a', '')):
        lines = [x.rstrip() for x in block.split('\n') if x.strip(' \t-=_*~+|#.')]
        if not lines:
            continue
        body = [x.strip() for x in lines]
        long = [len(x) for x in body[:-1]]
        if len(body) == 1:
            t = body[0]
            out.append(('## ' if len(t) < 60 and (t.isupper() or re.match(r'^\d+[.:)] ?\w', t)) and len(t) > 3 else '') + t)
        elif sum(long) / len(long) > 42:
            cur = body[0]
            for i, x in enumerate(body[1:], 1):
                indent = len(lines[i]) - len(lines[i].lstrip()) > len(lines[i - 1]) - len(lines[i - 1].lstrip()) + 1
                if indent and len(body[i - 1]) < max(long) * 0.85 or re.match(r'^([-*o]|\d+[.)]) ', x):
                    out.append(cur)
                    cur = x
                else:
                    cur += ' ' + x
            out.append(cur)
        else:
            out += body
    return [re.sub(r'  +', '  ', x) if x.count('  ') < 2 else re.sub(r'  +', '   ', x) for x in out]


def words_of(src):
    src, _, cut = src.partition('#')            # ('#FROM..TO': from the first words to the last ones, both kept)
    src, _, member = src.partition('!')
    f = find(src)
    b = zipfile.ZipFile(f).read(member) if member else open(f, 'rb').read()
    try:
        s = b.decode('utf-8')
    except UnicodeDecodeError:
        s = b.decode('cp1252' if '<' in b[:3000].decode('latin-1') else 'cp437', 'replace')
    if cut:
        a, _, z = cut.partition('..')
        i = s.index(a)
        s = s[i:s.index(z, i) + len(z)] if z else s[i:]
    name = (member or src).lower()
    if name.endswith(('.htm', '.html', '.php')):
        out = web(s)
    elif name.endswith('.md'):
        out = [re.sub(r'^#+ ', lambda m: '# ' if len(m[0]) < 4 else '## ', ' '.join(p.split()))
               for p in re.split(r'\n\s*\n|\n(?=[-#])|(?<=\n)(?=#)', s) if p.strip()]
    else:
        out = reflow(s)
    tidy = []
    for p in out:
        p = p.replace('{', '(').replace('}', ')').replace('\u00a0', ' ').strip()      # ({A} would be a button)
        if len(p) < 80 and re.match(r'(- )?(Back to|Return to|Next up|Continue to|Skip to|Now proceed|Link to previous|Home$|Download)', p):
            continue      # (the site's own links)
        if re.sub(r'[^\w]', '', p) and not (tidy and tidy[-1] == p):
            tidy.append(p)
    return tidy


def is_words(src):
    return re.sub(r'#.*', '', src).lower().endswith(('.htm', '.html', '.php', '.txt', '.md', '.doc'))


# ---------------------------------------------------------------------------------------------------- the table
def make(to, sources):
    """One document made at `to`; what its entry in the lists says."""
    os.makedirs(os.path.dirname(to), exist_ok=True)
    if is_words(sources[0].partition(' = ')[2] or sources[0]):
        lines = []
        for s in sources:
            title, eq, rest = s.partition(' = ')      # ('A title = source': a chapter)
            if eq:
                lines.append('# ' + title.strip())
                s = rest.strip()
            got = words_of(s)
            if len(sources) == 1 and got and got[0].startswith('# ') and sum(x.startswith('# ') for x in got) == 1:
                got = got[1:]      # (its title: the card has it)
            lines += got
        with open(to + '.txt', 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(lines) + '\n')
        return {'text': True, 'size': sum(map(len, lines))}
    os.makedirs(to, exist_ok=True)
    for old in os.listdir(to):      # (ours: a page fewer than last time)
        if re.fullmatch(r'\d\d\.webp|thumb\.webp', old):
            os.remove(os.path.join(to, old))
    sizes, size, n = [], 0, 0
    for s in sources:
        for im in pages_of(s):
            n += 1
            if n == 1:
                t = im.copy()
                t.thumbnail((THUMB * 2, THUMB), Image.LANCZOS)
                t.save(os.path.join(to, 'thumb.webp'), quality=85)
            im = fitted(im)
            name = os.path.join(to, f'{n:02d}.webp')
            im.save(name, 'WEBP', quality=86, method=4)
            size += os.path.getsize(name)
            sizes.append(im.size)
    return {'pages': sizes, 'size': size}


def main():
    if sys.argv[1:2] == ['--text']:
        sys.stdout.reconfigure(encoding='utf-8')
        print('\n'.join(words_of(sys.argv[2])))
        return
    only = set(sys.argv[1:])
    rows = []
    for line in open(os.path.join(HERE, 'documents.tsv'), encoding='utf-8'):
        if line.strip() and not line.startswith('#'):
            tiles, did, kind, about, ship, _whose, sources = line.rstrip('\n').split('\t')
            rows.append((tiles.split(','), did, kind, about, ship, [s.strip() for s in sources.split(' + ')]))
    names = [f'{t[0]}/{d}' for t, d, *_ in rows]
    assert len(set(names)) == len(names), 'an id twice'
    if only - set(names):
        sys.exit(f'not in documents.tsv: {only - set(names)}')
    from concurrent.futures import ProcessPoolExecutor
    keep = os.path.join(OUT, 'made.json')      # (what each entry says: for a run of some rows only)
    made = json.load(open(keep, encoding='utf-8')) if only and os.path.exists(keep) else {}
    todo = [(n, r) for n, r in zip(names, rows) if not only or n in only]
    with ProcessPoolExecutor(max_workers=max(1, (os.cpu_count() or 4) // 2)) as pool:
        jobs = [(n, pool.submit(make, os.path.join(OUT, *n.split('/')), r[5])) for n, r in todo]
        for n, j in jobs:
            made[n] = j.result()
            m = made[n]
            print(f"{n}: " + (f"{len(m['pages'])} pages, {m['size'] / 1e6:.1f} MB" if 'pages' in m else f"{m['size']} letters"))
    lists = {}
    for n, (tiles, _did, kind, about, ship, _s) in zip(names, rows):
        it = {'path': n, 'kind': kind, 'about': about, 'ship': ship}
        it.update({k: v for k, v in made[n].items() if k != 'size'})
        for t in tiles:
            lists.setdefault(t, []).append(it)
    for old in glob.glob(os.path.join(OUT, '*.json')):
        os.remove(old)
    for t, l in lists.items():
        assert os.path.exists(os.path.join(ROOT, 'docs', 'games', t + '.md')), f'no such game: {t}'
        with open(os.path.join(OUT, t + '.json'), 'w', encoding='utf-8', newline='\n') as f:
            json.dump(l, f, indent=1)
    with open(keep, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(made, f)
    print(f'{len(rows)} documents, {len(lists)} games, {sum(m["size"] for m in made.values()) / 1e6:.0f} MB')


if __name__ == '__main__':
    main()
