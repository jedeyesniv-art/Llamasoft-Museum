r"""Bring a folded-in collection's fixes over from its original repo (owner 2026-12-14: bug reports are fixed in the
original collections, then this collection is updated from there).

    python -I tools/sync_from.py                 every collection: how many commits the original is ahead
    python -I tools/sync_from.py <name>          bring <name>'s new commits over (tempest, lightsynth, gridrunner, atari)
    python -I tools/sync_from.py <name> --check  only say what would happen (nothing written)
    python -I tools/sync_from.py <name> --mark   after resolving by hand: record the original's HEAD as synced
    python -I tools/sync_from.py <name> --coverage   where each of the original's files lives here (checks the map)

tools/sync/collections.json says, per collection, the original repo, the commit we have caught up to ('synced') and
where its folders live here. A sync takes the original's committed changes since 'synced' (uncommitted work there is
ignored), moves their paths, and applies them with git's three-way merge (so our own edits to the same files merge,
or show as conflicts). Files whose code went into this repo's shared files ('by_hand': the Gridrunner 8-bit games,
build files) are written to logs\sync\<name>-<commit>-by-hand.patch to port by hand. Dropped parts are skipped.
When everything applied, 'synced' moves to the original's HEAD; otherwise resolve, then --mark. Nothing is committed:
look over `git diff`, build, test, commit.
"""
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG = os.path.join(ROOT, 'tools', 'sync', 'collections.json')


def git(repo, *args, binary=False, check=True):
    r = subprocess.run(['git', '-C', repo, '-c', 'core.quotepath=false'] + list(args), capture_output=True,
                       check=False)
    if check and r.returncode:
        sys.exit('git %s failed in %s:\n%s' % (' '.join(args), repo, r.stderr.decode(errors='replace')))
    return r.stdout if binary else r.stdout.decode('utf-8', errors='replace')


def load():
    with open(CONFIG, encoding='utf-8') as f:
        return json.load(f)


def save(cfg):
    with open(CONFIG, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(cfg, f, indent=2)
        f.write('\n')


def classify(c, path):
    """('map', ours) / ('by_hand', hint) / ('dropped', None) / ('unmapped', None): the longest rule wins."""
    rules = [('map', m) for m in c['map']] + [('by_hand', m) for m in c.get('by_hand', [])] + \
            [('dropped', [d, None]) for d in c.get('dropped', [])]
    best = None
    for kind, (pre, target) in rules:
        hit = path == pre or (pre.endswith(('/', '_')) and path.startswith(pre))
        if hit and (best is None or len(pre) > len(best[1])):
            best = (kind, pre, target)
    if best is None:
        return 'unmapped', None
    kind, pre, target = best
    if kind == 'map':
        return 'map', target + path[len(pre):] if pre.endswith('/') else target
    return kind, target


def status(cfg):
    for name, c in cfg.items():
        if name.startswith('_'):
            continue
        if not os.path.isdir(c['repo']):
            print('%-11s %s: not found here' % (name, c['repo']))
            continue
        head = git(c['repo'], 'rev-parse', '--short', 'HEAD').strip()
        n = git(c['repo'], 'rev-list', '--count', c['synced'] + '..HEAD').strip()
        dirty = git(c['repo'], 'status', '--porcelain', '--untracked-files=no').strip()
        print('%-11s synced %s, original at %s: %s new commit(s)%s' % (
            name, c['synced'], head, n, ' (it has uncommitted changes, not taken)' if dirty else ''))
        if c.get('note'):
            print('            ' + c['note'])


def coverage(c):
    files = git(c['repo'], 'ls-tree', '-r', '--name-only', c['synced']).splitlines()
    counts, missing, unmapped = {}, [], []
    for f in files:
        kind, target = classify(c, f)
        counts[kind] = counts.get(kind, 0) + 1
        if kind == 'map' and not os.path.exists(os.path.join(ROOT, target)):
            missing.append((f, target))
        if kind == 'unmapped':
            unmapped.append(f)
    print('%d files at %s: %s' % (len(files), c['synced'], counts))
    if missing:
        print('mapped but not here (%d):' % len(missing))
        for f, t in missing[:40]:
            print('   %s -> %s' % (f, t))
    if unmapped:
        print('not mapped (%d):' % len(unmapped))
        for f in unmapped[:40]:
            print('   ' + f)


def file_patch(c, old, new, path, target):
    """The original's change to one file, its paths moved to ours."""
    p = git(c['repo'], 'diff', '--binary', '--no-renames', '--full-index', old, new, '--', path, binary=True)
    a, b = ('a/' + path).encode(), ('b/' + path).encode()
    ta, tb = ('a/' + target).encode(), ('b/' + target).encode()
    out = []
    for line in p.split(b'\n'):
        if line.startswith(b'diff --git '):
            line = b'diff --git ' + ta + b' ' + tb
        elif line.startswith(b'--- ') and line[4:] == a:
            line = b'--- ' + ta
        elif line.startswith(b'+++ ') and line[4:] == b:
            line = b'+++ ' + tb
        out.append(line)
    return b'\n'.join(out)


def sync(cfg, name, check_only):
    c = cfg[name]
    head = git(c['repo'], 'rev-parse', 'HEAD').strip()
    log = git(c['repo'], 'log', '--oneline', '--no-decorate', c['synced'] + '..HEAD').strip()
    if not log:
        print('%s: up to date (%s)' % (name, c['synced']))
        return
    print('%s: the original\'s new commits since %s:\n%s\n' % (name, c['synced'], log))
    changed = git(c['repo'], 'diff', '--name-only', '--no-renames', c['synced'], head).splitlines()
    mapped, by_hand, dropped, unmapped = [], [], [], []
    for f in changed:
        kind, target = classify(c, f)
        {'map': mapped, 'by_hand': by_hand, 'dropped': dropped, 'unmapped': unmapped}[kind].append((f, target))
    os.makedirs(os.path.join(ROOT, 'logs', 'sync'), exist_ok=True)
    short = head[:7]
    patch = b'\n'.join(file_patch(c, c['synced'], head, f, t) for f, t in mapped)
    clean = True
    if mapped:
        pfile = os.path.join(ROOT, 'logs', 'sync', '%s-%s.patch' % (name, short))
        with open(pfile, 'wb') as f:
            f.write(patch if patch.endswith(b'\n') else patch + b'\n')
        print('%d file(s) to bring over (the patch: %s):' % (len(mapped), pfile))
        for f, t in mapped:
            print('   %s -> %s' % (f, t))
        touched = [t for _, t in mapped]
        dirty = git(ROOT, 'status', '--porcelain', '--', *touched).strip()
        if dirty and not check_only:
            sys.exit('\nThese have uncommitted changes here - commit or stash them first:\n' + dirty)
        # git's three-way merge needs the original's version of each file (the patch's preimage); ours may have
        # been edited here, so put the original's copy into our object store (a loose object: nothing committed)
        for f, _ in mapped:
            data = git(c['repo'], 'show', '%s:%s' % (c['synced'], f), binary=True, check=False)
            if data:
                subprocess.run(['git', '-C', ROOT, 'hash-object', '-w', '--no-filters', '--stdin'], input=data,
                               capture_output=True)
        args = ['apply', '--3way', '--whitespace=nowarn']
        r = subprocess.run(['git', '-C', ROOT] + args + (['--check'] if check_only else []) + [pfile],
                           capture_output=True, text=True)
        msg = (r.stdout + r.stderr).strip()
        if r.returncode:
            clean = False
            print('\nNOT everything applied cleanly:\n' + msg)
        else:
            print('\n' + ('would apply cleanly' if check_only else 'applied') + (':\n' + msg if msg else ''))
        conflicts = git(ROOT, 'diff', '--name-only', '--diff-filter=U').strip()
        if conflicts and not check_only:
            clean = False
            print('\nconflicts to resolve (<<<<<<< markers):\n' + conflicts)
    if by_hand:
        clean = False
        hfile = os.path.join(ROOT, 'logs', 'sync', '%s-%s-by-hand.patch' % (name, short))
        with open(hfile, 'wb') as f:
            for p, hint in by_hand:
                f.write(('# PORT BY HAND -> %s\n' % hint).encode())
                f.write(git(c['repo'], 'diff', '--binary', c['synced'], head, '--', p, binary=True))
        print('\n%d file(s) merged into shared code here - port by hand (%s):' % (len(by_hand), hfile))
        for f, hint in by_hand:
            print('   %s -> %s' % (f, hint))
    if dropped:
        print('\nskipped (not brought over): ' + ', '.join(f for f, _ in dropped))
    if unmapped:
        clean = False
        print('\nNOT MAPPED (new places? add them to tools/sync/collections.json):')
        for f, _ in unmapped:
            print('   ' + f)
    if check_only:
        return
    if clean:
        c['synced'] = short
        save(cfg)
        print('\n%s synced to %s. Look over git diff, build, test, then commit.' % (name, short))
    else:
        print('\nWhen the rest is done: python -I tools/sync_from.py %s --mark   (records %s as synced)' % (name, short))


def main():
    cfg = load()
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    flags = [a for a in sys.argv[1:] if a.startswith('--')]
    if not args:
        status(cfg)
        return
    name = args[0]
    if name not in cfg or name.startswith('_'):
        sys.exit('unknown collection %s (%s)' % (name, ', '.join(k for k in cfg if not k.startswith('_'))))
    if '--coverage' in flags:
        coverage(cfg[name])
    elif '--mark' in flags:
        cfg[name]['synced'] = git(cfg[name]['repo'], 'rev-parse', '--short', 'HEAD').strip()
        save(cfg)
        print('%s: synced recorded as %s' % (name, cfg[name]['synced']))
    else:
        sync(cfg, name, '--check' in flags)


if __name__ == '__main__':
    main()
