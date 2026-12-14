"""Sinh logo app từ font có sẵn: python tool/gen_icon.py

Ra 3 file trong assets/icon/ (đầu vào cho flutter_launcher_icons):
- icon.png            1024x1024, nền đỏ đầy đủ (iOS, Android cũ, favicon)
- icon_foreground.png 1024x1024 nền trong suốt, hình nằm trong vùng an toàn
                      của adaptive icon Android (66% giữa)
- favicon.png         64x64 cho trang admin
"""
from PIL import Image, ImageDraw, ImageFont

SIZE = 1024
RED_TOP, RED_BOTTOM = (236, 92, 96), (214, 56, 62)   # quanh AppColors.primary #E5484D
GOLD = (245, 165, 36)                                # AppColors.secondary #F5A524
FONT = 'assets/fonts/NotoSerifSC-SemiBold.ttf'
GLYPH = '汉'


def gradient(size):
    img = Image.new('RGBA', (size, size))
    d = ImageDraw.Draw(img)
    for y in range(size):
        t = y / (size - 1)
        c = tuple(round(a + (b - a) * t) for a, b in zip(RED_TOP, RED_BOTTOM))
        d.line([(0, y), (size, y)], fill=c + (255,))
    return img


def mark(size, scale):
    """Chữ 汉 trắng + vạch vàng, vẽ trên nền trong suốt; scale = tỉ lệ so với cạnh."""
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(FONT, round(size * 0.62 * scale))
    l, t, r, b = d.textbbox((0, 0), GLYPH, font=font)
    w, h = r - l, b - t
    bar_h, gap = round(size * 0.04 * scale), round(size * 0.06 * scale)
    total = h + gap + bar_h
    x = (size - w) / 2 - l
    y = (size - total) / 2 - t
    d.text((x, y), GLYPH, font=font, fill=(255, 255, 255, 255))
    bar_w = round(size * 0.30 * scale)
    by = (size - total) / 2 + h + gap
    d.rounded_rectangle([(size - bar_w) / 2, by, (size + bar_w) / 2, by + bar_h],
                        radius=bar_h / 2, fill=GOLD + (255,))
    return img


full = gradient(SIZE)
full.alpha_composite(mark(SIZE, 0.86))
full.convert('RGB').save('assets/icon/icon.png')            # iOS không nhận alpha
mark(SIZE, 0.72).save('assets/icon/icon_foreground.png')    # vùng an toàn adaptive
full.convert('RGB').resize((64, 64), Image.LANCZOS).save('admin/favicon.png')
print('ok')
