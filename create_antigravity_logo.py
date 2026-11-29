import math
from PIL import Image, ImageDraw, ImageFilter

def create_antigravity_clinic_logo(size=1024):
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    center = size // 2

    # Draw rounded rectangle base with cosmic gradient
    # Antigravity Dark Cosmic Gradient: #08182B to #020B14
    for y in range(size):
        interp = y / size
        r = int(8 * (1 - interp) + 2 * interp)
        g = int(24 * (1 - interp) + 11 * interp)
        b = int(43 * (1 - interp) + 20 * interp)
        draw.line([(0, y), (size, y)], fill=(r, g, b, 255))

    # Mask with rounded corner
    mask = Image.new('L', (size, size), 0)
    mask_draw = ImageDraw.Draw(mask)
    corner_radius = int(size * 0.22)
    mask_draw.rounded_rectangle([0, 0, size, size], radius=corner_radius, fill=255)
    img.putalpha(mask)

    overlay = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    overlay_draw = ImageDraw.Draw(overlay)

    # 1. Subtle radial ambient glow
    glow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow)
    glow_draw.ellipse([center - int(size * 0.35), center - int(size * 0.35),
                       center + int(size * 0.35), center + int(size * 0.35)],
                      fill=(0, 229, 255, 75))
    glow = glow.filter(ImageFilter.GaussianBlur(int(size * 0.12)))
    img = Image.alpha_composite(img, glow)

    # 2. Glowing Antigravity Orbit Ring
    orbit = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    orbit_draw = ImageDraw.Draw(orbit)
    orbit_box = [center - int(size * 0.40), center - int(size * 0.22),
                 center + int(size * 0.40), center + int(size * 0.22)]
    orbit_draw.ellipse(orbit_box, outline=(0, 240, 255, 230), width=int(size * 0.024))
    orbit = orbit.rotate(-22, center=(center, center), resample=Image.BICUBIC)
    img = Image.alpha_composite(img, orbit)

    # 3. Hexagonal Diamond Shield
    shield_pts = [
        (center, int(size * 0.18)),
        (center + int(size * 0.26), int(size * 0.32)),
        (center + int(size * 0.26), int(size * 0.66)),
        (center, int(size * 0.84)),
        (center - int(size * 0.26), int(size * 0.66)),
        (center - int(size * 0.26), int(size * 0.32)),
    ]
    overlay_draw.polygon(shield_pts, fill=(13, 71, 161, 80), outline=(0, 240, 255, 220), width=int(size * 0.016))

    # 4. Central Staff & Caduceus Wings
    # Wings
    overlay_draw.ellipse([center - int(size * 0.22), center - int(size * 0.22),
                          center, center - int(size * 0.08)], fill=(225, 245, 254, 230))
    overlay_draw.ellipse([center, center - int(size * 0.22),
                          center + int(size * 0.22), center - int(size * 0.08)], fill=(225, 245, 254, 230))

    # Staff
    overlay_draw.line([(center, int(size * 0.25)), (center, int(size * 0.76))],
                      fill=(255, 255, 255, 255), width=int(size * 0.034))
    # Top Orb
    overlay_draw.ellipse([center - int(size * 0.045), int(size * 0.22),
                          center + int(size * 0.045), int(size * 0.31)], fill=(255, 213, 79, 255))

    # Red Cross Emblem
    cross_w = int(size * 0.05)
    cross_len = int(size * 0.16)
    c_y = int(size * 0.64)
    overlay_draw.rounded_rectangle([center - cross_w // 2, c_y - cross_len // 2,
                                    center + cross_w // 2, c_y + cross_len // 2], radius=4, fill=(255, 82, 82, 255))
    overlay_draw.rounded_rectangle([center - cross_len // 2, c_y - cross_w // 2,
                                    center + cross_len // 2, c_y + cross_w // 2], radius=4, fill=(255, 82, 82, 255))

    img = Image.alpha_composite(img, overlay)
    return img

if __name__ == '__main__':
    logo1024 = create_antigravity_clinic_logo(1024)
    logo1024.save('d:/Clinic/dr_arun_clinic/assets/icon/app_logo.png')
    logo1024.resize((192, 192), Image.LANCZOS).save('d:/Clinic/dr_arun_clinic/web/icons/Icon-192.png')
    logo1024.resize((512, 512), Image.LANCZOS).save('d:/Clinic/dr_arun_clinic/web/icons/Icon-512.png')
    logo1024.resize((64, 64), Image.LANCZOS).save('d:/Clinic/dr_arun_clinic/web/favicon.png')
    print('Antigravity style icons generated successfully!')
