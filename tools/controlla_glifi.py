#!/usr/bin/env python3
"""Controlla che ogni carattere usato nei testi del gioco esista nei font (niente quadratini).

Uso: python3 tools/controlla_glifi.py
Legge le stringhe di scripts/*.gd e della pagina dei telefoni e le confronta con Barlow Condensed (titoli)
e Titillium Web (testi); aggiunge i testi delle carte. Esce con errore se manca qualcosa.
"""
import glob, os, re, sys
from fontTools.ttLib import TTFont

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
testi = []
for f in glob.glob(R + '/scripts/*.gd'):
    src = open(f, encoding='utf-8').read()
    src = '\n'.join(l for l in src.splitlines() if not l.strip().startswith('#'))
    testi += [t.replace('\\n', ' ').replace('\\"', '"') for t in re.findall(r'"((?:[^"\\]|\\.)*)"', src)]
for f in [R + '/web/js/telefono.js', R + '/web/shell.html', R + '/web/telefono.html']:
    src = open(f, encoding='utf-8').read()
    src = re.sub(r'(?m)^\s*//[^\n]*', '', src)
    src = re.sub(r'<style>.*?</style>', '', src, flags=re.S)
    src = re.sub(r'<script.*?</script>', '', src, flags=re.S) if f.endswith('.html') else src
    testi += re.findall(r"'((?:[^'\\]|\\.)*)'", src)
    testi += re.findall(r'`([^`]*)`', src, re.S)
    testi += re.findall(r'>([^<>{}]+)<', src)
_c = __import__('json').load(open(R + '/assets/carte/carte.json', encoding='utf-8'))
testi += [str(c.get(k, '')) for v in _c.values() for c in v for k in ('nome', 'testo')]
caratteri = set(''.join(testi)) - set('\n\t\r')
errori = 0
for font in ['BarlowCondensed_900Black_Italic.ttf', 'BarlowCondensed_800ExtraBold.ttf', 'BarlowCondensed_600SemiBold.ttf', 'TitilliumWeb_400Regular.ttf', 'TitilliumWeb_700Bold.ttf', 'TitilliumWeb_400Regular_Italic.ttf']:
    cmap = TTFont(R + '/assets/font/' + font).getBestCmap()
    manca = sorted(ch for ch in caratteri if ord(ch) not in cmap and ord(ch) > 31)
    if manca:
        print(f'{font}: mancano {"".join(manca)!r} ' + ' '.join(f'U+{ord(c):04X}' for c in manca))
        errori += 1
    else:
        print(f'{font}: tutti i {len(caratteri)} caratteri presenti')
sys.exit(1 if errori else 0)
