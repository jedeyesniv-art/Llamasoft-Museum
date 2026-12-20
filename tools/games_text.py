"""The games' text (docs/games/<tile id>.md; the format: docs/games/README.md).

python -I tools/games_text.py check [tiles.txt]   every file's headings, Summary / Plaque sizes, pad tokens; with a tile
                                                  list (llamasoft.exe --list-tiles=FILE): missing / extra files
python -I tools/games_text.py join [tiles.txt]    docs/games/ALL.md: every game in one document (the tile list's order,
                                                  else by year then name), for reading in one go
python -I tools/games_text.py tocheck             docs/games/TO-CHECK.md: every file's "To check" lines together
python -I tools/games_text.py ship OUT            OUT/<id>.md for a play folder's games/ (the launcher's info panel):
                                                  each file less its "To check" and "Sources" (owner 2026-12-20: the
                                                  questions about sources stay out of the launcher)
"""
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
DIR = os.path.join(ROOT, 'docs', 'games')
HEADS = ['Summary', 'Plaque', 'About', 'How to play', 'Controls', 'Versions', 'In this collection', 'To check', 'Sources']
TOKENS = {'A', 'B', 'X', 'Y', 'LB', 'RB', 'LT', 'RT', 'LS', 'RS', 'START', 'BACK'}
MADE = {'README.md', 'ALL.md', 'TO-CHECK.md'}


def read(i):
    with open(os.path.join(DIR, i + '.md'), encoding='utf-8') as f:
        return f.read()


def parts(text):
    """title, {field: value}, {heading: body}"""
    lines = text.splitlines()
    title = lines[0][2:].strip() if lines and lines[0].startswith('# ') else ''
    fields, secs, cur = {}, {}, None
    for line in lines[1:]:
        if line.startswith('## '):
            cur = line[3:].strip()
            secs[cur] = []
        elif cur is None:
            m = re.match(r'- (\w+): (.*)', line)
            if m:
                fields[m.group(1)] = m.group(2).strip()
        else:
            secs[cur].append(line)
    return title, fields, {k: '\n'.join(v).strip() for k, v in secs.items()}


def ids():
    return sorted(f[:-3] for f in os.listdir(DIR) if f.endswith('.md') and f not in MADE)


def tile_order(path):
    out = []
    with open(path, encoding='utf-8') as f:
        for line in f:
            p = line.rstrip('\n').split('\t')
            if p and p[0]:
                out.append(p[0])
    return out


def year_of(fields):
    m = re.search(r'\d{4}', fields.get('year', ''))
    return int(m.group()) if m else 9999


def order(argv):
    have = ids()
    if argv:
        want = tile_order(argv[0])
        return [i for i in want if i in have] + [i for i in have if i not in want]
    return sorted(have, key=lambda i: (year_of(parts(read(i))[1]), i))


def check(argv):
    bad = 0
    have = ids()
    if argv:
        want = tile_order(argv[0])
        for i in want:
            if i not in have:
                print('MISSING  ', i)
                bad += 1
        for i in have:
            if i not in want:
                print('NO TILE  ', i)
                bad += 1
    for i in have:
        text = read(i)
        title, fields, secs = parts(text)
        notes = []
        if not title:
            notes.append('no title')
        if fields.get('id') != i:
            notes.append('id field is %r' % fields.get('id'))
        for k in ('year', 'machines', 'by'):
            if k not in fields:
                notes.append('no %s field' % k)
        if [h for h in secs] != HEADS:
            notes.append('headings: ' + ', '.join(h for h in HEADS if h not in secs) +
                         (' / extra or out of order' if set(secs) - set(HEADS) or len(secs) == len(HEADS) else ''))
        s = secs.get('Summary', '')
        if not s or len(s) > 110 or '\n' in s:
            notes.append('summary %d characters' % len(s))
        n = len(secs.get('Plaque', '').split())
        if secs.get('Plaque', '') != 'None.' and not 40 <= n <= 60:
            notes.append('plaque %d words' % n)
        for t in re.findall(r'\{([^}]*)\}', text):
            if t not in TOKENS:
                notes.append('token {%s}' % t)
        longest = max(len(line) for line in text.splitlines())
        if longest > 120:
            notes.append('a line of %d characters' % longest)
        if notes:
            bad += 1
            print('%-24s %s' % (i, '; '.join(notes)))
    print('%d files, %d with something to fix' % (len(have), bad))
    return 1 if bad else 0


def join(argv):
    out = ['# The Llamasoft Museum - the games\' text, all of it', '',
           'Made by `python -I tools/games_text.py join` from docs/games/<id>.md - edit those files, not this one.', '']
    for i in order(argv):
        text = read(i).rstrip()
        text = re.sub(r'^(#+) ', lambda m: '#' + m.group(1) + ' ', text, flags=re.M)   # one heading level down
        out += ['---', '', '<!-- %s.md -->' % i, text, '']
    with open(os.path.join(DIR, 'ALL.md'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out))
    print('docs/games/ALL.md: %d games' % len(order(argv)))
    return 0


def tocheck(argv):
    out = ['# The games\' text - everything marked "To check"', '',
           'Made by `python -I tools/games_text.py tocheck`. Settle a point in its game\'s file, then run this again.', '']
    n = 0
    for i in order(argv):
        title, _, secs = parts(read(i))
        body = secs.get('To check', '').strip()
        if body and body != 'None.':
            out += ['## %s (%s.md)' % (title, i), body, '']
            n += len(re.findall(r'^- ', body, flags=re.M))
    with open(os.path.join(DIR, 'TO-CHECK.md'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out))
    print('docs/games/TO-CHECK.md: %d points' % n)
    return 0


HIDDEN = ('To check', 'Sources')


def ship(argv):
    if not argv:
        print('usage: games_text.py ship OUT')
        return 2
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    for f in os.listdir(out):   # (a game's text gone from docs/games goes from the folder too)
        if f.endswith('.md') and not os.path.exists(os.path.join(DIR, f)):
            os.remove(os.path.join(out, f))
    for i in ids():
        keep, skip = [], False
        for line in read(i).splitlines():
            if line.startswith('## '):
                skip = line[3:].strip() in HIDDEN
            if not skip:
                keep.append(line)
        while keep and not keep[-1].strip():
            keep.pop()
        with open(os.path.join(out, i + '.md'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(keep) + '\n')
    print('%s: %d games' % (out, len(ids())))
    return 0


if __name__ == '__main__':
    cmd = sys.argv[1] if len(sys.argv) > 1 else 'check'
    sys.exit({'check': check, 'join': join, 'tocheck': tocheck, 'ship': ship}[cmd](sys.argv[2:]))
