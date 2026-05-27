from PIL import Image, ImageDraw

S = 4  # supersample factor
SIZE = 1024 * S


def rounded_rect(draw, box, radius, fill):
    draw.rounded_rectangle(box, radius=radius, fill=fill)


def draw_glyph(draw, cx, cy, scale, color):
    """Compress symbol: two arrows pointing toward a center bar."""
    w = int(70 * scale)          # stem half-width
    bar_h = int(34 * scale)
    bar_half = int(210 * scale)
    gap = int(18 * scale)        # gap between bar and arrow tips

    # center bar
    rounded_rect(
        draw,
        [cx - bar_half, cy - bar_h, cx + bar_half, cy + bar_h],
        radius=bar_h,
        fill=color,
    )

    head_half = int(150 * scale)
    head_h = int(150 * scale)
    stem_len = int(190 * scale)

    # top arrow (points DOWN toward bar)
    tip_y = cy - bar_h - gap
    base_y = tip_y - head_h
    draw.polygon(
        [(cx - head_half, base_y), (cx + head_half, base_y), (cx, tip_y)],
        fill=color,
    )
    rounded_rect(
        draw,
        [cx - w, base_y - stem_len, cx + w, base_y + int(6 * scale)],
        radius=w,
        fill=color,
    )

    # bottom arrow (points UP toward bar)
    tip_y2 = cy + bar_h + gap
    base_y2 = tip_y2 + head_h
    draw.polygon(
        [(cx - head_half, base_y2), (cx + head_half, base_y2), (cx, tip_y2)],
        fill=color,
    )
    rounded_rect(
        draw,
        [cx - w, base_y2 - int(6 * scale), cx + w, base_y2 + stem_len],
        radius=w,
        fill=color,
    )


def gradient_bg(size, top, bottom):
    base = Image.new("RGB", (size, size), top)
    top_r, top_g, top_b = top
    bot_r, bot_g, bot_b = bottom
    px = base.load()
    for y in range(size):
        t = y / (size - 1)
        r = int(top_r + (bot_r - top_r) * t)
        g = int(top_g + (bot_g - top_g) * t)
        b = int(top_b + (bot_b - top_b) * t)
        for x in range(size):
            px[x, y] = (r, g, b)
    return base


WHITE = (255, 255, 255, 255)
TOP = (92, 107, 192)     # #5C6BC0
BOTTOM = (57, 73, 171)   # #3949AB

# ---- Legacy / full icon: gradient rounded square + white glyph ----
bg = gradient_bg(SIZE, TOP, BOTTOM).convert("RGBA")
glyph = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
gd = ImageDraw.Draw(glyph)
draw_glyph(gd, SIZE // 2, SIZE // 2, S, WHITE)
icon = Image.alpha_composite(bg, glyph)

# rounded mask
mask = Image.new("L", (SIZE, SIZE), 0)
md = ImageDraw.Draw(mask)
md.rounded_rectangle([0, 0, SIZE, SIZE], radius=int(220 * S), fill=255)
icon.putalpha(mask)
icon = icon.resize((1024, 1024), Image.LANCZOS)
icon.save("assets/icon/icon.png")

# ---- Adaptive foreground: transparent, glyph in safe zone (~60%) ----
fg = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
fd = ImageDraw.Draw(fg)
draw_glyph(fd, SIZE // 2, SIZE // 2, S * 0.62, WHITE)
fg = fg.resize((1024, 1024), Image.LANCZOS)
fg.save("assets/icon/icon_foreground.png")

print("icons written")
