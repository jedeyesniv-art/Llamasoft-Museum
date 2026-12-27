"""The online high scores checked without the web: server/scores (its own tests, then run on this PC by node) and the
launcher's side of it (build\\scores_online_test.exe: src/scores_online.cpp). No windows. Last line: "N wrong".
    python -I tools/scores_online_check.py"""
import os, shutil, socket, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = os.path.join(ROOT, 'server', 'scores')
NODE = shutil.which('node')
wrong = 0


def check(what, ok, more=''):
    global wrong
    wrong += not ok
    print('ok   ' if ok else 'WRONG', what, '' if ok else more, flush=True)


if not NODE:
    print('no node on this PC: not checked\n0 wrong')
    sys.exit(0)
r = subprocess.run([NODE, os.path.join(S, 'test.mjs')], capture_output=True, text=True, timeout=120)
check('the server by itself (test.mjs)', r.returncode == 0, r.stdout[-1500:] + r.stderr[-500:])
r = subprocess.run([sys.executable, '-I', os.path.join(S, 'make_boards.py'), '--check'], capture_output=True, text=True, timeout=60)
check('boards.js is the launcher\'s list', r.returncode == 0, r.stdout + r.stderr[-500:])

with socket.socket() as s:
    s.bind(('127.0.0.1', 0))
    port = s.getsockname()[1]
at = 'http://127.0.0.1:%d' % port
work = tempfile.mkdtemp(prefix='scores_')
server = subprocess.Popen([NODE, os.path.join(S, 'local.mjs'), str(port)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
try:
    server.stdout.readline()   # (it says where it is)

    def run(who, *words, address=at):
        ud = os.path.join(work, who)
        os.makedirs(ud, exist_ok=True)
        r = subprocess.run([os.path.join(ROOT, 'build', 'scores_online_test.exe'), address, ud, *words], capture_output=True, text=True, timeout=60)
        return r.stdout.strip().splitlines()

    G, V, M = 'gridrunner:c64:enhanced', 'gridrunner:vic20:original', '3d_labyrinth:vic20:enhanced:maze 4'
    out = run('ann', f'send:Ann;{G}=2600;{G}=900;{V}=50', 'look:gridrunner')
    check('sent, and seen as yours', out == ['send: sent', f'look here: [{G} 2600 Ann YOU] [{V} 50 Ann YOU]'], out)
    out = run('ann', f'send:Ann;{G}=2600;{V}=50')
    check('the same again: nothing goes', out == ['send: nothing'], out)
    out = run('bo', f'send:Bo B;{G}=7000;{M}=50', f'send:Bo B;{M}=61', f'send:Bo B;{M}=43', 'look:gridrunner,3d_labyrinth')
    check('another player; a time only when it is less', out == ['send: sent', 'send: nothing', 'send: sent',
          f'look here: [{M} 43 Bo B YOU] [{G} 7000 Bo B YOU] [{G} 2600 Ann] [{V} 50 Ann]'], out)
    out = run('ann', 'send:Annie', 'look:gridrunner')
    check('a new name alone', out == ['send: sent', f'look here: [{G} 7000 Bo B] [{G} 2600 Annie YOU] [{V} 50 Annie YOU]'], out)
    key = open(os.path.join(work, 'ann', 'scores_online.txt'), encoding='utf-8').read()
    check('the key kept', 'key\t' in key and 'sent\t' + G + '\t2600' in key, key)
    out = run('cy', f'send:sh1t;{G}=5')
    check('a name refused', out == ['send: name refused'], out)
    out = run('ann', 'forget', 'look:gridrunner')
    check('deleted', out == ['forget: forgotten', f'look here: [{G} 7000 Bo B]'] and not os.path.exists(os.path.join(work, 'ann', 'scores_online.txt')), out)
    with socket.socket() as s:
        s.bind(('127.0.0.1', 0))
        dead = 'http://127.0.0.1:%d' % s.getsockname()[1]
    out = run('di', f'send:Di;{G}=70', 'look:gridrunner', address=dead)
    check('no server: no answer, nothing lost', out == ['send: nothing', 'look no answer:'], out)
    out = run('di', f'send:Di;{G}=70')
    check('and it goes the next time', out == ['send: sent'], out)
    with socket.socket() as s:   # (takes the call and never answers)
        s.bind(('127.0.0.1', 0))
        s.listen(5)
        out = run('ed', f'send:Ed;{G}=70', 'close', address='http://127.0.0.1:%d' % s.getsockname()[1])
    check('a server that hangs does not hold the launcher', out == ['send: nothing', 'closed soon'], out)
finally:
    server.kill()
    server.wait()
    shutil.rmtree(work, ignore_errors=True)
print('%d wrong' % wrong)
sys.exit(bool(wrong))
