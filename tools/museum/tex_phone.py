"""The museum's textures for phones (docs/android/ANDROID.md THE MUSEUM): Museum\\packed -> Museum\\packed_phone, by tex_phone.gd in
Godot's editor program (it alone can compress). Only what is new or changed; --all: everything. After tex_pack.py."""
import os, subprocess, sys, tempfile
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
A, B = os.path.join(R, 'Museum', 'packed'), os.path.join(R, 'Museum', 'packed_phone')
todo, keep = [], set()
for d, _, fs in os.walk(A):
    for f in fs:
        r = os.path.relpath(os.path.join(d, f), A).replace('\\', '/')
        to = os.path.join(B, r[:-4] + '.tex'); keep.add(os.path.normcase(to))
        if '--all' in sys.argv or not os.path.exists(to) or os.path.getmtime(to) < os.path.getmtime(os.path.join(A, r)): todo.append(r)
for d, _, fs in os.walk(B):
    for f in fs:
        if os.path.normcase(os.path.join(d, f)) not in keep: os.remove(os.path.join(d, f))
if todo:
    with tempfile.TemporaryDirectory() as t:
        lst = os.path.join(t, 'list.txt'); open(lst, 'w', newline='\n').write('\n'.join(todo))
        r = subprocess.run([os.path.join(R, 'third_party', 'godot', 'Godot_v4.8-stable_win64_console.exe'), '--headless', '--path', os.path.join(R, 'src', 'museum'),
                            '--script', os.path.join(R, 'tools', 'museum', 'tex_phone.gd'), '--', A.replace('\\', '/'), B.replace('\\', '/'), lst.replace('\\', '/')], capture_output=True, text=True)
        said = [l for l in (r.stdout + r.stderr).splitlines() if 'tex_phone' in l or 'ERROR' in l]
        print('\n'.join(said[:12]))
made = [os.path.join(d, f) for d, _, fs in os.walk(B) for f in fs]
print('%d made now; %d in all, %.0f MB (the PC\'s %.0f)' % (len(todo), len(made), sum(map(os.path.getsize, made)) / 1e6, sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(A) for f in fs) / 1e6))
sys.exit(len(made) != len(keep))
