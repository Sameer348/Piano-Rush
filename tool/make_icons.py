#!/usr/bin/env python3
"""Turns tool/icon/*.png into Android launcher + splash resources."""
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), '..')
RES = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
SRC = os.path.join(os.path.dirname(__file__), 'icon')
full = Image.open(os.path.join(SRC, 'icon_full.png')).convert('RGBA')
fg = Image.open(os.path.join(SRC, 'icon_foreground.png')).convert('RGBA')
bg = Image.open(os.path.join(SRC, 'icon_background.png')).convert('RGBA')

def rounded(img, radius_frac):
    mask = Image.new('L', img.size, 0)
    d = ImageDraw.Draw(mask)
    w, h = img.size
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=int(w * radius_frac), fill=255)
    out = img.copy()
    out.putalpha(mask)
    return out

def circle(img):
    mask = Image.new('L', img.size, 0)
    ImageDraw.Draw(mask).ellipse((0, 0, img.size[0] - 1, img.size[1] - 1), fill=255)
    out = img.copy()
    out.putalpha(mask)
    return out

dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for d, k in dens.items():
    folder = os.path.join(RES, f'mipmap-{d}')
    os.makedirs(folder, exist_ok=True)
    s = int(48 * k)
    rounded(full, 0.18).resize((s, s), Image.LANCZOS).save(os.path.join(folder, 'ic_launcher.png'))
    circle(full).resize((s, s), Image.LANCZOS).save(os.path.join(folder, 'ic_launcher_round.png'))
    a = int(108 * k)
    fg.resize((a, a), Image.LANCZOS).save(os.path.join(folder, 'ic_launcher_foreground.png'))
    bg.resize((a, a), Image.LANCZOS).save(os.path.join(folder, 'ic_launcher_background.png'))
    # splash logo for pre-Android-12 launch screen (96dp rounded)
    dfolder = os.path.join(RES, f'drawable-{d}')
    os.makedirs(dfolder, exist_ok=True)
    sp = int(120 * k)
    rounded(full, 0.22).resize((sp, sp), Image.LANCZOS).save(os.path.join(dfolder, 'splash_logo.png'))

# Play Store icon 512x512
rounded(full, 0.0).resize((512, 512), Image.LANCZOS).convert('RGB').save(os.path.join(ROOT, 'store', 'play_icon_512.png'))
print('icons written')
