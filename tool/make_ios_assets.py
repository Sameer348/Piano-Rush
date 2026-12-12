"""Writes iOS app icons (no alpha, as Apple requires) and the launch logo."""
import json, os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = Image.open(os.path.join(ROOT, 'tool/icon/icon_full.png')).convert('RGBA')
bg = Image.new('RGBA', src.size, (42, 11, 94, 255))
full = Image.alpha_composite(bg, src).convert('RGB')

icons = os.path.join(ROOT, 'ios/Runner/Assets.xcassets/AppIcon.appiconset')
spec = json.load(open(os.path.join(icons, 'Contents.json')))
for img in spec['images']:
    px = round(float(img['size'].split('x')[0]) * int(img['scale'][0]))
    full.resize((px, px), Image.LANCZOS).save(os.path.join(icons, img['filename']))

fg = Image.open(os.path.join(ROOT, 'tool/icon/icon_foreground.png')).convert('RGBA')
launch = os.path.join(ROOT, 'ios/Runner/Assets.xcassets/LaunchImage.imageset')
for name, px in [('LaunchImage.png', 168), ('LaunchImage@2x.png', 336), ('LaunchImage@3x.png', 504)]:
    fg.resize((px, px), Image.LANCZOS).save(os.path.join(launch, name))
print('iOS icons + launch image written')
