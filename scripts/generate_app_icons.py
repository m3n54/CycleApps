import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

REPO_ROOT = Path(__file__).resolve().parent.parent


def _create_gradient_canvas(canvas_size: int) -> Image.Image:
    """Create the Royal Amethyst Violet -> Hot Strawberry Rose backdrop once."""
    buf = bytearray(canvas_size * canvas_size * 4)
    inv_size = 1.0 / canvas_size
    cx_flare = canvas_size * 0.3
    cy_flare = canvas_size * 0.25
    offset = 0
    for y in range(canvas_size):
        v = y * inv_size
        dy = (y - cy_flare) * inv_size
        dy2 = dy * dy
        v_term = v * 0.7
        for x in range(canvas_size):
            u = x * inv_size
            t = u * 0.6 + v_term
            if t < 0.0:
                t = 0.0
            elif t > 1.0:
                t = 1.0

            dx = (x - cx_flare) * inv_size
            dist = math.sqrt(dx * dx + dy2)
            flare = (1.0 - dist * 1.3) * 0.25
            if flare < 0.0:
                flare = 0.0

            one_m_t = 1.0 - t
            r = int(109 * one_m_t + 244 * t + flare * 255)
            g = int(40 * one_m_t + 63 * t + flare * 200)
            b = int(217 * one_m_t + 94 * t + flare * 240)
            buf[offset] = 255 if r > 255 else (0 if r < 0 else r)
            buf[offset + 1] = 255 if g > 255 else (0 if g < 0 else g)
            buf[offset + 2] = 255 if b > 255 else (0 if b < 0 else b)
            buf[offset + 3] = 255
            offset += 4

    return Image.frombytes("RGBA", (canvas_size, canvas_size), bytes(buf))


def _draw_ribbon(draw_ctx, pts, color_start, color_end, alpha_mult=1.0):
    n = len(pts)
    if n < 2:
        return
    for i in range(n - 1):
        t = i / (n - 1)
        r = int(color_start[0] * (1 - t) + color_end[0] * t)
        g = int(color_start[1] * (1 - t) + color_end[1] * t)
        b = int(color_start[2] * (1 - t) + color_end[2] * t)
        a = int(255 * alpha_mult)
        col = (r, g, b, a)

        x1, y1, w1 = pts[i]
        x2, y2, w2 = pts[i + 1]
        draw_ctx.line([(x1, y1), (x2, y2)], fill=col, width=max(1, int((w1 + w2) / 2)))
        draw_ctx.ellipse([x1 - w1 / 2, y1 - w1 / 2, x1 + w1 / 2, y1 + w1 / 2], fill=col)

    # Cap the final endpoint smoothly so no flat cut appears
    xn, yn, wn = pts[-1]
    end_col = (
        int(color_end[0]),
        int(color_end[1]),
        int(color_end[2]),
        int(255 * alpha_mult),
    )
    draw_ctx.ellipse([xn - wn / 2, yn - wn / 2, xn + wn / 2, yn + wn / 2], fill=end_col)


def _create_emblem_layers(
    canvas_size: int,
    scale: int,
    emblem_scale: float = 1.0,
    monochrome: bool = False,
) -> Image.Image:
    """Render the Twin Ribbon Heart & Moon emblem onto a transparent canvas."""
    cx = canvas_size / 2.0
    cy = canvas_size / 2.0 + (10 * scale * emblem_scale)
    s = canvas_size * 0.36 * emblem_scale

    pts_left = []
    steps = 120
    for i in range(steps + 1):
        t = i / steps
        p0 = (cx, cy + s * 0.95)
        p1 = (cx - s * 1.3, cy + s * 0.45)
        p2 = (cx - s * 1.25, cy - s * 1.05)
        p3 = (cx - s * 0.05, cy - s * 0.45)
        omt = 1 - t
        x = omt**3 * p0[0] + 3 * omt**2 * t * p1[0] + 3 * omt * t**2 * p2[0] + t**3 * p3[0]
        y = omt**3 * p0[1] + 3 * omt**2 * t * p1[1] + 3 * omt * t**2 * p2[1] + t**3 * p3[1]
        w = (math.sin(t * math.pi) * 0.65 + 0.35) * (42 * scale * emblem_scale)
        pts_left.append((x, y, w))

    pts_right = []
    for i in range(steps + 1):
        t = i / steps
        p0 = (cx, cy + s * 0.95)
        p1 = (cx + s * 1.3, cy + s * 0.35)
        p2 = (cx + s * 1.2, cy - s * 1.05)
        p3 = (cx, cy - s * 0.35)
        omt = 1 - t
        x = omt**3 * p0[0] + 3 * omt**2 * t * p1[0] + 3 * omt * t**2 * p2[0] + t**3 * p3[0]
        y = omt**3 * p0[1] + 3 * omt**2 * t * p1[1] + 3 * omt * t**2 * p2[1] + t**3 * p3[1]
        w = (math.sin(t * math.pi) * 0.65 + 0.35) * (38 * scale * emblem_scale)
        pts_right.append((x, y, w))

    pts_moon = []
    moon_steps = 80
    for i in range(moon_steps + 1):
        t = i / moon_steps
        p0 = (cx - s * 0.35, cy + s * 0.5)
        p1 = (cx - s * 0.85, cy + s * 0.05)
        p2 = (cx - s * 0.65, cy - s * 0.65)
        p3 = (cx - s * 0.08, cy - s * 0.25)
        omt = 1 - t
        x = omt**3 * p0[0] + 3 * omt**2 * t * p1[0] + 3 * omt * t**2 * p2[0] + t**3 * p3[0]
        y = omt**3 * p0[1] + 3 * omt**2 * t * p1[1] + 3 * omt * t**2 * p2[1] + t**3 * p3[1]
        w = (math.sin(t * math.pi) * 0.75 + 0.25) * (26 * scale * emblem_scale)
        pts_moon.append((x, y, w))

    layer = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))

    if monochrome:
        mono_draw = ImageDraw.Draw(layer)
        _draw_ribbon(mono_draw, pts_right, (255, 255, 255), (255, 255, 255), alpha_mult=0.82)
        _draw_ribbon(mono_draw, pts_left, (255, 255, 255), (255, 255, 255), alpha_mult=1.0)
        _draw_ribbon(mono_draw, pts_moon, (255, 255, 255), (255, 255, 255), alpha_mult=0.9)
        px = cx + (s * 0.08)
        py = cy - (s * 0.05)
        pr = 22 * scale * emblem_scale
        mono_draw.ellipse([px - pr, py - pr, px + pr, py + pr], fill=(255, 255, 255, 255))
        return layer

    # Soft drop shadow
    shadow_layer = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow_layer)
    _draw_ribbon(shadow_draw, pts_left, (0, 0, 0), (0, 0, 0), alpha_mult=0.45)
    _draw_ribbon(shadow_draw, pts_right, (0, 0, 0), (0, 0, 0), alpha_mult=0.45)
    _draw_ribbon(shadow_draw, pts_moon, (0, 0, 0), (0, 0, 0), alpha_mult=0.35)
    shadow_layer = shadow_layer.filter(
        ImageFilter.GaussianBlur(radius=max(1, int(18 * scale * emblem_scale)))
    )

    r2_layer = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    r2_draw = ImageDraw.Draw(r2_layer)
    _draw_ribbon(r2_draw, pts_right, (255, 235, 240), (255, 175, 189), alpha_mult=0.92)

    r1_layer = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    r1_draw = ImageDraw.Draw(r1_layer)
    _draw_ribbon(r1_draw, pts_left, (255, 255, 255), (255, 240, 248), alpha_mult=0.98)
    _draw_ribbon(r1_draw, pts_moon, (255, 255, 255), (254, 215, 226), alpha_mult=0.95)

    pearl_layer = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    pearl_draw = ImageDraw.Draw(pearl_layer)
    px = cx + (s * 0.08)
    py = cy - (s * 0.05)
    pr = 22 * scale * emblem_scale
    for r_i in range(int(pr * 2.8), int(pr * 0.8), -1):
        alpha = int(90 * (1.0 - (r_i - pr * 0.8) / (pr * 2.0)))
        pearl_draw.ellipse([px - r_i, py - r_i, px + r_i, py + r_i], fill=(255, 245, 220, alpha))
    pearl_draw.ellipse([px - pr, py - pr, px + pr, py + pr], fill=(255, 255, 255, 255))

    layer.alpha_composite(shadow_layer, (0, int(10 * scale * emblem_scale)))
    layer.alpha_composite(r2_layer)
    layer.alpha_composite(r1_layer)
    layer.alpha_composite(pearl_layer)
    return layer


def _compose_icon(
    grad: Image.Image,
    emblem: Image.Image,
    size: int,
    scale: int,
    shape: str,
) -> Image.Image:
    """Compose gradient + mask + border + emblem. shape in {'squircle', 'round', 'full'}."""
    canvas_size = size * scale
    if shape == "full":
        bg = grad.copy()
    else:
        mask = Image.new("L", (canvas_size, canvas_size), 0)
        draw_mask = ImageDraw.Draw(mask)
        margin = int(24 * scale)
        bbox = [margin, margin, canvas_size - margin, canvas_size - margin]
        if shape == "round":
            draw_mask.ellipse(bbox, fill=255)
        else:
            draw_mask.rounded_rectangle(bbox, radius=int(220 * scale), fill=255)

        bg = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
        bg.paste(grad, (0, 0), mask)

        border_draw = ImageDraw.Draw(bg)
        border_color = (255, 255, 255, 65)
        if shape == "round":
            border_draw.ellipse(bbox, outline=border_color, width=int(5 * scale))
        else:
            border_draw.rounded_rectangle(
                bbox, radius=int(220 * scale), outline=border_color, width=int(5 * scale)
            )

    bg.alpha_composite(emblem)
    return bg.resize((size, size), Image.Resampling.LANCZOS)


def generate_all():
    size = 1024
    scale = 2
    canvas_size = size * scale

    print("Generating master 1024x1024 app icons (Konsep B: Twin Ribbon Heart & Moon)...")
    grad_full = _create_gradient_canvas(canvas_size)
    emblem_standard = _create_emblem_layers(canvas_size, scale, emblem_scale=1.0)
    # Safe-zone scaled emblem (66% safe circle inside 108dp adaptive icon)
    emblem_adaptive = _create_emblem_layers(canvas_size, scale, emblem_scale=0.66)
    emblem_monochrome = _create_emblem_layers(
        canvas_size, scale, emblem_scale=0.66, monochrome=True
    )

    icon_squircle = _compose_icon(grad_full, emblem_standard, size, scale, shape="squircle")
    icon_round = _compose_icon(grad_full, emblem_standard, size, scale, shape="round")
    icon_maskable = _compose_icon(grad_full, emblem_adaptive, size, scale, shape="full")
    bg_adaptive = grad_full.resize((size, size), Image.Resampling.LANCZOS)
    fg_adaptive = emblem_adaptive.resize((size, size), Image.Resampling.LANCZOS)
    mono_adaptive = emblem_monochrome.resize((size, size), Image.Resampling.LANCZOS)

    assets_dir = REPO_ROOT / "assets" / "images"
    assets_dir.mkdir(parents=True, exist_ok=True)
    icon_squircle.save(assets_dir / "app_icon.png")
    icon_round.save(assets_dir / "app_icon_round.png")
    print(f"Saved {assets_dir / 'app_icon.png'} & app_icon_round.png")

    # Android Mipmaps (legacy + adaptive 108dp layers)
    mipmap_targets = [
        ("mipmap-mdpi", 48, 108),
        ("mipmap-hdpi", 72, 162),
        ("mipmap-xhdpi", 96, 216),
        ("mipmap-xxhdpi", 144, 324),
        ("mipmap-xxxhdpi", 192, 432),
    ]

    base_res_dir = REPO_ROOT / "android" / "app" / "src" / "main" / "res"
    for folder, legacy_px, adaptive_px in mipmap_targets:
        out_dir = base_res_dir / folder
        out_dir.mkdir(parents=True, exist_ok=True)

        icon_squircle.resize((legacy_px, legacy_px), Image.Resampling.LANCZOS).save(
            out_dir / "ic_launcher.png"
        )
        icon_round.resize((legacy_px, legacy_px), Image.Resampling.LANCZOS).save(
            out_dir / "ic_launcher_round.png"
        )
        bg_adaptive.resize((adaptive_px, adaptive_px), Image.Resampling.LANCZOS).save(
            out_dir / "ic_launcher_background.png"
        )
        fg_adaptive.resize((adaptive_px, adaptive_px), Image.Resampling.LANCZOS).save(
            out_dir / "ic_launcher_foreground.png"
        )
        mono_adaptive.resize((adaptive_px, adaptive_px), Image.Resampling.LANCZOS).save(
            out_dir / "ic_launcher_monochrome.png"
        )
        print(
            f"Generated {folder}: legacy {legacy_px}px + adaptive {adaptive_px}px layers"
        )

    # Web / PWA branded favicon & icons (replacing default Flutter logo)
    web_dir = REPO_ROOT / "web"
    web_icons_dir = web_dir / "icons"
    web_icons_dir.mkdir(parents=True, exist_ok=True)

    icon_squircle.resize((64, 64), Image.Resampling.LANCZOS).save(web_dir / "favicon.png")
    icon_squircle.resize((192, 192), Image.Resampling.LANCZOS).save(
        web_icons_dir / "Icon-192.png"
    )
    icon_squircle.resize((512, 512), Image.Resampling.LANCZOS).save(
        web_icons_dir / "Icon-512.png"
    )
    icon_maskable.resize((192, 192), Image.Resampling.LANCZOS).save(
        web_icons_dir / "Icon-maskable-192.png"
    )
    icon_maskable.resize((512, 512), Image.Resampling.LANCZOS).save(
        web_icons_dir / "Icon-maskable-512.png"
    )
    print("Generated branded web/favicon.png & web/icons/Icon-{192,512} + maskable icons")

    print("All app icons successfully generated!")


if __name__ == "__main__":
    generate_all()
