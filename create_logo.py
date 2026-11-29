import os
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

def create_professional_doctor_logo(out_dir="d:/Clinic/dr_arun_clinic/assets/icon"):
    os.makedirs(out_dir, exist_ok=True)
    
    # We render at 2048x2048 supersampled for ultra-crisp lines and smooth curves,
    # then downsample to 1024, 512, and 192.
    S = 2048
    scale = S / 1024.0

    # 1. Base image with gradient background
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    
    # Gradient: Premium Medical Deep Navy / Teal
    # Top: #0A2540 -> Middle: #005555 -> Bottom: #002228
    bg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bg_draw = ImageDraw.Draw(bg)
    
    c_top = (10, 37, 64)       # Deep medical navy
    c_mid = (0, 85, 85)        # Rich clinical teal
    c_bot = (0, 32, 40)        # Midnight cyan
    
    for y in range(S):
        ratio = y / S
        if ratio < 0.5:
            r2 = ratio * 2
            r = int(c_top[0] * (1 - r2) + c_mid[0] * r2)
            g = int(c_top[1] * (1 - r2) + c_mid[1] * r2)
            b = int(c_top[2] * (1 - r2) + c_mid[2] * r2)
        else:
            r2 = (ratio - 0.5) * 2
            r = int(c_mid[0] * (1 - r2) + c_bot[0] * r2)
            g = int(c_mid[1] * (1 - r2) + c_bot[1] * r2)
            b = int(c_mid[2] * (1 - r2) + c_bot[2] * r2)
        bg_draw.line([(0, y), (S, y)], fill=(r, g, b, 255))

    # Mask for iOS/Android rounded squircle
    pad = int(64 * scale)
    radius = int(220 * scale)
    rect = [pad, pad, S - pad, S - pad]
    mask = Image.new("L", (S, S), 0)
    mask_draw = ImageDraw.Draw(mask)
    mask_draw.rounded_rectangle(rect, radius=radius, fill=255)

    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    base.paste(bg, (0, 0), mask)
    b_draw = ImageDraw.Draw(base)

    # Outer border ring
    b_draw.rounded_rectangle(rect, radius=radius, outline=(0, 229, 255, 90), width=int(8 * scale))

    # 2. Medical Shield / Clinic Crest Background Aura
    cx = S // 2
    cy = int(480 * scale)

    # Soft glowing radial aura behind doctor
    aura = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    a_draw = ImageDraw.Draw(aura)
    a_draw.ellipse([cx - int(420 * scale), cy - int(380 * scale), cx + int(420 * scale), cy + int(460 * scale)], fill=(0, 229, 255, 30))
    a_draw.ellipse([cx - int(320 * scale), cy - int(300 * scale), cx + int(320 * scale), cy + int(340 * scale)], fill=(0, 168, 150, 45))
    aura = aura.filter(ImageFilter.GaussianBlur(int(40 * scale)))
    base = Image.alpha_composite(base, aura)
    b_draw = ImageDraw.Draw(base)

    # Circular Clinic Crest Ring
    crest_rad = int(370 * scale)
    b_draw.ellipse(
        [cx - crest_rad, cy - crest_rad, cx + crest_rad, cy + crest_rad],
        outline=(0, 229, 255, 120),
        width=int(6 * scale)
    )
    # Inner subtle dashed or secondary ring
    crest_in = int(350 * scale)
    b_draw.ellipse(
        [cx - crest_in, cy - crest_in, cx + crest_in, cy + crest_in],
        outline=(255, 255, 255, 50),
        width=int(2 * scale)
    )

    # 3. Medical Cross in Crest (Behind Doctor)
    cross_w = int(76 * scale)
    cross_h = int(240 * scale)
    cross_rad = int(20 * scale)
    cross_color = (0, 229, 255, 45) # Subtle glowing backdrop cross
    b_draw.rounded_rectangle([cx - cross_w // 2, cy - cross_h // 2 - int(40 * scale), cx + cross_w // 2, cy + cross_h // 2 - int(40 * scale)], radius=cross_rad, fill=cross_color)
    b_draw.rounded_rectangle([cx - cross_h // 2, cy - cross_w // 2 - int(40 * scale), cx + cross_h // 2, cy + cross_w // 2 - int(40 * scale)], radius=cross_rad, fill=cross_color)

    # 4. Professional Doctor Figure (Stylized Medical Silhouette with White Coat & Stethoscope)
    
    # Doctor Head / Face Silhouette
    head_r = int(120 * scale)
    head_cy = cy - int(175 * scale)
    
    # Subtle head shadow
    head_shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hs_draw = ImageDraw.Draw(head_shadow)
    hs_draw.ellipse([cx - head_r, head_cy - head_r + int(10 * scale), cx + head_r, head_cy + head_r + int(10 * scale)], fill=(0, 15, 25, 140))
    head_shadow = head_shadow.filter(ImageFilter.GaussianBlur(int(15 * scale)))
    base = Image.alpha_composite(base, head_shadow)
    b_draw = ImageDraw.Draw(base)

    # Doctor Head (Clean professional silhouette in soft warm pearl / white)
    b_draw.ellipse([cx - head_r, head_cy - head_r, cx + head_r, head_cy + head_r], fill=(245, 250, 255, 255))

    # Doctor Hair / Forehead Trim (Modern polished medical professional look)
    hair_poly = [
        (cx - head_r, head_cy - int(20 * scale)),
        (cx - int(100 * scale), head_cy - int(90 * scale)),
        (cx - int(50 * scale), head_cy - int(125 * scale)),
        (cx, head_cy - int(130 * scale)),
        (cx + int(60 * scale), head_cy - int(120 * scale)),
        (cx + int(105 * scale), head_cy - int(80 * scale)),
        (cx + head_r, head_cy - int(15 * scale)),
        (cx + int(85 * scale), head_cy - int(45 * scale)),
        (cx + int(40 * scale), head_cy - int(80 * scale)),
        (cx - int(40 * scale), head_cy - int(75 * scale)),
        (cx - int(85 * scale), head_cy - int(40 * scale)),
    ]
    b_draw.polygon(hair_poly, fill=(18, 45, 68, 255))

    # Neck
    neck_w = int(68 * scale)
    neck_top = head_cy + head_r - int(25 * scale)
    neck_bot = neck_top + int(70 * scale)
    b_draw.rectangle([cx - neck_w, neck_top, cx + neck_w, neck_bot], fill=(230, 240, 248, 255))

    # Inner Shirt & Medical Tie
    # Blue / Teal Silk Tie
    tie_top = neck_bot - int(10 * scale)
    tie_poly = [
        (cx - int(24 * scale), tie_top),
        (cx + int(24 * scale), tie_top),
        (cx + int(36 * scale), tie_top + int(160 * scale)),
        (cx, tie_top + int(210 * scale)),
        (cx - int(36 * scale), tie_top + int(160 * scale)),
    ]
    # Shirt collar background
    b_draw.polygon([
        (cx - int(90 * scale), neck_bot - int(10 * scale)),
        (cx + int(90 * scale), neck_bot - int(10 * scale)),
        (cx, neck_bot + int(120 * scale))
    ], fill=(220, 235, 245, 255))

    # Tie
    b_draw.polygon(tie_poly, fill=(0, 119, 182, 255))
    # Tie knot
    b_draw.polygon([
        (cx - int(26 * scale), tie_top),
        (cx + int(26 * scale), tie_top),
        (cx + int(20 * scale), tie_top + int(38 * scale)),
        (cx - int(20 * scale), tie_top + int(38 * scale)),
    ], fill=(0, 90, 140, 255))

    # Doctor White Lab Coat (Shoulders & Chest)
    coat_top = neck_bot + int(10 * scale)
    coat_bot = cy + int(310 * scale)
    shoulder_w = int(320 * scale)

    # Left & Right Coat Body
    coat_poly_left = [
        (cx - int(90 * scale), coat_top),
        (cx - shoulder_w, coat_top + int(140 * scale)),
        (cx - shoulder_w + int(20 * scale), coat_bot),
        (cx - int(45 * scale), coat_bot),
        (cx - int(45 * scale), coat_top + int(120 * scale)),
    ]
    coat_poly_right = [
        (cx + int(90 * scale), coat_top),
        (cx + shoulder_w, coat_top + int(140 * scale)),
        (cx + shoulder_w - int(20 * scale), coat_bot),
        (cx + int(45 * scale), coat_bot),
        (cx + int(45 * scale), coat_top + int(120 * scale)),
    ]

    # White coat drop shadow
    coat_shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    cs_draw = ImageDraw.Draw(coat_shadow)
    cs_draw.polygon(coat_poly_left, fill=(0, 10, 20, 130))
    cs_draw.polygon(coat_poly_right, fill=(0, 10, 20, 130))
    coat_shadow = coat_shadow.filter(ImageFilter.GaussianBlur(int(20 * scale)))
    base = Image.alpha_composite(base, coat_shadow)
    b_draw = ImageDraw.Draw(base)

    # Draw White Coat
    b_draw.polygon(coat_poly_left, fill=(255, 255, 255, 255))
    b_draw.polygon(coat_poly_right, fill=(250, 252, 255, 255))

    # Coat Lapels (Sharp modern V-cut collar)
    lapel_left = [
        (cx - int(90 * scale), coat_top),
        (cx - int(145 * scale), coat_top + int(85 * scale)),
        (cx - int(115 * scale), coat_top + int(105 * scale)),
        (cx - int(50 * scale), coat_top + int(220 * scale)),
        (cx - int(10 * scale), coat_top + int(130 * scale)),
    ]
    lapel_right = [
        (cx + int(90 * scale), coat_top),
        (cx + int(145 * scale), coat_top + int(85 * scale)),
        (cx + int(115 * scale), coat_top + int(105 * scale)),
        (cx + int(50 * scale), coat_top + int(220 * scale)),
        (cx + int(10 * scale), coat_top + int(130 * scale)),
    ]
    b_draw.polygon(lapel_left, fill=(240, 244, 248, 255), outline=(210, 222, 230, 255), width=int(3 * scale))
    b_draw.polygon(lapel_right, fill=(235, 240, 245, 255), outline=(210, 222, 230, 255), width=int(3 * scale))

    # Doctor Coat Pocket with Pens on Left Breast
    pocket_x = cx - int(210 * scale)
    pocket_y = coat_top + int(135 * scale)
    pocket_w = int(70 * scale)
    pocket_h = int(80 * scale)
    b_draw.rounded_rectangle([pocket_x, pocket_y, pocket_x + pocket_w, pocket_y + pocket_h], radius=int(8 * scale), outline=(200, 215, 225, 255), width=int(3 * scale))
    # Two medical pens in pocket
    b_draw.line([(pocket_x + int(20 * scale), pocket_y - int(16 * scale)), (pocket_x + int(20 * scale), pocket_y + int(25 * scale))], fill=(0, 119, 182, 255), width=int(6 * scale))
    b_draw.line([(pocket_x + int(45 * scale), pocket_y - int(20 * scale)), (pocket_x + int(45 * scale), pocket_y + int(25 * scale))], fill=(255, 90, 95, 255), width=int(6 * scale))

    # 5. Stethoscope Worn Professionally Around Doctor's Neck
    steth_color = (0, 229, 255, 255) # Luminous clinical aqua
    steth_w = int(14 * scale)

    # Binaural metallic tubes draped around neck
    # Left loop down
    steth_pts_left = [
        (cx - int(85 * scale), neck_top + int(30 * scale)),
        (cx - int(135 * scale), coat_top + int(30 * scale)),
        (cx - int(155 * scale), coat_top + int(110 * scale)),
        (cx - int(120 * scale), coat_top + int(210 * scale)),
        (cx - int(50 * scale), coat_top + int(270 * scale)),
        (cx + int(20 * scale), coat_top + int(275 * scale)),
    ]
    # Right loop down
    steth_pts_right = [
        (cx + int(85 * scale), neck_top + int(30 * scale)),
        (cx + int(135 * scale), coat_top + int(30 * scale)),
        (cx + int(150 * scale), coat_top + int(115 * scale)),
        (cx + int(105 * scale), coat_top + int(195 * scale)),
        (cx + int(40 * scale), coat_top + int(240 * scale)),
        (cx + int(20 * scale), coat_top + int(275 * scale)),
    ]

    # Draw tubing
    b_draw.line(steth_pts_left, fill=steth_color, width=steth_w, joint="round")
    b_draw.line(steth_pts_right, fill=steth_color, width=steth_w, joint="round")

    # Metallic earpiece tips at neck
    b_draw.ellipse([cx - int(92 * scale), neck_top + int(23 * scale), cx - int(78 * scale), neck_top + int(37 * scale)], fill=(220, 230, 240, 255))
    b_draw.ellipse([cx + int(78 * scale), neck_top + int(23 * scale), cx + int(92 * scale), neck_top + int(37 * scale)], fill=(220, 230, 240, 255))

    # Stethoscope Chest Piece / Diaphragm (Prominent and iconic)
    bell_cx = cx + int(20 * scale)
    bell_cy = coat_top + int(275 * scale)
    bell_r = int(48 * scale)

    # Diaphragm outer rim (Platinum Chrome)
    b_draw.ellipse([bell_cx - bell_r, bell_cy - bell_r, bell_cx + bell_r, bell_cy + bell_r], fill=(235, 245, 255, 255), outline=steth_color, width=int(8 * scale))
    # Diaphragm inner core (Medical Cyan with Red/White Cross)
    b_draw.ellipse([bell_cx - int(32 * scale), bell_cy - int(32 * scale), bell_cx + int(32 * scale), bell_cy + int(32 * scale)], fill=(0, 168, 150, 255))
    
    # Tiny white cross inside stethoscope bell
    tc_w = int(8 * scale)
    tc_l = int(32 * scale)
    b_draw.rectangle([bell_cx - tc_w // 2, bell_cy - tc_l // 2, bell_cx + tc_w // 2, bell_cy + tc_l // 2], fill=(255, 255, 255, 255))
    b_draw.rectangle([bell_cx - tc_l // 2, bell_cy - tc_w // 2, bell_cx + tc_l // 2, bell_cy + tc_w // 2], fill=(255, 255, 255, 255))

    # 6. Glowing Heartbeat ECG Line across the bottom of the crest
    ecg_y = cy + int(330 * scale)
    ecg_pts = [
        (cx - int(320 * scale), ecg_y),
        (cx - int(160 * scale), ecg_y),
        (cx - int(120 * scale), ecg_y - int(45 * scale)),
        (cx - int(80 * scale), ecg_y + int(55 * scale)),
        (cx - int(30 * scale), ecg_y - int(75 * scale)),
        (cx + int(20 * scale), ecg_y + int(40 * scale)),
        (cx + int(60 * scale), ecg_y),
        (cx + int(320 * scale), ecg_y),
    ]
    b_draw.line(ecg_pts, fill=(0, 229, 255, 210), width=int(10 * scale), joint="round")
    b_draw.ellipse([cx - int(325 * scale), ecg_y - int(8 * scale), cx - int(310 * scale), ecg_y + int(8 * scale)], fill=(0, 229, 255, 255))
    b_draw.ellipse([cx + int(310 * scale), ecg_y - int(8 * scale), cx + int(325 * scale), ecg_y + int(8 * scale)], fill=(0, 229, 255, 255))

    # 7. Typography Branding (Professional Clinic Plate)
    font_large = None
    font_mid = None
    font_small = None
    
    font_candidates_large = [
        "C:/Windows/Fonts/segoeuib.ttf",
        "C:/Windows/Fonts/arialbd.ttf",
        "C:/Windows/Fonts/calibrib.ttf",
        "C:/Windows/Fonts/segoeui.ttf",
    ]
    font_candidates_small = [
        "C:/Windows/Fonts/segoeui.ttf",
        "C:/Windows/Fonts/arial.ttf",
        "C:/Windows/Fonts/calibri.ttf",
    ]
    for p in font_candidates_large:
        if os.path.exists(p):
            font_large = ImageFont.truetype(p, int(96 * scale))
            font_mid = ImageFont.truetype(p, int(48 * scale))
            break
    for p in font_candidates_small:
        if os.path.exists(p):
            font_small = ImageFont.truetype(p, int(38 * scale))
            break

    if not font_large:
        font_large = ImageFont.load_default()
        font_mid = ImageFont.load_default()
        font_small = ImageFont.load_default()

    t_main = "DR. ARUN'S CLINIC"
    t_sub = "HEALTHCARE & PHARMACY"
    t_badge = "ESTD • MEDICAL CARE"

    # Elegant plaque / pill behind title
    bbox = b_draw.textbbox((0, 0), t_main, font=font_large)
    t_w = bbox[2] - bbox[0]
    t_x = cx - t_w // 2
    t_y = S - int(390 * scale)

    # Dark frosted glass pill for title
    pill_w = t_w + int(120 * scale)
    pill_h = int(140 * scale)
    pill_rect = [cx - pill_w // 2, t_y - int(20 * scale), cx + pill_w // 2, t_y + pill_h - int(20 * scale)]
    
    # Shadow for pill
    pill_shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ps_draw = ImageDraw.Draw(pill_shadow)
    ps_draw.rounded_rectangle(pill_rect, radius=int(40 * scale), fill=(0, 10, 20, 150))
    pill_shadow = pill_shadow.filter(ImageFilter.GaussianBlur(int(20 * scale)))
    base = Image.alpha_composite(base, pill_shadow)
    b_draw = ImageDraw.Draw(base)

    # Pill container with golden / teal border
    b_draw.rounded_rectangle(pill_rect, radius=int(40 * scale), fill=(4, 25, 42, 235), outline=(0, 229, 255, 140), width=int(4 * scale))

    # Title text
    b_draw.text((t_x, t_y), t_main, fill=(255, 255, 255, 255), font=font_large)

    # Subtitle pill
    s_bbox = b_draw.textbbox((0, 0), t_sub, font=font_small)
    s_w = s_bbox[2] - s_bbox[0]
    s_x = cx - s_w // 2
    s_y = t_y + int(155 * scale)

    b_draw.text((s_x, s_y), t_sub, fill=(0, 229, 255, 255), font=font_small)

    # Tiny decorative stars / medical crosses flanking the subtitle
    star_l = s_x - int(45 * scale)
    star_r = s_x + s_w + int(35 * scale)
    star_y = s_y + int(18 * scale)
    b_draw.line([(star_l - int(12 * scale), star_y), (star_l + int(12 * scale), star_y)], fill=(255, 215, 0, 220), width=int(4 * scale))
    b_draw.line([(star_l, star_y - int(12 * scale)), (star_l, star_y + int(12 * scale))], fill=(255, 215, 0, 220), width=int(4 * scale))
    b_draw.line([(star_r - int(12 * scale), star_y), (star_r + int(12 * scale), star_y)], fill=(255, 215, 0, 220), width=int(4 * scale))
    b_draw.line([(star_r, star_y - int(12 * scale)), (star_r, star_y + int(12 * scale))], fill=(255, 215, 0, 220), width=int(4 * scale))

    # Downsample with high-grade Lanczos resampling for pristine anti-aliasing
    # 1024x1024 (Master Icon)
    p1024 = os.path.join(out_dir, "app_logo.png")
    icon_1024 = base.resize((1024, 1024), Image.Resampling.LANCZOS)
    icon_1024.save(p1024, "PNG")
    print(f"Saved Master App Logo: {p1024}")

    # 512x512
    p512 = os.path.join(out_dir, "app_logo_512.png")
    icon_512 = base.resize((512, 512), Image.Resampling.LANCZOS)
    icon_512.save(p512, "PNG")
    print(f"Saved: {p512}")

    # 192x192
    p192 = os.path.join(out_dir, "app_logo_192.png")
    icon_192 = base.resize((192, 192), Image.Resampling.LANCZOS)
    icon_192.save(p192, "PNG")
    print(f"Saved: {p192}")

    # 8. Create matching scalable SVG
    svg_path = os.path.join(out_dir, "app_logo.svg")
    svg_content = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>
    <linearGradient id="bgNavyGrad" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#0A2540"/>
      <stop offset="45%" stop-color="#005555"/>
      <stop offset="100%" stop-color="#002228"/>
    </linearGradient>
    <linearGradient id="cyanLumin" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#00E5FF"/>
      <stop offset="100%" stop-color="#00A896"/>
    </linearGradient>
    <linearGradient id="tieGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#0077B6"/>
      <stop offset="100%" stop-color="#023E8A"/>
    </linearGradient>
    <linearGradient id="coatGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="100%" stop-color="#EBF1F5"/>
    </linearGradient>
    <filter id="elevatedShadow" x="-10%" y="-10%" width="120%" height="120%">
      <feDropShadow dx="0" dy="16" stdDeviation="18" flood-color="#000000" flood-opacity="0.45"/>
    </filter>
  </defs>

  <!-- App Rounded Squircle Background -->
  <rect x="32" y="32" width="960" height="960" rx="220" fill="url(#bgNavyGrad)"/>
  <rect x="32" y="32" width="960" height="960" rx="220" fill="none" stroke="#00E5FF" stroke-width="4" stroke-opacity="0.35"/>

  <!-- Radial Glow Behind Doctor -->
  <ellipse cx="512" cy="480" rx="360" ry="320" fill="#00E5FF" fill-opacity="0.12"/>
  <ellipse cx="512" cy="480" rx="260" ry="240" fill="#00A896" fill-opacity="0.16"/>

  <!-- Circular Clinic Crest Frame -->
  <circle cx="512" cy="480" r="370" fill="none" stroke="#00E5FF" stroke-width="6" stroke-opacity="0.45"/>
  <circle cx="512" cy="480" r="350" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-opacity="0.25"/>

  <!-- Background Medical Cross -->
  <rect x="474" y="340" width="76" height="240" rx="20" fill="#00E5FF" fill-opacity="0.25"/>
  <rect x="392" y="422" width="240" height="76" rx="20" fill="#00E5FF" fill-opacity="0.25"/>

  <!-- Doctor Silhouette -->
  <g filter="url(#elevatedShadow)">
    <!-- Doctor Head -->
    <circle cx="512" cy="305" r="120" fill="#F8FAFC"/>
    <!-- Doctor Professional Haircut -->
    <path d="M 392 285 Q 412 215, 462 180 Q 512 175, 572 185 Q 617 225, 632 290 Q 597 260, 552 225 Q 472 230, 427 265 Z" fill="#122D44"/>

    <!-- Neck -->
    <rect x="444" y="390" width="136" height="70" fill="#E2E8F0"/>
    
    <!-- Shirt Collar (V-shape) -->
    <polygon points="422,460 602,460 512,530" fill="#CFE2F3"/>

    <!-- Silk Blue Tie -->
    <polygon points="488,460 536,460 548,620 512,670 476,620" fill="url(#tieGrad)"/>
    <polygon points="486,460 538,460 532,498 492,498" fill="#023E8A"/>

    <!-- Doctor White Lab Coat Body -->
    <polygon points="422,470 192,610 212,790 467,790 467,590" fill="url(#coatGrad)"/>
    <polygon points="602,470 832,610 812,790 557,790 557,590" fill="url(#coatGrad)"/>

    <!-- Lapels -->
    <polygon points="422,470 367,555 397,575 462,690 502,600" fill="#F1F5F9" stroke="#CBD5E1" stroke-width="3"/>
    <polygon points="602,470 657,555 627,575 562,690 522,600" fill="#E2E8F0" stroke="#CBD5E1" stroke-width="3"/>

    <!-- Pocket with Medical Pens -->
    <rect x="302" y="605" width="70" height="80" rx="8" fill="none" stroke="#CBD5E1" stroke-width="3"/>
    <line x1="322" y1="589" x2="322" y2="630" stroke="#0077B6" stroke-width="6" stroke-linecap="round"/>
    <line x1="347" y1="585" x2="347" y2="630" stroke="#E63946" stroke-width="6" stroke-linecap="round"/>
  </g>

  <!-- Stethoscope (Professional Clinical Loop) -->
  <g filter="url(#elevatedShadow)">
    <path d="M 427 420 Q 377 490, 357 570 Q 392 670, 462 735 Q 502 755, 532 755" 
          fill="none" stroke="url(#cyanLumin)" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 597 420 Q 647 490, 662 575 Q 617 655, 552 700 Q 532 745, 532 755" 
          fill="none" stroke="url(#cyanLumin)" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>
    
    <!-- Metallic Earpieces -->
    <circle cx="427" cy="420" r="7" fill="#E2E8F0"/>
    <circle cx="597" cy="420" r="7" fill="#E2E8F0"/>

    <!-- Stethoscope Diaphragm (Chest Piece) -->
    <circle cx="532" cy="755" r="48" fill="#F8FAFC" stroke="url(#cyanLumin)" stroke-width="8"/>
    <circle cx="532" cy="755" r="32" fill="#00A896"/>
    <!-- Medical cross inside diaphragm -->
    <rect x="528" y="739" width="8" height="32" rx="2" fill="#FFFFFF"/>
    <rect x="516" y="751" width="32" height="8" rx="2" fill="#FFFFFF"/>
  </g>

  <!-- Vital Life Pulse ECG Line -->
  <path d="M 192 810 L 352 810 L 392 765 L 432 865 L 482 735 L 532 850 L 572 810 L 832 810" 
        fill="none" stroke="#00E5FF" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="192" cy="810" r="6" fill="#00E5FF"/>
  <circle cx="832" cy="810" r="6" fill="#00E5FF"/>

  <!-- Brand Typography Plaque -->
  <g filter="url(#elevatedShadow)">
    <rect x="182" y="855" width="660" height="110" rx="36" fill="#04192A" fill-opacity="0.94" stroke="#00E5FF" stroke-width="3"/>
    <text x="512" y="915" font-family="system-ui, -apple-system, Segoe UI, Roboto, Helvetica, sans-serif" font-size="44" font-weight="900" fill="#FFFFFF" text-anchor="middle" letter-spacing="3">DR. ARUN'S CLINIC</text>
    <text x="512" y="948" font-family="system-ui, -apple-system, Segoe UI, Roboto, Helvetica, sans-serif" font-size="18" font-weight="700" fill="#00E5FF" text-anchor="middle" letter-spacing="4">★ HEALTHCARE &amp; PHARMACY ★</text>
  </g>
</svg>
'''
    with open(svg_path, "w", encoding="utf-8") as f:
        f.write(svg_content)
    print(f"Saved Vector SVG App Logo: {svg_path}")

if __name__ == "__main__":
    create_professional_doctor_logo()
