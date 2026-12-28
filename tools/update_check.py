"""The updater's test (src/update; tests/update_test.cpp plays the launcher): made-up releases, a pretend GitHub on this
PC (redirects, pieces of files, and its faults) and what is on the disk afterwards.

    python -I tools/update_check.py [work folder]      prints a line a case, "N wrong" last
"""
import hashlib, http.server, os, random, re, shutil, subprocess, sys, threading, time, zipfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
WORK = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'logs', 'update_check'))
EXE = os.path.join(ROOT, 'build', 'update_test.exe')
EDITION = 'museum'


class Server:
    """<url>/latest/download/x and <url>/download/<tag>/x, each redirected to where the file really is, as GitHub does."""
    def __init__(self, files, cut=0, cuts=0, damage=None, ranges=True):
        s = self
        s.sent, s.cuts, s.asked = 0, cuts, []

        class H(http.server.BaseHTTPRequestHandler):
            protocol_version = 'HTTP/1.1'
            def log_message(self, *a): pass
            def do_GET(self):
                name = self.path.rsplit('/', 1)[1]
                if not self.path.startswith('/real/'):
                    if name not in files: self.send_response(404); self.send_header('Content-Length', '0'); self.end_headers(); return
                    self.send_response(302); self.send_header('Location', '/real/x/' + name); self.send_header('Content-Length', '0')
                    self.end_headers(); return
                path, r = files[name], self.headers.get('Range')
                size = os.path.getsize(path)
                a, b = 0, size - 1
                if r and ranges:
                    a, b = map(int, re.match(r'bytes=(\d+)-(\d+)$', r).groups())
                    s.asked.append((a, b))
                    self.send_response(206); self.send_header('Content-Range', 'bytes %d-%d/%d' % (a, b, size))
                else: self.send_response(200)
                self.send_header('Content-Length', str(b - a + 1)); self.end_headers()
                with open(path, 'rb') as f:
                    f.seek(a); data = bytearray(f.read(b - a + 1))
                if name.endswith('.zip'):
                    s.sent += len(data)
                    if damage is not None and a <= damage <= b: data[damage - a] ^= 0x55
                    if cut and s.cuts > 0 and len(data) > cut:
                        s.cuts -= 1
                        try: self.wfile.write(data[:cut]); self.wfile.flush()
                        except OSError: pass
                        self.close_connection = True; self.connection.close(); return
                try: self.wfile.write(data)
                except OSError: pass
        s.h = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H)
        s.h.handle_error = lambda *a: None
        s.url = 'http://127.0.0.1:%d/releases' % s.h.server_port
        threading.Thread(target=s.h.serve_forever, daemon=True).start()


def put(top, path, data):
    p = os.path.join(top, path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, 'wb') as f: f.write(data)


def noise(seed, n): return random.Random(seed).randbytes(n)


def release(top, version, behaviour='good'):
    """A made-up release: a few files the same in both, some changed, one gone, one new, an empty one."""
    exe = open(EXE, 'rb').read() + ('version ' + version).encode()   # (the launcher itself changes too)
    v2 = version != '1.0.0'
    put(top, 'LlamasoftMuseum.exe', exe)
    put(top, 'README.txt', b'read me ' + version.encode())
    put(top, 'Game Files/README.txt', b'put them here')
    put(top, 'Collection/behaviour.txt', behaviour.encode() + b'\n')
    put(top, 'Collection/museum/big.dds', noise(1, 3_000_000))
    put(top, 'Collection/museum/changes.dds', noise(2 + v2, 900_000) + b'\0' * 500_000)
    put(top, 'Collection/museum/other.dds', noise(5, 700_000))
    put(top, 'Collection/library/C64/Hellgate (1984).prg', noise(7 + v2, 5000))
    put(top, 'Collection/art/\u00e9.png', noise(9 + v2, 3000))
    if v2:
        put(top, 'Collection/new/deep/one.txt', b'new ' * 5000)
        put(top, 'Collection/new/empty.txt', b'')
        put(top, 'Collection/library/yours.prg', b'the release has it now')
    else:
        put(top, 'Collection/gone.dll', noise(11, 4000))
        put(top, 'Collection/gone_but_edited.txt', b'as it came')


def tool(*a): subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'tools', 'release_manifest.py'), *a], check=True, stdout=subprocess.DEVNULL)


def publish(where, version, behaviour='good'):
    top = os.path.join(where, 'LlamasoftMuseumCollection')
    release(top, version, behaviour)
    tool('installed', top, version, EDITION)
    z = os.path.join(where, 'museum-%s.zip' % version)
    with zipfile.ZipFile(z, 'w', zipfile.ZIP_DEFLATED) as f:
        f.write(top, 'LlamasoftMuseumCollection/')
        for d, _, fs in sorted(os.walk(top)):
            for n in sorted(fs):
                p = os.path.join(d, n)
                f.write(p, os.path.relpath(p, where).replace('\\', '/'), zipfile.ZIP_STORED if n == 'other.dds' else None)
    tool('zip', z, os.path.join(where, 'out'))
    files = {os.path.basename(z): z}
    for n in os.listdir(os.path.join(where, 'out')): files[n] = os.path.join(where, 'out', n)
    return top, files, z


def tree(top, saves=True):
    out = {}
    for d, _, fs in os.walk(top):
        for n in fs:
            p = os.path.join(d, n); r = os.path.relpath(p, top).replace('\\', '/')
            if r.startswith('Collection/update/') or r.endswith(('ran.txt', 'update.log')): continue
            out[r] = hashlib.sha256(open(p, 'rb').read()).hexdigest()
    return out


bad = 0
def main():
    shutil.rmtree(WORK, ignore_errors=True)
    with ThreadPoolExecutor(3) as ex:
        old, good, crash = ex.map(lambda a: publish(*a), [(WORK + '/r1', '1.0.0'), (WORK + '/r2', '1.0.1'), (WORK + '/r3', '1.0.1', 'crash')])

    def play(name):   # an installed 1.0.0 that has been played
        top = os.path.join(WORK, 'play', name)
        shutil.copytree(old[0], top)
        put(top, 'Collection/userdata/save.txt', b'my scores')
        put(top, 'Collection/tempest/userdata/t2k.eeprom', b'more scores')
        put(top, 'Game Files/mine.prg', b'my own file')
        put(top, 'Collection/library/yours.prg', b'something of my own')
        put(top, 'Collection/gone_but_edited.txt', b'changed by the player')
        put(top, 'notes of mine.txt', b'mine')
        return top, tree(top)

    def run(top, *a, t=60):
        r = subprocess.run([os.path.join(top, 'LlamasoftMuseum.exe'), *a], capture_output=True, text=True, timeout=t)
        return r.returncode, r.stdout, r.stderr

    def settled(top):   # the last launcher gone, its old files with it
        end = time.time() + 15
        up = os.path.join(top, 'Collection', 'update')
        while time.time() < end and os.path.isdir(up) and any(n[0] == 'o' or n == 'journal.tsv' for n in os.listdir(up)): time.sleep(0.2)
        time.sleep(0.3)

    want = tree(good[0])
    def is_new(top, before):
        now, w = tree(top), dict(want)
        for r in ('Collection/userdata/save.txt', 'Collection/tempest/userdata/t2k.eeprom', 'Game Files/mine.prg', 'notes of mine.txt',
                  'Collection/gone_but_edited.txt'): w[r] = before[r]
        w['Collection/library/yours.prg.yours'] = before['Collection/library/yours.prg']
        w['Collection/installed.tsv'] = hashlib.sha256(open(good[1]['files-museum-1.0.1.tsv'], 'rb').read()).hexdigest()
        return [r for r in sorted(set(now) | set(w)) if now.get(r) != w.get(r)]
    def same(top, before):
        now = tree(top)
        return [r for r in sorted(set(now) | set(before)) if now.get(r) != before.get(r)]
    def ran(top): return open(top + '/Collection/userdata/ran.txt').read().split('\n')[:-1]
    def left(top):
        up = top + '/Collection/update'
        return os.listdir(up) if os.path.isdir(up) else []

    def updated(name, srv, *a):
        top, before = play(name)
        code, out, err = run(top, '--get=' + srv.url, *a)
        settled(top)
        return top, before, code, out + err, [('exit %d: %s' % (code, out + err))] * (code != 0) + is_new(top, before) + \
            ['ran: %s' % ran(top)] * (ran(top) != ['1.0.0', '1.0.1']) + ['left: %s' % left(top)] * bool(left(top))

    def normal():
        s = Server(good[1])
        wrong = updated('normal', s)[4]
        full = os.path.getsize(good[2])
        if s.sent > full * 0.45: wrong.append('sent %d of %d' % (s.sent, full))
        return wrong, 'sent %.1f of %.1f MB in %d pieces' % (s.sent / 1e6, full / 1e6, len(s.asked))
    def cuts():
        s = Server(good[1], cut=120_000, cuts=3)
        return updated('cuts', s)[4] + ['no cut made'] * (s.cuts != 0), 'the line cut 3 times'
    def stopped():
        s = Server(good[1])
        t, b, c, out, wrong = updated('stopped', s, '--stop-at=1')
        return wrong + ['never stopped'] * ('stopped at' not in out), 'stopped, then gone on'
    def back(name, code_want, *a, srv, after=None, why=''):
        top, before = play(name)
        code, out, err = run(top, '--get=' + srv.url, *a)
        wrong = ['exit %d: %s' % (code, out + err)] * (code != code_want) + same(top, before)
        return wrong, (re.findall(r'(?:failed|not installed): (.*)', out) or [''])[0]
    def damaged():
        at = next(int(l.split('\t')[3]) for l in open(good[1]['files-museum-1.0.1.tsv'], encoding='utf-8') if l.rstrip().endswith('changes.dds'))
        return back('damaged', 20, srv=Server(good[1], damage=at + 5000))
    def whole(): return back('whole', 20, srv=Server(good[1], ranges=False))
    def offline():
        top, before = play('offline')
        code, out, _ = run(top, '--get=http://127.0.0.1:9/releases')
        return ['exit %d %s' % (code, out)] * (code != 13) + same(top, before), 'silent'
    def newest():
        s = Server(old[1])
        return back('newest', 12, srv=s)
    def later():   # a release of a kind this updater does not know
        p = WORK + '/later.tsv'
        open(p, 'w', newline='\n').write(open(good[1]['latest-museum.tsv']).read().replace('latest\t1', 'latest\t2'))
        return back('later', 15, srv=Server({**good[1], 'latest-museum.tsv': p}))
    def tampered():   # the list not the one the newest version names
        p = WORK + '/tampered.tsv'
        open(p, 'w', encoding='utf-8', newline='\n').write(open(good[1]['files-museum-1.0.1.tsv'], encoding='utf-8').read().replace('README.txt', 'READYOU.txt'))
        return back('tampered', 13, srv=Server({**good[1], 'files-museum-1.0.1.tsv': p}))
    def in_use():   # another program has a file open
        import ctypes
        top, before = play('in_use')
        k = ctypes.windll.kernel32
        k.CreateFileW.restype = ctypes.c_void_p
        h = k.CreateFileW(top + '/Collection/museum/changes.dds', 0x80000000, 1, None, 3, 0, None)
        code, out, err = run(top, '--get=' + Server(good[1]).url)
        k.CloseHandle(ctypes.c_void_p(h))
        return ['exit %d: %s' % (code, out)] * (code != 21) + same(top, before), out.strip().split('\n')[-1]
    def renamed():   # a Windows (or Wine) that lets a running program be renamed but not replaced (GitHub #2)
        t, b, c, out, wrong = updated('renamed', Server(good[1]), '--no-replace')
        return wrong + ['not the second way'] * ('renamed out of the way' not in out), 'the running launcher steps aside'
    def tried():     # ... after a try with 1.1.2's updater: the launcher's second name still there
        top, before = play('tried')
        up = top + '/Collection/update'
        os.makedirs(up)
        os.link(top + '/LlamasoftMuseum.exe', up + '/o' + hashlib.sha256(b'LlamasoftMuseum.exe').hexdigest()[:24])
        code, out, err = run(top, '--get=' + Server(good[1]).url, '--no-replace')
        settled(top)
        return ['exit %d: %s' % (code, out + err)] * (code != 0) + is_new(top, before) + ['left: %s' % left(top)] * bool(left(top)), 'the name left by a failed try'
    def renamed_crash():
        top, before = play('renamed_crash')
        code, out, err = run(top, '--get=' + Server(crash[1]).url, '--no-replace')
        settled(top); time.sleep(1.5)
        return same(top, before) + ['ran: %s' % ran(top)] * (ran(top) != ['1.0.0', '1.0.0 undone']), 'back to 1.0.0 the same way'
    def crashes():   # the new version does not come up: the old launcher puts itself back
        top, before = play('crashes')
        code, out, err = run(top, '--get=' + Server(crash[1]).url)
        settled(top); time.sleep(1.5)
        return same(top, before) + ['ran: %s' % ran(top)] * (ran(top) != ['1.0.0', '1.0.0 undone']), 'back to 1.0.0, and it says so'
    def power(n):    # the power goes after n renames; then the launcher (whichever is there) is started again
        top, before = play('power%02d' % n)
        code, out, err = run(top, '--get=' + Server(good[1]).url, '--die=%d' % n)
        if code != 77: return (None, '') if code == 0 else (['exit %d %s' % (code, out)], '')
        if not os.path.exists(top + '/LlamasoftMuseum.exe'): return ['no launcher left'], ''
        run(top); settled(top); time.sleep(1.2)
        a, b = same(top, before), is_new(top, before)
        return ([] if not a or not b else ['neither the old nor the new: %s / %s' % (a[:3], b[:3])]), 'new' if not b else 'old'
    def power_and_crash():   # the power goes with everything in place, and the new version never comes up
        top, before = play('power_crash')
        n = moves + 2   # (this release's behaviour.txt changes too: a link and a move more)
        code, _, _ = run(top, '--get=' + Server(crash[1]).url, '--die=%d' % n)
        c1 = run(top)[0]
        run(top); settled(top); time.sleep(1.2)
        return ['exits %d %d' % (code, c1)] * ((code, c1) != (77, 3)) + same(top, before), 'the second start puts 1.0.0 back'

    def say(name, r):
        global bad
        wrong, note = r
        bad += bool(wrong)
        print('%-5s %-18s %s' % ('WRONG' if wrong else 'ok', name, '; '.join(map(str, wrong[:4])) if wrong else note), flush=True)

    with ThreadPoolExecutor(6) as ex:
        jobs = [(f.__name__, ex.submit(f)) for f in (normal, cuts, stopped, damaged, whole, offline, newest, later, tampered, in_use, renamed, tried, renamed_crash, crashes)]
        cut = [ex.submit(power, n) for n in range(0, 40)]
        for name, j in jobs: say(name, j.result())
        rs = [c.result() for c in cut]
    done = [r for r in rs if r[0] is not None]
    moves = len(done) - 1
    wrong = ['after %d: %s' % (i, r[0]) for i, r in enumerate(done) if r[0]]
    gap = [i for i, r in enumerate(rs) if r[0] and r[0] == ['no launcher left']]
    say('power cuts', ([w for i, w in enumerate(wrong)], 'at each of %d steps: %s' % (len(done), ' '.join(r[1] for r in done))))
    say('power and crash', power_and_crash())
    print('%d wrong' % bad)
    return bad


if __name__ == '__main__': sys.exit(1 if main() else 0)
