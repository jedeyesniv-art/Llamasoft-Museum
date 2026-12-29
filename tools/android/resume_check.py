"""Is the game still being played after the phone was away from it? python -I tools/android/resume_check.py [version id ...]
On each running emulator: the launcher, a game over it; the screen off and on again; then the home screen, and back by the
app's icon. Each time: the same process, its activity in front, its picture there and not black, nothing playing while
away, no crash, no OpenGL errors after. (still) = the same picture a second later: a game that paused itself, or a title. Pictures -> logs/android/resume/<id>.png (before, after the screen, after the icon, a moment later)."""
import os
import queue
import re
import subprocess
import sys
import threading
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_games as cg   # noqa: E402  (how each program is started)
from PIL import Image, ImageChops   # noqa: E402

OUT = os.path.join(cg.ROOT, 'logs', 'android', 'resume')
ONE_EACH = ['mino_gridrunner', 'gridrunner_c64', 't2k_native', 't3k', 'vlm', 'vlm2', 'trip_a_tron', 'grpp']


def pid(phone):
    m = re.search(r'\s(\d+)\s.*' + re.escape(cg.APP) + ':program', phone.adb('shell', 'ps -A').decode())
    return m and m.group(1)


def front(phone):
    m = re.search(r'topResumedActivity=.*?/\.?(\S+?)\s', phone.adb('shell', 'dumpsys activity activities').decode('utf-8', 'replace'))
    return m.group(1).split('.')[-1] if m else '?'


def playing(phone, who):   # (its sound still going out, by the system's list)
    text = phone.adb('shell', 'dumpsys audio').decode('utf-8', 'replace')
    return any('state:started' in l and '/%s ' % who in l for l in text.splitlines() if 'AudioPlaybackConfiguration' in l)


def check(phone, v):
    adb, bad = phone.adb, []
    adb('shell', 'am force-stop ' + cg.APP)
    adb('shell', 'input keyevent 224')
    time.sleep(1.5)
    adb('shell', 'pm grant %s android.permission.RECORD_AUDIO' % cg.APP)
    adb('logcat', '-b', 'all', '-c')
    icon = 'am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -f 0x10200000 -n %s/.SetupActivity' % cg.APP
    adb('shell', icon)
    time.sleep(8)
    adb('shell', cg.start_line(v))
    time.sleep(14 if v in cg.OTHERS else 5)
    if v.startswith('mino_'):   # (into the game)
        for _ in range(3):
            adb('shell', 'input swipe 1200 540 1210 545 150')
            time.sleep(1.2)
    activity, was = front(phone), pid(phone)
    shots = [phone.screen()]
    if not was: return 'NOT RUNNING'
    want = 'TouchHLEActivity' if v.startswith('mino_') else 'PortActivity' if v == 'grpp' else 'ProgramActivity'
    ran = adb('shell', 'cat /proc/%s/maps' % was).decode('utf-8', 'replace')
    if activity != want or 'lib%s.so' % (cg.OTHERS[v][0] if v in cg.OTHERS else 'retro8') not in ran:
        return 'NOT THE GAME ASKED FOR (%s in front)' % activity
    before = playing(phone, was)

    def back(how):
        now, top = pid(phone), front(phone)
        if now != was: bad.append(how + ': ENDED' if not now else how + ': STARTED AGAIN')
        if top != activity: bad.append('%s: %s IN FRONT' % (how, top))
        shots.append(phone.screen())
        if max(m for _, m in shots[-1].getextrema()) < 24: bad.append(how + ': BLACK')

    adb('shell', 'input keyevent 223')
    time.sleep(5)
    if playing(phone, was): bad.append('screen off: STILL PLAYING')
    adb('shell', 'input keyevent 224')
    adb('shell', 'wm dismiss-keyguard')
    time.sleep(3)
    back('screen')
    adb('shell', 'input keyevent 3')
    time.sleep(5)
    if playing(phone, was): bad.append('home: STILL PLAYING')
    adb('shell', icon)
    time.sleep(3)
    back('icon')
    if before and not playing(phone, was): bad.append('SILENT after')
    time.sleep(1)
    shots.append(phone.screen())
    if not ImageChops.difference(shots[-1], shots[-2]).getbbox(): bad.append('(still)')
    said = adb('logcat', '-d', '--pid=' + was).decode('utf-8', 'replace').splitlines()
    if sum(' GL error ' in l for l in said[-400:]) > 5: bad.append('GL ERRORS (the picture may stand still)')
    if cg.APP in adb('logcat', '-d', '-b', 'crash').decode('utf-8', 'replace'): bad.append('CRASHED')
    sheet = Image.new('RGB', (1200, 540))
    for i, s in enumerate(shots):
        s.thumbnail((600, 270))
        sheet.paste(s, (i % 2 * 600, i // 2 * 270))
    sheet.save(os.path.join(OUT, v + (phone.serial if len(sys.argv) > 1 and sys.argv[1].startswith('--on=') else '') + '.png'))
    return ', '.join(bad)


def main():
    os.makedirs(OUT, exist_ok=True)
    names = queue.Queue()
    only = [a[5:] for a in sys.argv[1:] if a.startswith('--on=')]   # (--on=emulator-5554: that one alone)
    for v in [a for a in sys.argv[1:] if not a.startswith('--')] or ONE_EACH: names.put(v)
    wrong = []

    def work(phone):
        while True:
            try: v = names.get_nowait()
            except queue.Empty: return
            r = check(phone, v)
            if r.replace('(still)', '').strip(', '): wrong.append(v)
            print('%-20s %s  [%s]' % (v, r or 'ok', phone.serial), flush=True)
    serials = [l.split()[0] for l in subprocess.run([cg.ADB, 'devices'], capture_output=True, text=True).stdout.splitlines()
               if l.endswith('\tdevice') and l.startswith('emulator') and (not only or l.split()[0] in only)]
    all_ = [threading.Thread(target=work, args=(cg.Phone(s),)) for s in serials]
    for s in serials: cg.Phone(s).adb('root')
    time.sleep(2)
    for t in all_: t.start()
    for t in all_: t.join()
    print('%d not kept: %s' % (len(wrong), ' '.join(wrong)) if wrong else 'all kept')


if __name__ == '__main__':
    main()
