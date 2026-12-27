"""The Android updater's test (src/android/update_android.cpp): a pretend newer release served from this PC to an emulator
or a phone (adb reverse), the app driven through it, Android's own questions answered.

    python -I tools/android/update_check.py <serial> <base.apk> <newer.apk> <pictures folder> [--damage]
        newer.apk: gradlew ... -PtestVersion=9.9.9 assembleRelease, after build_apk.sh. IT INSTALLS OVER THE APP THERE.
Cases: not allowed to install yet; a download cut short, going on where it stopped; no said to Android; yes. --damage: a file that comes damaged, alone.
(The base over a newer one: uninstall first - ITS SAVES GO.)
"""
import hashlib, http.server, os, re, subprocess, sys, threading, time

SERIAL, BASE, NEWER, OUT = sys.argv[1:5]
DAMAGE = '--damage' in sys.argv
APP = 'org.llamasoftmuseum'
ADB = 'C:/Android/sdk/platform-tools/adb.exe'
size = os.path.getsize(NEWER)
sha = hashlib.file_digest(open(NEWER, 'rb'), 'sha256').hexdigest()
listing = '\n'.join(['llamasoft-museum-latest\t1', 'version\t9.9.9', 'tag\tv9.9.9', 'apk\tLlamasoftMuseum-9.9.9.apk\t%d\t%s' % (size, sha),
                     'new\tA pretend version, for the test', 'new\tNothing in it is new']).encode() + b'\n'
fault = {'cut': 0, 'damage': False, 'asked': []}
wrong = 0


class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def do_GET(self):
        name = self.path.rsplit('/', 1)[1]
        if not self.path.startswith('/real/'):   # (redirected, as GitHub does)
            self.send_response(302); self.send_header('Location', '/real/' + name); self.send_header('Content-Length', '0'); self.end_headers(); return
        if name == 'latest-android.tsv':
            self.send_response(200); self.send_header('Content-Length', str(len(listing))); self.end_headers(); self.wfile.write(listing); return
        a, b = map(int, re.match(r'bytes=(\d+)-(\d+)$', self.headers['Range']).groups())
        fault['asked'].append(a)
        self.send_response(206); self.send_header('Content-Range', 'bytes %d-%d/%d' % (a, b, size))
        self.send_header('Content-Length', str(b - a + 1)); self.end_headers()
        stop, fault['cut'] = fault['cut'], 0
        with open(NEWER, 'rb') as f:
            f.seek(a); at = a
            while at <= b:
                d = bytearray(f.read(min(1 << 20, b + 1 - at)))
                if fault['damage'] and at == a: d[0] ^= 0x55
                try: self.wfile.write(d)
                except OSError: return
                at += len(d)
                if stop and at - a >= stop: self.close_connection = True; self.connection.close(); return


server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H)
server.handle_error = lambda *a: None
port = server.server_port
threading.Thread(target=server.serve_forever, daemon=True).start()


def adb(*a, out=True):
    r = subprocess.run([ADB, '-s', SERIAL, *a], capture_output=True, timeout=120)
    return r.stdout.decode('utf-8', 'replace') if out else r.stdout
def sh(c): return adb('shell', c)
def shot(name): open(os.path.join(OUT, name + '.png'), 'wb').write(adb('exec-out', 'screencap', '-p', out=False))
def say(ok, what):
    global wrong
    wrong += not ok
    print('ok   ' if ok else 'WRONG', what, flush=True)
def until(what, secs):
    t = time.time()
    while time.time() - t < secs:
        if v := what(): return v
        time.sleep(0.5)
    return None
def version(): return (re.search(r'versionName=(\S+)', sh('dumpsys package ' + APP)) or [0, ''])[1]
def button(*words):
    """Android's own button, by its words: pressed, or None."""
    sh('uiautomator dump /sdcard/u.xml')
    x = sh('cat /sdcard/u.xml')
    for w in words:
        if m := re.search(r'text="%s"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"' % w, x, re.I):
            a = list(map(int, m.groups())); sh('input tap %d %d' % ((a[0] + a[2]) // 2, (a[1] + a[3]) // 2)); return w
    return None
def start(ask=True):
    """The launcher started; its menu, "Update to version 9.9.9", the question open. (Taps for a 2400 x 1080 picture.)"""
    sh('am force-stop ' + APP)
    sh('logcat -c')
    sh("am start -f 0x10008000 -n %s/.SetupActivity --esa args '--releases=http://127.0.0.1:%d/releases'" % (APP, port))
    if ask and until(lambda: said('9.9.9 is out'), 25):
        time.sleep(4)
        tap(925, 1020); time.sleep(1.2); tap(300, 322); time.sleep(1.2)
def tap(x, y): sh('input tap %d %d' % (x, y))
def yes(): tap(1110, 711)   # "Update now" / "Try again"
def must(ok, what):
    say(ok, what)
    if not ok: shot('failed'); print(sh('logcat -d -s SDL/APP llamasoft AndroidRuntime | tail -15')); sys.exit(1)
def said(words): return words in sh('logcat -d')
def top(): return sh('dumpsys activity activities | grep -m1 -i resumed')


os.makedirs(OUT, exist_ok=True)
for f in os.listdir(OUT): f.endswith('.png') and os.remove(os.path.join(OUT, f))
sh('settings put secure immersive_mode_confirmations confirmed')
print(adb('install', '-r', '-d', BASE).strip().splitlines()[-1], version())
adb('reverse', 'tcp:%d' % port, 'tcp:%d' % port)
sh('am start -f 0x10008000 -n %s/.SetupActivity' % APP)   # (the first start unpacks)
UD = '/storage/emulated/0/Android/data/%s/files/userdata' % APP
until(lambda: 'launcher_settings' in sh('ls ' + UD), 40)
time.sleep(3)
sh('am force-stop ' + APP); sh('echo kept > %s/marker.txt' % UD)

if DAMAGE:
    sh('appops set %s REQUEST_INSTALL_PACKAGES allow' % APP)
    fault['damage'] = True
    start(); yes()
    must(until(lambda: said('it came damaged'), 90), 'a damaged file is refused'); time.sleep(1); shot('8-damaged')
    say(fault['asked'] == [0, 0], 'tried twice, no more (%s)' % fault['asked'])
    say(version() != '9.9.9' and 'packageinstaller' not in top().lower(), 'Android was not asked')
    print('%d wrong' % wrong); sys.exit(wrong > 0)

sh('appops set %s REQUEST_INSTALL_PACKAGES deny' % APP)
start()
must(said('9.9.9 is out'), 'the newer version is found')
shot('1-ask-not-allowed'); yes()
must(until(lambda: 'settings' in top().lower(), 25), 'not allowed yet: the settings page opens'); time.sleep(1); shot('2-settings')
say(not fault['asked'], 'nothing downloaded before that')

must(button('Allow from this source'), 'turned on there'); time.sleep(1.5)
sh('input keyevent 4'); time.sleep(3)
back = 'LauncherActivity' in top()
print('     (%s)' % ('back in the launcher, its question still open' if back else 'Android ended the app: started again'))
fault['cut'] = size // 2
if not back: start()
shot('1b-ask'); yes()
until(lambda: fault['asked'], 25); time.sleep(0.7); shot('3-getting')
must(until(lambda: 'packageinstaller' in top().lower(), 90), 'Android asks')
say(len(fault['asked']) == 2 and fault['asked'][1] >= size // 3, 'cut short: went on where it stopped (%s)' % fault['asked'])
shot('4-android-asks')
say(until(lambda: button('Cancel'), 20), 'no said to Android')
say(until(lambda: said('it was not installed'), 15), 'the app says so'); time.sleep(1); shot('5-not-installed')
say(version() != '9.9.9', 'still the old version')
n = len(fault['asked'])
yes()
say(until(lambda: 'packageinstaller' in top().lower(), 60), 'asked again'); say(len(fault['asked']) == n, 'nothing downloaded twice')
say(until(lambda: button('Update', 'Install'), 20), 'yes said to Android')
say(until(lambda: version() == '9.9.9', 60), 'the new version is installed')
say('kept' in sh('cat %s/marker.txt' % UD), 'the saves are kept')
sh('am force-stop ' + APP); start(False)
time.sleep(1.5); shot('6-first-start')
time.sleep(18); shot('7-new-version')
say(said('9.9.9 is out') is False, 'it is not offered to itself')
if sh('id').find('root') >= 0: say('9.9.9' not in sh('ls /data/data/%s/files/update' % APP), 'the download is gone')

print('%d wrong' % wrong)
sys.exit(wrong > 0)
