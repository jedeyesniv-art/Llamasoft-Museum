"""The collection's clean sans (owner 2026-12-19: Inter throughout, as the museum's signs): makes
src/sansfont_data.cpp - four weights of res/museum/fonts/InterVariable.ttf (SIL OFL), each one fixed instance cut down
to the characters the programs draw, as byte arrays built into the `common` library (src/sansfont.cpp draws them
with stb_truetype). Every program has the font without a file to find.

python -I tools/sans_font.py          (needs fontTools: python -m pip install fonttools)
"""
import io
import os

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
SRC = os.path.join(ROOT, 'res', 'museum', 'fonts', 'InterVariable.ttf')
OUT = os.path.join(ROOT, 'src', 'sansfont_data.cpp')
WEIGHTS = [('Regular', 400), ('Medium', 500), ('SemiBold', 600), ('Bold', 700)]
# Basic Latin, Latin-1, and the few beyond: dashes, quotes, the ellipsis, bullets, arrows, the times sign's kin
CHARS = [chr(c) for c in range(0x20, 0x7f)] + [chr(c) for c in range(0xa0, 0x180)] + list(
    '\u2013\u2014\u2018\u2019\u201c\u201d\u2026\u2022\u00b7\u2190\u2191\u2192\u2193\u2605\u2606\u2715\u25cb\u25a1\u25b3\u2122')


def main():
    parts = ['// sansfont_data.cpp - made by tools/sans_font.py from res/museum/fonts/InterVariable.ttf (Inter, SIL Open Font',
             '// License 1.1: res/museum/fonts/Inter-LICENSE.txt). Do not edit.', '#include "sansfont.h"', '',
             'namespace sans {', '']
    for name, wght in WEIGHTS:
        font = TTFont(SRC)
        inst = instancer.instantiateVariableFont(font, {'wght': wght, 'opsz': 14}, inplace=False)
        opts = subset.Options()
        opts.layout_features = ['kern']
        opts.name_IDs = []
        opts.notdef_outline = True
        opts.glyph_names = False
        sub = subset.Subsetter(opts)
        sub.populate(text=''.join(CHARS))
        sub.subset(inst)
        buf = io.BytesIO()
        inst.save(buf)
        data = buf.getvalue()
        have = set(inst.getBestCmap())
        missing = [hex(ord(c)) for c in CHARS if ord(c) not in have]
        print('%-9s %6d bytes, %d glyphs%s' % (name, len(data), len(have), (', not in Inter: ' + ' '.join(missing)) if missing else ''))
        parts.append('extern const unsigned char k%s[] = {' % name)
        for i in range(0, len(data), 24):
            parts.append('  ' + ','.join(str(b) for b in data[i:i + 24]) + ',')
        parts.append('};')
        parts.append('extern const unsigned k%sSize = %d;' % (name, len(data)))
        parts.append('')
    parts.append('}  // namespace sans')
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(parts) + '\n')


if __name__ == '__main__':
    main()
