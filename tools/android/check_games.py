"""Every version of every game the launcher offers, started on a phone with a debuggable shell (the emulator: adb root) as the
launcher starts it: does it run, does its picture move, did anything crash? Pictures -> logs/android/games/<version>.png.
usage: check_games.py [version ... | others]      (about 6 s each, shared out over every emulator running)"""
import io, os, queue, subprocess, sys, threading, time
from PIL import Image, ImageChops

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
ADB = os.environ.get('ADB', r'C:\Android\sdk\platform-tools\adb.exe')
APP = 'org.llamasoftmuseum'
OUT = os.path.join(ROOT, 'logs', 'android', 'games')


APPDIR = '/data/user/0/org.llamasoftmuseum/files/app/'
ATARI = ' --from-launcher --userdata=%suserdata/atari' % APPDIR
# the other programs' games: name -> (program, its arguments - as src/launcher.cpp's start_program)
OTHERS = {
    **{k: ('llamatron', '--program=%s%s' % (v, ATARI)) for k, v in {
        'andes_attack_st': 'ANDES.BOY', 'defender_2': 'DEFENDR2.PRG', 'photon_storm': 'PHOTON.YAK', 'llamatron': 'TRON1MEG.PRG',
        'rmc_ste': 'REVSTE1M.TOS', 'rmc_tt': 'REVTT.TOS', 'hardcore': 'HARDCORE.PRG', 'llamazap': 'LLAMAZAP.PRG'}.items()},
    'defender_2000': ('d2k', '--from-launcher %slibrary/Atari/Defender\\ 2000\\ \\(1996\\).jag --userdata=%suserdata/atari/defender2000' % (APPDIR, APPDIR)),
    'super_gridrunner_st': ('sgr', '--from-launcher'),
    'super_gridrunner_amiga': ('sgr', '--from-launcher --amiga'),
    'psychedelia': ('psychedelia', '--from-launcher'),
    'colourspace': ('colourspace', '--from-launcher'),
    'colourspace_st': ('tripatron', '--program=YAK.PRG --from-launcher=lightsynth'),
    'trip_a_tron': ('tripatron', '--program=TRIP.PRG --from-launcher=lightsynth'),
    'vlm': ('vlm', '--from-launcher'),
    'vlm2': ('vlm2', '--from-launcher'),
    **{k: ('pocketpc', '--game=%s --from-launcher' % k) for k in ('deflex', 'hover_bovver_2')},
    'neon': ('neon', '--neon_from_launcher=true'),
    't2k_jaguar': ('t2k', '--from-launcher'),
    't2k_native': ('t2k_native', '--from-launcher'),
    't2500': ('t2k_native', '--t2500 --from-launcher'),
    't3k': ('t3k', '--from-launcher'),
    'txk': ('txk', '--from-launcher'),
    'grpp': ('grpp_enhanced', '--edition standard --default-fullscreen --quit-on-close --save-dir %suserdata/grpp --assets %sgrpp/assets' % (APPDIR, APPDIR)),
}


def touchhle():   # the iOS games on touchHLE, with src/minotaur/minotaur.cpp's own options
    import re
    text = open(os.path.join(ROOT, 'src', 'minotaur', 'minotaur.cpp'), encoding='utf-8').read()
    joined = lambda t: ''.join(re.findall(r'"([^"]*)"', t))
    common = joined(re.search(r'kCommon =(.*?);', text, re.S).group(1))
    lib = APPDIR + 'library/Minotaur'
    for m in re.finditer(r'\{"(mino_\w+)", "[^"]*", "([^"]*)",\n((?: +"[^\n]*\n)+)', text):
        opts = re.match(r'\s*((?:"[^"]*"\s*)+)', m.group(3)).group(1)
        OTHERS[m.group(1)] = ('touchhle', '%s/%s --userdata=%suserdata/minotaur %s %s --volume=1.00 --fullscreen' % (
            lib, m.group(2), APPDIR, common, joined(opts).replace('{dir}', lib)))


touchhle()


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


def start_line(v):
    return "am start -n %s/.%s --es program %s --esa args '%s'" % (
        APP, 'TouchHLEActivity' if v.startswith('mino_') else 'PortActivity' if v == 'grpp' else 'ProgramActivity', *((OTHERS[v][0], OTHERS[v][1].replace('\\(', '(').replace('\\)', ')').replace(',', '\\,' if v.startswith('mino_') else ',').replace('\\ ', '\0').replace(' ', ',').replace('\0', ' ')) if v in OTHERS
               else ('retro8', '--game=%s,--from-launcher' % v)))


def check(phone, v):
    adb, screen = phone.adb, phone.screen
    adb('shell', 'am force-stop ' + APP)
    time.sleep(1.5)   # (started at once, the game goes to the activity on its way out)
    adb('shell', 'pm grant %s android.permission.RECORD_AUDIO' % APP)   # (the light synths' question would stay in front of the next games)
    adb('logcat', '-c')
    adb('shell', start_line(v))
    time.sleep(14 if v in OTHERS else 3.5)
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
    for v in (list(OTHERS) if sys.argv[1:] == ['others'] else sys.argv[1:] or versions() + list(OTHERS)):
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
