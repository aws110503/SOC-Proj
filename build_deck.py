#!/usr/bin/env python3
"""Assemble the SOAR presentation: embed screenshots, fonts, QR into template."""
import base64, io, os, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
TEMPLATE = ROOT / 'deck-template.html'
SCREENSHOTS = ROOT / 'screenshots'
OUTPUT = ROOT / 'index.html'

def install(*p):
    import subprocess; subprocess.check_call([sys.executable,'-m','pip','install','-q']+list(p))

try: from PIL import Image
except ImportError: install('Pillow'); from PIL import Image

try: import qrcode
except ImportError: install('qrcode[pil]'); import qrcode

HAS_FONTTOOLS = False
try:
    from fontTools.ttLib import TTFont
    from fontTools import subset as ft_subset
    import brotli  # noqa
    HAS_FONTTOOLS = True
except ImportError:
    try: install('fonttools','brotli'); from fontTools.ttLib import TTFont; from fontTools import subset as ft_subset; HAS_FONTTOOLS = True
    except Exception: pass

IMGS = {
    'SHUFFLE':'201019','N8N':'164558','TRACECAT':'145611',
    'WAZUH_OVERVIEW':'142218','WAZUH_MITRE':'202359',
    'THEHIVE':'140913','WAZUH_AGENTS':'202344',
}

def find(code):
    for f in SCREENSHOTS.glob('*.png'):
        if code in f.name: return f
    return None

def crop_encode(path, top=115, bottom=48, quality=82):
    img = Image.open(path)
    w, h = img.size
    img = img.crop((0, top, w, h - bottom))
    if img.mode == 'RGBA':
        bg = Image.new('RGB', img.size, (13, 17, 23))
        bg.paste(img, mask=img.split()[3])
        img = bg
    elif img.mode != 'RGB':
        img = img.convert('RGB')
    if img.width > 1600:
        r = 1600/img.width
        img = img.resize((1600, int(img.height*r)), Image.LANCZOS)
    buf = io.BytesIO()
    img.save(buf,'JPEG',quality=quality,optimize=True)
    return 'data:image/jpeg;base64,'+base64.b64encode(buf.getvalue()).decode()

def make_qr():
    qr = qrcode.QRCode(version=1,box_size=6,border=2)
    qr.add_data('https://github.com/aws110503/SOC-Proj')
    qr.make(fit=True)
    img = qr.make_image(fill_color='#1a2332',back_color='#e6edf3')
    buf = io.BytesIO()
    img.save(buf,'PNG')
    return 'data:image/png;base64,'+base64.b64encode(buf.getvalue()).decode()

CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 \t\n.,;:!?'\"()[]{}/@#$%&*+-=<>_~`|\\^" \
    + "àáâãäåæçèéêëìíîïñòóôõöùúûüýÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ—–·▸✓⚠✗•→←↓↑■□●○♦"

def embed_fonts():
    fonts_dir = Path(r'C:\Windows\Fonts')
    css = ''
    specs = [('DeckSans','segoeui.ttf','400'),('DeckSans','segoeuib.ttf','700')]
    mono = [('DeckMono','consola.ttf','400')]
    for name, file, weight in specs + mono:
        p = fonts_dir / file
        if not p.exists():
            print(f'  ! {file} not found, skipping'); continue
        if HAS_FONTTOOLS:
            font = TTFont(str(p))
            opts = ft_subset.Options()
            opts.flavor = 'woff2'; opts.desubroutinize = True
            sub = ft_subset.Subsetter(options=opts)
            sub.populate(text=CHARS)
            sub.subset(font)
            font.flavor = 'woff2'
            buf = io.BytesIO(); font.save(buf)
            b64 = base64.b64encode(buf.getvalue()).decode()
            fmt = "woff2"
            print(f'  + {name} {weight} woff2 ({len(b64)//1024}KB)')
        else:
            b64 = base64.b64encode(p.read_bytes()).decode()
            fmt = "truetype"
            print(f'  + {name} {weight} ttf ({len(b64)//1024}KB)')
        css += f"@font-face{{font-family:'{name}';src:url('data:font/{fmt};base64,{b64}')format('{fmt}');font-weight:{weight};font-display:swap}}\n"
    return css

def main():
    print('=== Building SOAR presentation deck ===\n')
    images = {}
    for name, code in IMGS.items():
        path = find(code)
        if path:
            data = crop_encode(path)
            images[name] = data
            print(f'  + {name} ({len(data)//1024}KB)')
        else:
            images[name] = ''; print(f'  ! {name} not found')
    qr = make_qr(); print(f'  + QR code')
    print()
    fonts_css = embed_fonts()
    print()
    if not TEMPLATE.exists():
        print(f'ERROR: {TEMPLATE} not found'); sys.exit(1)
    html = TEMPLATE.read_text(encoding='utf-8')
    html = html.replace('/* __FONTS__ */', fonts_css)
    html = html.replace('__QR_CODE__', qr)
    for name, data in images.items():
        html = html.replace(f'__IMG_{name}__', data)
    OUTPUT.write_text(html, encoding='utf-8')
    mb = os.path.getsize(OUTPUT) / (1024*1024)
    print(f'=== Written {OUTPUT.name} ({mb:.1f} MB) ===')
    import re
    rem = set(re.findall(r'__[A-Z_]+__', html))
    if rem: print(f'WARNING unresolved: {rem}')

if __name__ == '__main__':
    main()
