"""Google Play feature graphic (1024x500). Run from the project root."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1024, 500
img = Image.new('RGB', (W, H))
d = ImageDraw.Draw(img)
for y in range(H):
    t = y / H
    d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip((123, 47, 247), (18, 6, 31))))
glow = Image.new('L', (W, H), 0)
ImageDraw.Draw(glow).ellipse((600, 140, 1140, 680), fill=120)
glow = glow.filter(ImageFilter.GaussianBlur(90))
img.paste(Image.new('RGB', (W, H), (255, 46, 147)), (0, 0), glow)
icon = Image.open('store/app_icon_1024.png').resize((300, 300), Image.LANCZOS)
mask = Image.new('L', (300, 300), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, 299, 299), radius=66, fill=255)
img.paste(icon, (70, 100), mask)
black = 'assets/fonts/Nunito-Black.ttf'
d = ImageDraw.Draw(img)
d.text((410, 150), 'BOLLYWOOD', font=ImageFont.truetype(black, 64), fill=(255, 209, 102))
d.text((412, 228), 'PIANO RUSH', font=ImageFont.truetype(black, 46), fill='white')
bold = ImageFont.truetype('assets/fonts/Nunito-Bold.ttf', 28)
d.text((414, 310), '36 original Indian melodies', font=bold, fill=(237, 231, 255))
d.text((414, 350), 'Free · Offline · No Ads', font=bold, fill=(127, 216, 255))
img.save('store/feature_graphic_1024x500.png')
