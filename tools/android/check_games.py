"""Every 8-bit version the launcher offers, started on a phone with a debuggable shell (the emulator: adb root) as the
launcher starts it: does it run, does its picture move, did anything crash? Pictures -> logs/android/games/<version>.png.
usage: check_games.py [version ...]      (about 6 s each, shared out over every emulator running)"""
import io, os, queue, subprocess, sys, threading, time
from PIL import Image, ImageChops

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
ADB = os.environ.get('ADB', r'C:\Android\sdk\platform-tools\adb.exe')
APP = 'org.llamasoftmuseum'
OUT = os.path.join(ROOT, 'logs', 'android', 'games')


class Phone:
    def __init__(self, serial):
        self.serial = serial

    def adb(self, *a):
        return subprocess.run([ADB, '-s', self.serial, *a], capture_output=True, timeout=60).stdout

    def screen(self):
        return Image.open(io.BytesIO(self.adb('exec-out', 'screencap', '-p'))).convert('RGB')


def versions():
    out = os.path.join(ROOT, 'logs', 'android', 'tiles.tsv')
    subprocess.run([os.path.join(ROOT, 'build', 'llamasoft.exe'), '--list-tiles=' + out,
                    '--userdata=' + os.path.join(ROOT, 'logs', 'android', 'ud')], cwd=ROOT, timeout=60)
    rows = [l.rstrip('\n').split('\t') for l in open(out, encoding='utf-8')]
    return [v for r in rows if r[1] == 'versions' for v in r[3].split()]


def check(phone, v):
    adb, screen = phone.adb, phone.screen
    adb('shell', 'am force-stop ' + APP)
    adb('logcat', '-c')
    adb('shell', "am start -n %s/.ProgramActivity --es program retro8 --esa args '--game=%s,--from-launcher'" % (APP, v))
    time.sleep(3.5)
    first = screen()
    adb('shell', 'input tap 2210 905')   # (the touch pad's A)
    time.sleep(1)
    last = screen()
    last.resize((1200, 540)).save(os.path.join(OUT, v + '.png'))
    said = adb('logcat', '-d', '-s', 'SDL/APP').decode('utf-8', 'replace')
    crash = adb('logcat', '-d', '-b', 'crash').decode('utf-8', 'replace')
    alive = (APP + ':program').encode() in adb('shell', 'ps -A')
    middle = last.crop((500, 100, 1900, 1000))
    note = ['CRASHED' if APP in crash else '' if alive else 'NOT RUNNING',
            'BLACK' if max(m for _, m in middle.getextrema()) < 24 else '',
            'no crt' if 'crt shader ready' not in said else '',
            'still' if not ImageChops.difference(first, last).crop((500, 100, 1900, 1000)).getbbox() else '']
    return ' '.join(n for n in note if n)


def main():
    os.makedirs(OUT, exist_ok=True)
    names = queue.Queue()
    for v in sys.argv[1:] or versions():
        names.put(v)
    total, bad = names.qsize(), []
    serials = [l.split()[0] for l in subprocess.run([ADB, 'devices'], capture_output=True, text=True).stdout.splitlines()
               if l.endswith('\tdevice') and l.startswith('emulator')]

    def work(phone):
        phone.adb('root')
        time.sleep(2)
        while True:
            try:
                v = names.get_nowait()
            except queue.Empty:
                break
            note = check(phone, v)
            if any(w in note for w in ('CRASHED', 'NOT', 'BLACK')):
                bad.append(v)
            print('%-28s %s' % (v, note or 'ok'), flush=True)
        phone.adb('shell', 'am force-stop ' + APP)

    threads = [threading.Thread(target=work, args=(Phone(s),)) for s in serials]
    [t.start() for t in threads]
    [t.join() for t in threads]
    print('%d versions on %d phones, %d failed %s' % (total, len(serials), len(bad), ' '.join(bad)))
    return bool(bad) or not serials or not names.empty()


if __name__ == '__main__':
    sys.exit(main())
