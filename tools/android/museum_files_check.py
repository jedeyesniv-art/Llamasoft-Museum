"""The museum's files on Android, fetched (src/android/museum_files.cpp): the zip served from this PC to a phone (adb reverse), badly.

    python -I tools/android/museum_files_check.py <serial> <the zip: tools/museum/phone_files.py> <pictures folder> [app: org.llamasoftmuseum.test]
The app must have the zip's list and none of the files yet. Cases: offline; the line cut again and again; a damaged piece; stopped
by the player; the app killed; all of it there. (Keys: M the museum, Enter A, Escape B.)
"""
import http.server, os, re, subprocess, sys, threading, time

SERIAL, ZIP, OUT = sys.argv[1:4]
APP = sys.argv[4] if len(sys.argv) > 4 else 'org.llamasoftmuseum.test'
ADB = 'C:/Android/sdk/platform-tools/adb.exe'
size = os.path.getsize(ZIP)
os.makedirs(OUT, exist_ok=True)
fault = {'off': True, 'cut': 0, 'damage': 0, 'slow': 0}
sent, asked, wrong = 0, [], 0


class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def do_GET(self):
        global sent
        name = self.path.rsplit('/', 1)[1]
        if fault['off'] or name != os.path.basename(ZIP):
            self.send_response(404 if not fault['off'] else 503); self.send_header('Content-Length', '0'); self.end_headers(); return
        if not self.path.startswith('/real/'):   # (redirected, as GitHub does)
            self.send_response(302); self.send_header('Location', '/real/' + name); self.send_header('Content-Length', '0'); self.end_headers(); return
        a, b = map(int, re.match(r'bytes=(\d+)-(\d+)$', self.headers['Range']).groups())
        asked.append((a, b))
        self.send_response(206); self.send_header('Content-Range', 'bytes %d-%d/%d' % (a, b, size))
        self.send_header('Content-Length', str(b - a + 1)); self.end_headers()
        with open(ZIP, 'rb') as f:
            f.seek(a); at = a
            while at <= b:
                d = bytearray(f.read(min(1 << 18, b + 1 - at)))
                if fault['damage'] and at - a > 4e6: fault['damage'] -= 1; d[len(d) // 2] ^= 0x55
                try: self.wfile.write(d)
                except OSError: return
                at += len(d); sent += len(d)
                if fault['slow']: time.sleep(len(d) / fault['slow'])
                if fault['cut'] and at - a > 20e6: fault['cut'] -= 1; self.close_connection = True; self.connection.close(); return


server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H)
server.handle_error = lambda *a: None
port = server.server_port
threading.Thread(target=server.serve_forever, daemon=True).start()


def adb(*a, out=True):
    r = subprocess.run([ADB, '-s', SERIAL, *a], capture_output=True, timeout=120)
    return r.stdout.decode('utf-8', 'replace') if out else r.stdout
def sh(c): return adb('shell', c)
def shot(n): open(os.path.join(OUT, n + '.png'), 'wb').write(adb('exec-out', 'screencap', '-p', out=False))
def key(k): sh('input keyevent %d' % {'M': 41, 'A': 66, 'B': 111}[k]); time.sleep(1.2)
def log(): return adb('logcat', '-d', '-s', 'SDL/APP:*')
def say(ok, what):
    global wrong
    wrong += not ok; print('ok   ' if ok else 'WRONG', what, flush=True)
def until(f, secs):
    t = time.time()
    while time.time() - t < secs:
        if f(): return True
        time.sleep(0.4)
    return False
def start():
    sh('am force-stop ' + APP); adb('logcat', '-c')
    sh("am start -n %s/org.llamasoftmuseum.SetupActivity --esa args '--releases=http://127.0.0.1:%d/releases'" % (APP, port))
    ok = until(lambda: 'museum files:' in log(), 40); time.sleep(3); return ok


adb('reverse', 'tcp:%d' % port, 'tcp:%d' % port)
try:
    say(start() and 'MB to come' in log(), 'none here: ' + (re.findall(r'museum files: (.*)', log()) or ['?'])[-1])
    key('M'); shot('1_asked')
    key('A'); say(until(lambda: 'the download stopped' in log(), 40), 'offline: it says so'); shot('2_offline')
    fault.update(off=False, cut=3, damage=1)
    key('A'); say(until(lambda: sent > 110e6, 60), 'the line cut 3 times, one piece damaged: it goes on (%d requests)' % len(asked)); shot('3_getting')
    say(fault['cut'] == 0 and fault['damage'] == 0, 'both faults were met')
    fault['slow'] = 30e6
    key('B'); s0 = sent; time.sleep(2); say(sent - s0 < 2e6, 'stopped by the player'); shot('4_stopped')
    key('M'); shot('5_again'); s0 = sent; n0 = len(asked)
    key('A'); say(until(lambda: len(asked) > n0, 30) and asked[n0][0] > 60e6, 'it goes on from %.0f MB' % (asked[n0][0] / 1e6 if len(asked) > n0 else 0))
    until(lambda: sent - s0 > 60e6, 30); sh('am force-stop ' + APP); time.sleep(1); n0 = len(asked)
    say(start(), 'killed half way, started again'); key('M'); shot('6_after_kill')
    fault['slow'] = 0; key('A')
    say(until(lambda: 'files came in' in log(), 200), 'the rest: from %.0f MB' % (asked[n0][0] / 1e6 if len(asked) > n0 else 0)); time.sleep(4); shot('7_ready')
    say(sent < size * 1.25, '%.0f MB sent in all for a zip of %.0f' % (sent / 1e6, size / 1e6))
    start(); say('all here' in log(), 'started again: ' + (re.findall(r'museum files: (.*)', log()) or ['?'])[-1])
    key('M'); say(until(lambda: sh('pidof %s:museum' % APP).strip(), 20), 'the museum starts'); time.sleep(25); shot('8_museum')
    say(bool(sh('pidof %s:museum' % APP).strip()), 'and stays')
finally:
    sh('am force-stop ' + APP); adb('reverse', '--remove', 'tcp:%d' % port)
print('%d wrong' % wrong)
