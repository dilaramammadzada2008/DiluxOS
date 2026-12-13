#!/usr/bin/env python3
"""Dilux OS brendinq şəkilləri: loqo, divar kağızı, GRUB fonu, installer şəkilləri.

İstifadə: python3 gen_branding.py <overlay_qovluğu> <iso_qovluğu>
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OVERLAY = sys.argv[1] if len(sys.argv) > 1 else "overlay"
ISO = sys.argv[2] if len(sys.argv) > 2 else "iso"
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FR = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
VIOLET = (124, 92, 255)
CYAN = (63, 208, 255)
NIGHT = [(10, 11, 28), (27, 18, 64), (6, 43, 63)]


def path(*parts):
    p = os.path.join(*parts)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    return p


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(w, h, stops):
    """Diaqonal qradiyent: kiçik şəkil hesablanır, sonra hamar böyüdülür."""
    sw, sh = 64, 36
    small = Image.new("RGB", (sw, sh))
    px = small.load()
    n = len(stops) - 1
    for y in range(sh):
        for x in range(sw):
            t = (x / (sw - 1)) * 0.65 + (y / (sh - 1)) * 0.35
            i = min(int(t * n), n - 1)
            px[x, y] = lerp(stops[i], stops[i + 1], t * n - i)
    return small.resize((w, h), Image.BICUBIC)


def glow(img, center, radius, color, alpha):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x, y = center
    d.ellipse([x - radius, y - radius, x + radius, y + radius], fill=color + (alpha,))
    layer = layer.filter(ImageFilter.GaussianBlur(radius * 0.45))
    img.alpha_composite(layer)


def logo(size, ring=True, letter=True):
    """Dairəvi qradiyent halqa, ortada D hərfi, sağ yuxarıda AI qığılcımı."""
    S = size * 4
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    grad = gradient(S, S, [VIOLET, CYAN]).convert("RGBA")
    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    pad = int(S * 0.06)
    md.ellipse([pad, pad, S - pad, S - pad], fill=255)
    inner = int(S * 0.17)
    md.ellipse([inner, inner, S - inner, S - inner], fill=0)
    if ring:
        img.paste(grad, (0, 0), mask)
    # ic disk
    disk = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(disk).ellipse([inner + S // 40, inner + S // 40, S - inner - S // 40, S - inner - S // 40],
                                 fill=(20, 21, 43, 255))
    if letter:
        img.alpha_composite(disk)
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FB, int(S * 0.42))
    bbox = d.textbbox((0, 0), "D", font=f)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    if letter:
        d.text(((S - tw) / 2 - bbox[0] - S * 0.01, (S - th) / 2 - bbox[1]), "D", font=f, fill=(255, 255, 255, 255))
    # AI qigilcimi (4 guseli ulduz)
    cx, cy, r = S * 0.78, S * 0.22, S * 0.13
    star = [(cx, cy - r), (cx + r * 0.22, cy - r * 0.22), (cx + r, cy), (cx + r * 0.22, cy + r * 0.22),
            (cx, cy + r), (cx - r * 0.22, cy + r * 0.22), (cx - r, cy), (cx - r * 0.22, cy - r * 0.22)]
    if not ring:
        return img.resize((size, size), Image.LANCZOS)
    halo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(halo).polygon(star, fill=CYAN + (200,))
    img.alpha_composite(halo.filter(ImageFilter.GaussianBlur(S * 0.02)))
    d.polygon(star, fill=(255, 255, 255, 255))
    return img.resize((size, size), Image.LANCZOS)


def centered_text(d, y, text, font, fill, width, spacing=0):
    if spacing:
        total = sum(d.textlength(ch, font=font) for ch in text) + spacing * (len(text) - 1)
        x = (width - total) / 2
        for ch in text:
            d.text((x, y), ch, font=font, fill=fill)
            x += d.textlength(ch, font=font) + spacing
    else:
        w = d.textlength(text, font=font)
        d.text(((width - w) / 2, y), text, font=font, fill=fill)


def wallpaper(w, h, with_text=True, dim=1.0):
    img = gradient(w, h, NIGHT).convert("RGBA")
    glow(img, (int(w * 0.18), int(h * 0.25)), int(h * 0.45), VIOLET, int(90 * dim))
    glow(img, (int(w * 0.85), int(h * 0.80)), int(h * 0.50), CYAN, int(60 * dim))
    glow(img, (int(w * 0.62), int(h * 0.12)), int(h * 0.20), (255, 90, 200), int(35 * dim))
    # nazik orbit xetleri
    rings = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rings)
    cx, cy = w // 2, int(h * 0.44)
    for i, r in enumerate([h * 0.30, h * 0.42, h * 0.56]):
        rd.ellipse([cx - r * 1.6, cy - r, cx + r * 1.6, cy + r], outline=(255, 255, 255, 18 - i * 4), width=2)
    img.alpha_composite(rings)
    if with_text:
        lg = logo(int(h * 0.20))
        img.alpha_composite(lg, (cx - lg.width // 2, int(h * 0.27)))
        d = ImageDraw.Draw(img)
        centered_text(d, int(h * 0.50), "Dilux OS", ImageFont.truetype(FB, int(h * 0.075)), (255, 255, 255, 255), w)
        centered_text(d, int(h * 0.60), "AI inteqrasiya olunmuş Linux əməliyyat sistemi", ImageFont.truetype(FR, int(h * 0.026)),
                      (180, 190, 230, 255), w, spacing=int(h * 0.002))
    return img.convert("RGB")


def text_png(text, font, fill):
    tmp = ImageDraw.Draw(Image.new("RGBA", (1, 1)))
    l, t, r, b = tmp.textbbox((0, 0), text, font=font)
    img = Image.new("RGBA", (r - l + 8, b - t + 8), (0, 0, 0, 0))
    ImageDraw.Draw(img).text((4 - l, 4 - t), text, font=font, fill=fill)
    return img


def card(w, h, title, lines):
    img = gradient(w, h, NIGHT).convert("RGBA")
    glow(img, (int(w * 0.15), int(h * 0.2)), int(h * 0.6), VIOLET, 80)
    glow(img, (int(w * 0.9), int(h * 0.9)), int(h * 0.6), CYAN, 60)
    lg = logo(int(h * 0.30))
    img.alpha_composite(lg, (int(w * 0.07), int(h * 0.12)))
    d = ImageDraw.Draw(img)
    d.text((int(w * 0.07) + lg.width + int(w * 0.04), int(h * 0.17)), title,
           font=ImageFont.truetype(FB, int(h * 0.09)), fill=(255, 255, 255, 255))
    f = ImageFont.truetype(FR, int(h * 0.05))
    y = int(h * 0.52)
    for line in lines:
        d.text((int(w * 0.08), y), "•  " + line, font=f, fill=(215, 220, 245, 255))
        y += int(h * 0.085)
    return img.convert("RGB")


def main():
    bg = os.path.join(OVERLAY, "usr/share/backgrounds/dilux")
    wallpaper(1920, 1080).save(path(bg, "wallpaper.png"))
    wallpaper(1920, 1080, with_text=False, dim=0.8).save(path(bg, "grub.png"))
    wallpaper(1024, 768, with_text=False, dim=0.8).save(path(ISO, "boot/grub/dilux-bg.png"))
    for s, name in [(256, "dilux-logo.png"), (128, "dilux-ai.png"), (48, "dilux-ai-48.png")]:
        logo(s).save(path(OVERLAY, "usr/share/pixmaps", name))
    br = os.path.join(OVERLAY, "etc/calamares/branding/dilux")
    logo(256).save(path(br, "logo.png"))
    card(900, 380, "Dilux OS 1.3", ["Kompüterinə quraşdırmağa xoş gəldin",
                                     "Bir neçə addımda hazır olacaq"]).save(path(br, "welcome.png"))
    card(800, 450, "Dilux OS qurulur...", ["GNOME masaüstü, Firefox, terminal",
                                           "Dilux AI: Claude + lokal model",
                                           "Kiber alətlər: nmap, Wireshark, sqlmap..."]).save(path(br, "slide1.png"))
    card(800, 450, "Dilux AI", ["İnternet var: Claude ilə ağıllı cavablar",
                                "İnternet yox: lokal qwen2.5 modeli",
                                "\"Wi-Fi-ı aç\", \"diski yoxla\" kimi əmrlər"]).save(path(br, "slide2.png"))
    ply = os.path.join(OVERLAY, "usr/share/plymouth/themes/dilux")
    logo(220, ring=True, letter=False).save(path(ply, "ring.png"))
    logo(220, ring=False, letter=True).save(path(ply, "center.png"))
    text_png("Dilux OS", ImageFont.truetype(FB, 44), (255, 255, 255, 255)).save(path(ply, "title.png"))
    text_png("AI inteqrasiya olunmuş Linux əməliyyat sistemi", ImageFont.truetype(FR, 20),
             (180, 190, 230, 255)).save(path(ply, "subtitle.png"))
    print("branding OK")


if __name__ == "__main__":
    main()
