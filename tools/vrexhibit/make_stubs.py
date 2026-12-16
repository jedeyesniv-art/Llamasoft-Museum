"""src/vrexhibit/openvr_stubs.inc (and openvr_stubs_1_8.inc) from third_party/openvr/openvr.h (and 1.8.19/openvr.h): for each OpenVR interface our stand-in runtime
offers, a class with every method in the header's order (= the vtable the game calls through), each doing nothing
but noting its first call in the log. src/vrexhibit/openvr_api.cpp overrides the ones that matter.

    python -I tools/vrexhibit/make_stubs.py
"""
import os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..')
for header, inc in (('openvr.h', 'openvr_stubs.inc'), ('1.8.19/openvr.h', 'openvr_stubs_1_8.inc')):
    src = open(os.path.join(ROOT, 'third_party', 'openvr', header), encoding='utf-8', errors='replace').read()
    src = re.sub(r'/\*.*?\*/', '', src, flags=re.S)
    src = re.sub(r'//[^\n]*', '', src)
    out = ['// Made by tools/vrexhibit/make_stubs.py from third_party/openvr/%s - not edited by hand.\n' % header]
    for name in ('IVRSystem', 'IVRCompositor', 'IVRInput'):
        m = re.search(r'class\s+' + name + r'\s*\{(.*?)\n\s*\};', src, flags=re.S)
        body = m.group(1)
        out.append('class %sStubs : public vr::%s {\n public:\n' % (name, name))
        n = 0
        for decl in re.finditer(r'virtual\s+(.*?)\s*=\s*0\s*;', body, flags=re.S):
            text = ' '.join(decl.group(1).split())
            f = re.match(r'(.*?)(\w+)\s*\((.*)\)\s*(const)?$', text)
            ret, fn, args, const = f.group(1).strip(), f.group(2), f.group(3).strip(), f.group(4) or ''
            tail = '' if ret == 'void' else ' return {};'
            out.append('  %s %s(%s) %s override { Stub(%d, "%s::%s");%s }\n' % (ret, fn, args, const, n, name, fn, tail))
            n += 1
        out.append('};\n')
        print(header, name, n, 'methods')
    open(os.path.join(ROOT, 'src', 'vrexhibit', inc), 'w', encoding='utf-8', newline='\n').write(''.join(out))
