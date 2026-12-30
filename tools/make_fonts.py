#!/usr/bin/env python3
"""Watch face fonts and text length check.

Run from the project folder after every change in a language.xml:
    pip install pillow
    python tools/make_fonts.py
The script collects the letters used by all languages, rebuilds
resources/fonts/big|mid|small and lists texts that may not fit.
"""
import glob, os, re
import xml.etree.ElementTree as ET
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# (resources folder, screen width, font sizes big/mid/small)
SCREENS = [('resources', 454, (36, 25, 22)), ('resources-round-416x416', 416, (33, 23, 20)),
           ('resources-round-390x390', 390, (31, 21, 19)), ('resources-round-260x260', 260, (22, 14, 13))]
TTF = os.path.join(ROOT, 'tools', 'fonts')

# (file name, weight)
FONTS = [('big', 'SemiBold'), ('mid', 'Bold'), ('small', 'SemiBold')]

# (font, max width in px on the 454 screen, string ids)
LIMITS = [
    # side fields: one size for every language
    ('small', 108, 'WxSun WxPartly WxCloud WxRain WxSnow WxStorm WxFog WxWind WxNone'),
    ('small', 108, 'Steps Heart Calories Active Distance FloorsSlot CatMin Body Stress Messages Battery'),
    ('small', 104, 'CatSteps CatSleep'),
    ('small', 106, 'StampSteps StampKcal StampWorkout StampMaster'),
    ('big', 190, 'Levels'),
    ('big', 370, 'Lvl1 Lvl2 Lvl3'),
    ('mid', 224, 'GoalTitle AllTitle'),
    ('small', 216, 'Workout AllText'),
    ('mid', 296, 'FloorsTitle KcalTitle'),
    ('mid', 260, 'WeekTitle'),
]


def languages():
    result = {}
    for path in sorted(glob.glob(os.path.join(ROOT, 'resources*', 'strings', '*.xml'))):
        name = os.path.basename(os.path.dirname(os.path.dirname(path)))
        result[name] = {s.get('id'): s.text or '' for s in ET.parse(path).getroot().iter('string')}
    return result


def make(out, name, face, size, chars):
    font = ImageFont.truetype(os.path.join(TTF, 'CrimsonText-%s.ttf' % face), size)
    ascent, descent = font.getmetrics()
    sheet = Image.new('L', (512, 1024), 0)
    draw = ImageDraw.Draw(sheet)
    x = y = 1
    row = 0
    lines = []
    advance = {}
    for ch in chars:
        left, top, right, bottom = font.getbbox(ch, anchor='la')
        w, h = max(1, right - left), max(1, bottom - top)
        if x + w + 1 > 512:
            x, y, row = 1, y + row + 1, 0
        draw.text((x - left, y - top), ch, font=font, fill=255, anchor='la')
        advance[ch] = round(font.getlength(ch))
        lines.append('char id=%d x=%d y=%d width=%d height=%d xoffset=%d yoffset=%d xadvance=%d page=0 chnl=15'
                     % (ord(ch), x, y, w, h, left, top, advance[ch]))
        x += w + 1
        row = max(row, h)
    height = y + row + 1
    sheet.crop((0, 0, 512, height)).save(os.path.join(out, name + '.png'))
    head = ['info face="CrimsonText" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1' % size,
            'common lineHeight=%d base=%d scaleW=512 scaleH=%d pages=1 packed=0' % (ascent + descent, ascent, height),
            'page id=0 file="%s.png"' % name, 'chars count=%d' % len(lines)]
    with open(os.path.join(out, name + '.fnt'), 'w', encoding='utf-8') as f:
        f.write('\n'.join(head + lines) + '\n')
    return font, advance


def main():
    langs = languages()
    chars = set(chr(c) for c in range(32, 127)) | set('°·')
    for strings in langs.values():
        for key, text in strings.items():
            # the settings menu uses the system font
            if not key.startswith(('Set', 'Opt')):
                chars |= set(text)
    chars = sorted(c for c in chars if c.isprintable())
    made = {}
    for folder, width, sizes in SCREENS:
        out = os.path.join(ROOT, folder, 'fonts')
        os.makedirs(out, exist_ok=True)
        made[width] = {name: make(out, name, face, size, chars) for (name, face), size in zip(FONTS, sizes)}

    missing = made[454]['mid'][0].getmask(chr(0xE000)).getbbox()
    for ch in chars:
        if ord(ch) > 0x2FF:
            if made[454]['mid'][0].getmask(ch).getbbox() == missing:
                print('WARNING: the font has no glyph for', repr(ch))

    base = set(langs['resources'])
    problems = 0
    for lang, strings in langs.items():
        for key in sorted(base - set(strings) - {'AppName'}):
            print('%s: missing string %s (English will be used)' % (lang, key))
        for folder, screen, sizes in SCREENS:
            for font, limit, keys in LIMITS:
                for key in keys.split():
                    width = sum(made[screen][font][1].get(c, 0) for c in strings.get(key, ''))
                    allowed = round(limit * screen / 454)
                    if width > allowed:
                        problems += 1
                        print('%s %d: %s "%s" is too long (%d px, max %d)' % (lang, screen, key, strings[key], width, allowed))
    print('Done: %d characters, %d texts to shorten.' % (len(chars), problems))


if __name__ == '__main__':
    main()
