"""An update rehearsed before its release goes public: the last public zip unpacked on a spare copy with a player's own files in
it, ITS OWN LAUNCHER updating itself from a pretend GitHub that serves dist's real files. (update_check.py has a stand-in launcher.)

    python -I tools/rehearse_update.py <from, 1.4.0> <to, 1.4.2> collection|museum [--steam] [--gone]
        --steam: started as Steam starts it (1.4.1 undid itself then); then started once more: it must stay there (1.4.3).
        --gone: a file the antivirus took away (grrev's d3d9.dll). Windows come up for some seconds; the copy is deleted after.
"""
import hashlib, os, re, shutil, subprocess, sys, time, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OLD, NEW, E = sys.argv[1:4]
STEAM, GONE = '--steam' in sys.argv, '--gone' in sys.argv
W = os.path.join(ROOT, 'logs', 'rehearse', '-'.join([E] + [a[2:] for a in sys.argv[4:]]))
ns = {}
src = open(os.path.join(ROOT, 'tools', 'update_check.py'), encoding='utf-8').read()
exec('import http.server,os,re,threading\n' + src[src.index('class Server:'):src.index('def put(')], ns)
zn = 'LlamasoftMuseumCollection-' + ('WithMuseum-' if E == 'museum' else '') + '%s.zip'
V = os.path.join(ROOT, 'dist', 'v' + NEW)
files = {n: os.path.join(V, n) for n in os.listdir(V)}
files[zn % NEW] = os.path.join(ROOT, 'dist', zn % NEW)
srv = ns['Server'](files)
bad = 0


def say(ok, what):
    global bad
    bad += not ok
    print('%s %-5s %s' % (os.path.basename(W), 'ok' if ok else 'WRONG', what), flush=True)
def sha(f):
    try: return hashlib.file_digest(open(f, 'rb'), 'sha256').hexdigest()
    except OSError as e: return str(e)
def running():
    q = "Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '%s\\*' } | ForEach-Object { \"$($_.ProcessId)|$($_.CommandLine)\" }" % top
    return [l.split('|', 1) for l in subprocess.run(['powershell', '-NoProfile', '-Command', q], capture_output=True, text=True).stdout.split('\n') if '|' in l]
def close():
    for pid, _ in running(): subprocess.run(['taskkill', '/F', '/PID', pid], capture_output=True)   # (the spare copy's alone)
    time.sleep(1)


shutil.rmtree(W, ignore_errors=True)
zipfile.ZipFile(os.path.join(ROOT, 'dist', zn % OLD)).extractall(W)
top = os.path.join(W, 'LlamasoftMuseumCollection')
mine = {'Collection/userdata/launcher_settings.txt': 'fullscreen = 0\nflash_note_seen = 1\nonline_scores = 0\n',
        'Collection/userdata/marker.txt': 'kept', 'Game Files/Music/Mine/note.txt': 'my own'}
for p, t in mine.items():
    os.makedirs(os.path.dirname(os.path.join(top, p)), exist_ok=True)
    open(os.path.join(top, p), 'w', newline='').write(t)
if GONE: os.remove(os.path.join(top, 'Collection/grrev/d3d9.dll'))
env = {k: v for k, v in os.environ.items() if not k.upper().startswith('STEAM')}
if STEAM: env['SteamGameId'] = '12345678901234567890'
ins, up, log = (os.path.join(top, 'Collection', p) for p in ('installed.tsv', 'update', 'userdata/logs/update.log'))
def version():
    try: return open(ins, encoding='utf-8').read(300).split('\n')[1].split('\t')[1]
    except (OSError, IndexError): return ''
def said():
    try: return open(log, encoding='utf-8').read()
    except OSError: return ''
subprocess.Popen([top + r'\LlamasoftMuseum.exe', '--script=600:update,700:a', '--releases=' + srv.url], cwd=top, env=env)
t = time.time()
while time.time() - t < 90 and not re.search('the old files go|put back|in use|could not', said()): time.sleep(.5)
time.sleep(4)
say('the old files go' in said(), said().strip().split('\n')[-1])
say(version() == NEW, 'installed: %s, %d s, %.1f MB fetched' % (version(), time.time() - t, srv.sent / 1e6))
if STEAM:
    close()
    subprocess.Popen([top + r'\LlamasoftMuseum.exe', '--releases=' + srv.url], cwd=top, env=env)
    time.sleep(6)
    r = running()
    say(len(r) == 1 and '--outside-steam' not in r[0][1], 'the next start from Steam stays there: %s' % [x[1][-60:].strip() for x in r])
close()
rows = [l.split('\t') for l in open(ins, encoding='utf-8').read().split('\n') if l.startswith('file\t')]
wrong = [r[-1] for r in rows if sha(os.path.join(top, r[-1])) != r[2]]
say(not wrong, '%d files checked, wrong: %s' % (len(rows), wrong[:5]))
say(all(open(os.path.join(top, p)).read().startswith(v) for p, v in mine.items()), "the player's own files are kept")
say(not os.path.isdir(up) or not os.listdir(up), 'nothing left in update')
shutil.rmtree(W, ignore_errors=True)
print('%d wrong' % bad)
sys.exit(bad > 0)
